-- NEXORA SURVIVAL: controlador central de necesidades del jugador.
-- Salud: 20 HP nativos, hambre, energia, temperatura y oxigeno subacuatico.
-- La temperatura se muestra solo cuando sale de la zona de confort.
-- Este modulo centraliza los cambios de fisica para evitar que varios sistemas
-- de NEXORA se sobrescriban entre si.

local modname = minetest.get_current_modname() or "nexora_core"

local MAX_HUNGER = 20
local MAX_HYDRATION = 20
local MAX_ENERGY = 100
local HUNGER_INTERVAL = 60
local STARVATION_INTERVAL = 8
local REGEN_THRESHOLD_HUNGER = 18
local REGEN_DELAY = 10
local REGEN_INTERVAL = 10
local HUD_INTERVAL = 0.5
local SAVE_INTERVAL = 5

local players = {}
local physics_cache = {}
local active_effects = {}

if type(minetest.hud_replace_builtin) == "function" then
	local ok, replaced = pcall(minetest.hud_replace_builtin, "minimap", {
		type = "minimap",
		position = {x = 1, y = 0},
		alignment = {x = -1, y = 1},
		offset = {x = -10, y = 10},
	})
	if not ok or not replaced then
		minetest.log("warning", "[NEXORA] No se pudo personalizar la posicion del minimapa nativo.")
	end
end

local api = _G.nexora_core_api or {}
_G.nexora_core_api = api

local function clamp(value, low, high)
	return math.max(low, math.min(high, value))
end

local function get_meta_value(player, key, maximum, default_value)
	local meta = player:get_meta()
	local init_key = key .. "_initialized"
	if meta:get_int(init_key) ~= 1 then
		meta:set_float(key, default_value)
		meta:set_int(init_key, 1)
	end
	return clamp(meta:get_float(key), 0, maximum)
end

local function set_meta_value(player, key, maximum, value)
	local clamped = clamp(tonumber(value) or 0, 0, maximum)
	player:get_meta():set_float(key, clamped)
	return clamped
end

local function get_hunger(player)
	local meta = player:get_meta()
	if meta:get_int("nexora_hunger_initialized") ~= 1 then
		meta:set_int("nexora_hunger", MAX_HUNGER)
		meta:set_int("nexora_hunger_initialized", 1)
	end
	local value = clamp(meta:get_int("nexora_hunger"), 0, MAX_HUNGER)
	meta:set_int("nexora_hunger", value)
	return value
end

local function set_hunger(player, value)
	local result = math.floor(clamp(tonumber(value) or 0, 0, MAX_HUNGER))
	player:get_meta():set_int("nexora_hunger", result)
	return result
end

local function get_hydration(player)
	local meta=player:get_meta()
	if meta:get_int("nexora_hydration_initialized")~=1 then
		meta:set_int("nexora_hydration",MAX_HYDRATION); meta:set_int("nexora_hydration_initialized",1)
	end
	local value=clamp(meta:get_int("nexora_hydration"),0,MAX_HYDRATION)
	meta:set_int("nexora_hydration",value); return value
end
local function set_hydration(player,value)
	local result=math.floor(clamp(tonumber(value) or 0,0,MAX_HYDRATION))
	local meta=player:get_meta(); meta:set_int("nexora_hydration",result)
	meta:set_int("nexora_hydration_initialized",1); return result
end

local function get_energy(player)
	local state = players[player:get_player_name()]
	if state and state.energy ~= nil then
		return clamp(state.energy, 0, MAX_ENERGY)
	end
	return get_meta_value(player, "nexora_energy", MAX_ENERGY, MAX_ENERGY)
end

local function set_energy(player, value)
	local result = set_meta_value(player, "nexora_energy", MAX_ENERGY, value)
	local state = players[player:get_player_name()]
	if state then state.energy = result end
	return result
end

local function get_body_temperature(player)
	local state = players[player:get_player_name()]
	if state and state.body_temperature ~= nil then
		return clamp(state.body_temperature, 0, 100)
	end
	return get_meta_value(player, "nexora_body_temperature", 100, 50)
end

local function set_body_temperature(player, value)
	local result = clamp(tonumber(value) or 50, 0, 100)
	local state = players[player:get_player_name()]
	if state then
		state.body_temperature = result
	else
		player:get_meta():set_float("nexora_body_temperature", result)
	end
	return result
end

-- Único punto de NEXORA que aplica set_physics_override.
-- Cada cambio se combina con los valores ya aplicados para conservar gravedad,
-- salto y velocidad al activar la proteccion temporal de aparicion.
function api.apply_physics(player, changes)
	if not player or not player:is_player() then
		return false
	end
	local name = player:get_player_name()
	local current = physics_cache[name]
	if not current then
		current = {}
		if type(player.get_physics_override) == "function" then
			local existing = player:get_physics_override()
			if type(existing) == "table" then
				for key, value in pairs(existing) do
					current[key] = value
				end
			end
		end
		physics_cache[name] = current
	end

	local changed = false
	for key, value in pairs(changes or {}) do
		if current[key] ~= value then
			current[key] = value
			changed = true
		end
	end
	if changed then
		player:set_physics_override(current)
	end
	return true
end

local function get_node_at(pos, height)
	local p = {
		x = math.floor(pos.x),
		y = math.floor(pos.y + height),
		z = math.floor(pos.z),
	}
	local node = minetest.get_node_or_nil(p)
	if not node then
		return nil, nil
	end
	return node, minetest.registered_nodes[node.name]
end

local function is_in_water(player)
	local pos = player:get_pos()
	if not pos then return false end
	for _, height in ipairs({0.2, 0.85, 1.35}) do
		local node, def = get_node_at(pos, height)
		if node and def and (
			minetest.get_item_group(node.name, "water") > 0 or
			(def.liquidtype and def.liquidtype ~= "none" and minetest.get_item_group(node.name, "water") > 0)
		) then
			return true
		end
	end
	return false
end

-- Mostrar oxigeno solo cuando los ojos del personaje estan bajo el agua.
local function is_head_underwater(player)
	local pos = player:get_pos()
	if not pos then return false end
	local properties = player:get_properties() or {}
	local eye_height = tonumber(properties.eye_height) or 1.625
	local node, def = get_node_at(pos, math.max(0.8, eye_height - 0.15))
	return node ~= nil and def ~= nil
		and minetest.get_item_group(node.name, "water") > 0
		and def.liquidtype ~= "none"
end

local function get_ambient_temperature(player, in_water)
	local pos = player:get_pos()
	local heat = 50
	if pos and type(minetest.get_biome_data) == "function" then
		local ok, data = pcall(minetest.get_biome_data, pos)
		if ok and type(data) == "table" and tonumber(data.heat) then
			heat = clamp(tonumber(data.heat), 0, 100)
		end
	end

	-- Los biomas proporcionan calor ambiental; el agua enfria el cuerpo.
	local target = clamp(heat, 15, 85)
	if in_water then
		target = math.min(target, 30)
	end

	local protection = clamp(player:get_meta():get_float("nexora_temperature_protection"), 0, 100)
	target = 50 + (target - 50) * (1 - protection / 100)
	return target
end

local function is_moving(control)
	if math.abs(tonumber(control.movement_x) or 0) > 0.1 then return true end
	if math.abs(tonumber(control.movement_y) or 0) > 0.1 then return true end
	return control.up or control.down or control.left or control.right
end

local function add_hunger(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.max(0, tonumber(amount) or 0)
	if amount <= 0 then return false end
	local current = get_hunger(player)
	local next_value = math.min(MAX_HUNGER, current + math.floor(amount))
	if next_value <= current then return false end
	set_hunger(player, next_value)
	return true
end

local function add_energy(player, amount)
	if not player or not player:is_player() then return false end
	amount = tonumber(amount) or 0
	if amount == 0 then return false end
	local current = get_energy(player)
	local next_value = clamp(current + amount, 0, MAX_ENERGY)
	if next_value == current then return false end
	set_energy(player, next_value)
	return true
end

local function add_health(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then return false end
	local properties = player:get_properties() or {}
	local maximum = properties.hp_max or 20
	local current = player:get_hp()
	if current <= 0 or current >= maximum then return false end
	player:set_hp(math.min(maximum, current + amount), {
		type = "set_hp",
		custom_type = modname .. ":food_healing",
	})
	return true
end

function api.get_hunger(player)
	if not player or not player:is_player() then return 0 end
	return get_hunger(player)
end

function api.get_hydration(player)
	if not player or not player:is_player() then return 0 end
	return get_hydration(player)
end
function api.set_hydration(player,value)
	if not player or not player:is_player() then return false end
	set_hydration(player,value); return true
end
function api.add_hydration(player,amount)
	if not player or not player:is_player() then return false end
	amount=math.floor(tonumber(amount) or 0); if amount==0 then return false end
	local current=get_hydration(player); local next_value=clamp(current+amount,0,MAX_HYDRATION)
	if current==next_value then return false end
	set_hydration(player,next_value); return true
end

function api.get_energy(player)
	if not player or not player:is_player() then return 0 end
	return math.floor(get_energy(player) + 0.5)
end

function api.get_temperature(player)
	if not player or not player:is_player() then return 50 end
	return get_body_temperature(player)
end

function api.add_hunger(player, amount)
	return add_hunger(player, amount)
end

function api.add_energy(player, amount)
	return add_energy(player, amount)
end

function api.add_health(player, amount)
	return add_health(player, amount)
end

function api.add_experience(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then return false end

	local meta = player:get_meta()
	local level = math.max(1, meta:get_int("nexora_level"))
	local experience = math.max(0, meta:get_int("nexora_experience")) + amount
	local levelled_up = false

	while true do
		local required = 100 + ((level - 1) * 25)
		if experience < required then break end
		experience = experience - required
		level = level + 1
		levelled_up = true
	end

	meta:set_int("nexora_level", level)
	meta:set_int("nexora_experience", experience)
	if levelled_up then
		minetest.chat_send_player(player:get_player_name(),
			"NEXORA: Has alcanzado el nivel " .. tostring(level) .. ".")
	end
	return true
end

-- Efectos temporales del jugador: duracion real en segundos e icono opcional.
function api.add_status_effect(player, effect_id, label, duration, icon)
	if not player or not player:is_player() then return false end
	effect_id = tostring(effect_id or "")
	if effect_id == "" or #effect_id > 32 then return false end

	duration = tonumber(duration) or 0
	if duration <= 0 then return false end
	duration = clamp(duration, 1, 3600)

	label = tostring(label or effect_id):gsub("[\r\n]", " ")
	label = string.sub(label, 1, 18)
	if label == "" then label = effect_id end

	local name = player:get_player_name()
	active_effects[name] = active_effects[name] or {}
	active_effects[name][effect_id] = {
		label = label,
		remaining = duration,
		icon = tostring(icon or "nexora_hud_bolt.png"),
	}
	return true
end

function api.remove_status_effect(player, effect_id)
	if not player or not player:is_player() then return false end
	local name = player:get_player_name()
	local effects = active_effects[name]
	if not effects then return false end
	effects[tostring(effect_id or "")] = nil
	if next(effects) == nil then active_effects[name] = nil end
	return true
end

function api.set_temperature_protection(player, protection)
	if not player or not player:is_player() then return false end
	player:get_meta():set_float("nexora_temperature_protection", clamp(tonumber(protection) or 0, 0, 100))
	return true
end

-- La sala podrá establecer estas reglas al crearse el sistema de partidas.
-- Mientras tanto se usa el ajuste del mundo, que por defecto conserva objetos.
local KEEP_INVENTORY_DEFAULT = minetest.settings:get_bool("nexora_keep_inventory_on_death", true)

function api.set_death_inventory_policy(player, keep_inventory)
	if not player or not player:is_player() then return false end
	local meta = player:get_meta()
	meta:set_int("nexora_death_inventory_override", keep_inventory and 1 or 0)
	meta:set_int("nexora_death_inventory_override_set", 1)
	return true
end

function api.keep_inventory_on_death(player)
	if player and player:is_player() then
		local meta = player:get_meta()
		if meta:get_int("nexora_death_inventory_override_set") == 1 then
			return meta:get_int("nexora_death_inventory_override") == 1
		end
	end
	return KEEP_INVENTORY_DEFAULT
end

-- Las camas y altares futuros pueden llamar esta API para guardar un punto.
-- El sistema actual usa la Capital cuando el jugador no tiene otro punto.
function api.set_respawn_point(player, pos, kind)
	if not player or not player:is_player() or type(pos) ~= "table" then return false end
	if not tonumber(pos.x) or not tonumber(pos.y) or not tonumber(pos.z) then return false end
	local meta = player:get_meta()
	meta:set_float("nexora_respawn_x", pos.x)
	meta:set_float("nexora_respawn_y", pos.y)
	meta:set_float("nexora_respawn_z", pos.z)
	meta:set_string("nexora_respawn_kind", tostring(kind or "custom"))
	meta:set_int("nexora_respawn_point_set", 1)
	return true
end

function api.clear_respawn_point(player)
	if not player or not player:is_player() then return false end
	player:get_meta():set_int("nexora_respawn_point_set", 0)
	return true
end

function api.get_respawn_point(player)
	if not player or not player:is_player() then return nil end
	local meta = player:get_meta()
	if meta:get_int("nexora_respawn_point_set") ~= 1 then return nil end
	return {
		x = meta:get_float("nexora_respawn_x"),
		y = meta:get_float("nexora_respawn_y"),
		z = meta:get_float("nexora_respawn_z"),
	}
end

local function get_biome_label(pos)
	if not pos or type(minetest.get_biome_data)~="function" then return "Desconocido" end
	local ok,info=pcall(minetest.get_biome_data,pos)
	if not ok or type(info)~="table" or not tonumber(info.biome) then return "Desconocido" end
	if type(minetest.get_biome_name)=="function" then
		local name_ok,name=pcall(minetest.get_biome_name,info.biome)
		if name_ok and type(name)=="string" and name~="" then return name end
	end
	return "Bioma "..tostring(info.biome)
end
local function update_hud(player)
	if not player or not player:is_player() then return end
	local meta=player:get_meta(); local pos=player:get_pos() or {x=0,y=0,z=0}
	local level=math.max(1,meta:get_int("nexora_level"))
	local experience=math.max(0,meta:get_int("nexora_experience"))
	local required=100+((level-1)*25)
	local xp=math.floor((clamp(experience,0,required)/required)*20+0.5)
	local effects={}
	for _,effect in pairs(active_effects[player:get_player_name()] or {}) do
		effects[#effects+1]={label=effect.label,remaining=effect.remaining,icon=effect.icon}
	end
	table.sort(effects,function(l,r) return tostring(l.label or "")<tostring(r.label or "") end)
	local underwater=is_head_underwater(player)
	local properties=player:get_properties() or {}
	local breath_max=math.max(1,tonumber(properties.breath_max) or 11); local breath=breath_max
	if underwater and type(player.get_breath)=="function" then
		local ok,value=pcall(function() return player:get_breath() end)
		if ok then breath=clamp(tonumber(value) or breath_max,0,breath_max) end
	end
	local temperature=get_body_temperature(player)
	local data={
		position=pos,altitude=pos.y,biome=get_biome_label(pos),
		health=clamp(player:get_hp(),0,20),hunger=get_hunger(player),hydration=get_hydration(player),
		armor=clamp(meta:get_int("nexora_armor"),0,20),energy=get_energy(player),temperature=temperature,
		temperature_c=math.floor(20+((temperature-50)*0.6)+0.5),
		level=level,experience=xp,
		mission_title=meta:get_string("nexora_mission_title")~="" and meta:get_string("nexora_mission_title") or "EXCAVA 10 BLOQUES",
		mission_progress=clamp(meta:get_int("nexora_mission_blocks"),0,10),
		mission_target=math.max(1,meta:get_int("nexora_mission_target")>0 and meta:get_int("nexora_mission_target") or 10),
		effects=effects,underwater=underwater,breath=breath,breath_max=breath_max,
	}
	local renderer=_G.nexora_hud_api
	if renderer and type(renderer.update)=="function" then
		local ok,err=pcall(renderer.update,player,data)
		if not ok then minetest.log("error","[NEXORA] Error no fatal al actualizar HUD: "..tostring(err)) end
	end
end

local function reset_player_survival(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	set_hunger(player, MAX_HUNGER)
	meta:set_int("nexora_hunger_initialized", 1)
	set_hydration(player, MAX_HYDRATION)
	set_energy(player, MAX_ENERGY)
	meta:set_int("nexora_energy_initialized", 1)
	set_body_temperature(player, 50)
	meta:set_int("nexora_body_temperature_initialized", 1)
	meta:set_float("nexora_hunger_elapsed", 0)
	meta:set_float("nexora_starvation_elapsed", 0)
	players[name] = {
		hunger_elapsed = 0,
		starvation_elapsed = 0,
		regen_wait = 0,
		regen_elapsed = 0,
		hud_elapsed = 0,
		save_elapsed = 0,
		energy = MAX_ENERGY,
		body_temperature = 50,
		previous_vertical_speed = 0,
	}
	update_hud(player)
end

function api.reset_survival(player)
	if not player or not player:is_player() then return false end
	reset_player_survival(player)
	return true
end

-- Mision inicial real: excavar 10 bloques. El progreso y la experiencia
-- quedan guardados en los metadatos del jugador.
minetest.register_on_dignode(function(pos, oldnode, digger)
	if not digger or not digger:is_player() then return end
	local meta = digger:get_meta()
	local target = 10
	local progress = clamp(meta:get_int("nexora_mission_blocks"), 0, target)
	if progress >= target then return end

	progress = progress + 1
	meta:set_int("nexora_mission_blocks", progress)
	api.add_experience(digger, 2)
	if progress == target then
		api.add_experience(digger, 25)
		minetest.chat_send_player(digger:get_player_name(),
			"NEXORA: Mision completada. Has recibido experiencia.")
	end
end)

minetest.register_craftitem(modname .. ":berries", {
	description = "Bayas silvestres (+5 hambre)",
	inventory_image = "nexora_bush.png",
	stack_max = 99,
	on_use = function(itemstack, user)
		if user and user:is_player() then
			local improved = add_hunger(user, 5)
			if improved then itemstack:take_item() end
		end
		return itemstack
	end,
})

local function create_player_state(player)
	if not player or not player:is_player() then
		return nil
	end

	local name = player:get_player_name()
	local meta = player:get_meta()
	get_hunger(player)
	get_hydration(player)
	get_meta_value(player, "nexora_energy", MAX_ENERGY, MAX_ENERGY)
	get_meta_value(player, "nexora_body_temperature", 100, 50)

	local state = {
		hunger_elapsed = clamp(meta:get_float("nexora_hunger_elapsed"), 0, HUNGER_INTERVAL - 0.01),
		starvation_elapsed = clamp(meta:get_float("nexora_starvation_elapsed"), 0, STARVATION_INTERVAL - 0.01),
		regen_wait = 0,
		regen_elapsed = 0,
		hud_elapsed = 0,
		save_elapsed = 0,
		energy = get_energy(player),
		body_temperature = get_body_temperature(player),
		previous_vertical_speed = 0,
	}

	-- Publicar primero el estado completo: el primer update_hud() ya puede
	-- consultar energia/temperatura y las tablas por jugador sin nil.
	players[name] = state
	active_effects[name] = active_effects[name] or {}

	if player.hud_set_flags then
		local flags_ok, flags_error = pcall(function()
			player:hud_set_flags({
				healthbar = false,
				breathbar = false,
				minimap = true,
			})
		end)
		if not flags_ok then
			minetest.log("warning", "[NEXORA] No se pudieron ajustar las banderas HUD de " ..
				name .. ": " .. tostring(flags_error))
		end
	end

	local hud_ok, hud_error = pcall(update_hud, player)
	if not hud_ok then
		minetest.log("error", "[NEXORA] Error no fatal al inicializar el HUD de " ..
			name .. ": " .. tostring(hud_error))
	end
	return state
end

minetest.register_on_joinplayer(function(player)
	create_player_state(player)
	-- Velocidad y salto vuelven a valores normales al entrar; la gravedad
	-- permanece bajo el controlador compartido con el sistema de aparicion.
	api.apply_physics(player, {speed = 1, jump = 1})
end)

minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	local state = players[name]
	if state then
		local meta = player:get_meta()
		meta:set_float("nexora_hunger_elapsed", state.hunger_elapsed or 0)
		meta:set_float("nexora_starvation_elapsed", state.starvation_elapsed or 0)
		meta:set_float("nexora_energy", state.energy or get_energy(player))
		meta:set_float("nexora_body_temperature", state.body_temperature or get_body_temperature(player))
	end
	players[name] = nil
	local hud_renderer = _G.nexora_hud_api
	if hud_renderer and hud_renderer.cleanup then hud_renderer.cleanup(player) end
	physics_cache[name] = nil
	active_effects[name] = nil
end)

minetest.register_on_player_hpchange(function(player, hp_change)
	if hp_change < 0 then
		local name = player:get_player_name()
		local state = players[name]
		if state then
			state.regen_wait = REGEN_DELAY
			state.regen_elapsed = 0
		end
	end
end, false)

minetest.register_globalstep(function(dtime)
	for _, player in ipairs(minetest.get_connected_players()) do
		local name = player:get_player_name()
		local state = players[name] or create_player_state(player)
		local meta = player:get_meta()
		local effects = active_effects[name]
		if effects then
			for effect_id, effect in pairs(effects) do
				effect.remaining = effect.remaining - dtime
				if effect.remaining <= 0 then
					effects[effect_id] = nil
				end
			end
			if next(effects) == nil then active_effects[name] = nil end
		end
		local control = player:get_player_control()
		local moving = is_moving(control)
		local in_water = is_in_water(player)
		local velocity = player:get_velocity() or {x = 0, y = 0, z = 0}
		local vertical_speed = tonumber(velocity.y) or 0

		local sprinting = control.aux1 and moving and not in_water and state.energy > 0
		local swimming = in_water and moving
		if sprinting then
			state.energy = clamp(state.energy - 5 * dtime, 0, MAX_ENERGY)
		elseif swimming then
			state.energy = clamp(state.energy - 3 * dtime, 0, MAX_ENERGY)
		elseif moving then
			state.energy = clamp(state.energy + 7 * dtime, 0, MAX_ENERGY)
		else
			-- Quedarse quieto representa descanso y recupera mas energia.
			state.energy = clamp(state.energy + 10 * dtime, 0, MAX_ENERGY)
		end

		-- Detecta el inicio de un salto para cobrar energia una sola vez.
		if control.jump and vertical_speed > 0.8 and state.previous_vertical_speed <= 0.2 then
			state.energy = clamp(state.energy - 2.5, 0, MAX_ENERGY)
		end
		state.previous_vertical_speed = vertical_speed

		local temperature_target = get_ambient_temperature(player, in_water)
		state.body_temperature = state.body_temperature +
			(temperature_target - state.body_temperature) * math.min(1, dtime * 0.02)
		set_body_temperature(player, state.body_temperature)
		local cold_or_hot = state.body_temperature < 35 or state.body_temperature > 65
		local hot = state.body_temperature > 65

		local speed_factor = 1
		local jump_factor = 1
		if sprinting then speed_factor = 1.28 end
		if state.energy < 5 then
			speed_factor = math.min(speed_factor, 0.88)
			jump_factor = 0.85
		end
		if cold_or_hot then
			speed_factor = speed_factor * 0.92
			jump_factor = jump_factor * 0.95
		end
		api.apply_physics(player, {speed = speed_factor, jump = jump_factor})

		-- Hambre: un punto por minuto en reposo; la actividad acelera el consumo.
		local hunger_factor = sprinting and 1.6 or (swimming and 1.3 or 1)
		state.hunger_elapsed = state.hunger_elapsed + dtime * hunger_factor
		while state.hunger_elapsed >= HUNGER_INTERVAL do
			state.hunger_elapsed = state.hunger_elapsed - HUNGER_INTERVAL
			local hunger = get_hunger(player)
			if hunger > 0 then set_hunger(player, hunger - 1) end
		end

		if get_hunger(player) <= 0 then
			state.starvation_elapsed = state.starvation_elapsed + dtime
			while state.starvation_elapsed >= STARVATION_INTERVAL do
				state.starvation_elapsed = state.starvation_elapsed - STARVATION_INTERVAL
				local hp = player:get_hp()
				if hp > 0 then
					player:set_hp(hp - 1, {type = "set_hp", custom_type = modname .. ":starvation"})
				end
			end
		else
			state.starvation_elapsed = 0
		end

		-- La salud se recupera con hambre suficiente y temperatura confortable.
		local hp = player:get_hp()
		local properties = player:get_properties() or {}
		local hp_max = properties.hp_max or 20
		local can_regenerate = hp > 0 and hp < hp_max
			and get_hunger(player) >= REGEN_THRESHOLD_HUNGER
			and not cold_or_hot
		if can_regenerate then
			if state.regen_wait > 0 then
				state.regen_wait = math.max(0, state.regen_wait - dtime)
			else
				state.regen_elapsed = state.regen_elapsed + dtime
				while state.regen_elapsed >= REGEN_INTERVAL and player:get_hp() < hp_max do
					state.regen_elapsed = state.regen_elapsed - REGEN_INTERVAL
					player:set_hp(math.min(hp_max, player:get_hp() + 1), {
						type = "set_hp",
						custom_type = modname .. ":natural_regeneration",
					})
				end
			end
		else
			state.regen_elapsed = 0
		end

		state.hud_elapsed = state.hud_elapsed + dtime
		if state.hud_elapsed >= HUD_INTERVAL then
			state.hud_elapsed = 0
			update_hud(player)
		end

		state.save_elapsed = state.save_elapsed + dtime
		if state.save_elapsed >= SAVE_INTERVAL then
			state.save_elapsed = 0
			meta:set_float("nexora_hunger_elapsed", state.hunger_elapsed)
			meta:set_float("nexora_starvation_elapsed", state.starvation_elapsed)
			meta:set_float("nexora_energy", state.energy)
			meta:set_float("nexora_body_temperature", state.body_temperature)
		end
	end
end)

minetest.register_chatcommand("nexora_survival", {
	params = "",
	description = "Diagnostico de las necesidades y estado de NEXORA",
	privs = {},
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jugador no disponible." end
		local hp = player:get_hp()
		local pos = player:get_pos()
		local temperature = get_body_temperature(player)
		local status = temperature < 35 and "FRIO" or (temperature > 65 and "CALOR" or "NORMAL")
		local message = string.format(
			"NEXORA | salud=%d/20 | hambre=%d/20 | hidratacion=%d/20 | energia=%d/100 | temperatura=%.1f (%s) | posicion X=%.2f Y=%.2f Z=%.2f | conservar inventario=%s",
			hp,
			get_hunger(player),
			get_hydration(player),
			math.floor(get_energy(player) + 0.5),
			temperature,
			status,
			pos and pos.x or 0,
			pos and pos.y or 0,
			pos and pos.z or 0,
			api.keep_inventory_on_death(player) and "SI" or "NO"
		)
		return true, message
	end,
})

minetest.log("action", "[NEXORA] Supervivencia: salud, hambre, hidratacion, energia, temperatura, coordenadas y oxigeno subacuatico.")
