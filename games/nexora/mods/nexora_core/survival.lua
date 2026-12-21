-- NEXORA SURVIVAL: controlador central de necesidades del jugador.
-- Salud: 20 HP nativos. Hambre e hidratacion: 20. Energia: 100.
-- La temperatura se muestra solo cuando sale de la zona de confort.
-- Este modulo centraliza los cambios de fisica para evitar que varios sistemas
-- de NEXORA se sobrescriban entre si.

local modname = minetest.get_current_modname() or "nexora_core"

local MAX_HUNGER = 20
local MAX_HYDRATION = 20
local MAX_ENERGY = 100
local HUNGER_INTERVAL = 60
local STARVATION_INTERVAL = 8
local DEHYDRATION_INTERVAL = 10
local REGEN_THRESHOLD_HUNGER = 18
local REGEN_THRESHOLD_HYDRATION = 14
local REGEN_DELAY = 10
local REGEN_INTERVAL = 10
local HUD_INTERVAL = 0.5
local SAVE_INTERVAL = 5
local EMPTY_CANTEEN = modname .. ":canteen_empty"
local WATER_CANTEEN = modname .. ":canteen_water"

local players = {}
local hud = {}
local physics_cache = {}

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
	return math.floor(get_meta_value(player, "nexora_hydration", MAX_HYDRATION, MAX_HYDRATION) + 0.5)
end

local function set_hydration(player, value)
	return math.floor(set_meta_value(player, "nexora_hydration", MAX_HYDRATION, value) + 0.5)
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

local function add_hydration(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.max(0, tonumber(amount) or 0)
	if amount <= 0 then return false end
	local current = get_meta_value(player, "nexora_hydration", MAX_HYDRATION, MAX_HYDRATION)
	local next_value = math.min(MAX_HYDRATION, current + amount)
	if next_value <= current then return false end
	set_hydration(player, next_value)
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

function api.add_hydration(player, amount)
	return add_hydration(player, amount)
end

function api.add_energy(player, amount)
	return add_energy(player, amount)
end

function api.add_health(player, amount)
	return add_health(player, amount)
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

local function update_hud(player)
	if not player or not player:is_player() then return end
	local name = player:get_player_name()
	local hunger = get_hunger(player)
	local hydration = get_hydration(player)
	local energy = math.floor(get_energy(player) + 0.5)
	local temperature = get_body_temperature(player)
	local temperature_label = ""
	if temperature < 35 then
		temperature_label = "  |  FRIO"
	elseif temperature > 65 then
		temperature_label = "  |  CALOR"
	end

	local hunger_id = hud[name] and hud[name].hunger
	if hunger_id and player:hud_get(hunger_id) then
		player:hud_change(hunger_id, "number", hunger)
	else
		hud[name] = hud[name] or {}
		hud[name].hunger = player:hud_add({
			hud_elem_type = "statbar",
			position = {x = 0.5, y = 1},
			offset = {x = -90, y = -(48 + 24 + 40)},
			alignment = {x = 0, y = 0},
			direction = 0,
			text = "nexora_hunger_full.png",
			text2 = "nexora_hunger_empty.png",
			number = hunger,
			item = MAX_HUNGER,
			size = {x = 18, y = 18},
			z_index = 1,
			name = "NEXORA Hunger",
		})
	end

	local hydration_segments = math.floor(hydration / 2 + 0.5)
	local energy_segments = math.floor(energy / 10 + 0.5)
	local hydration_bar = string.rep("|", hydration_segments) .. string.rep(".", 10 - hydration_segments)
	local energy_bar = string.rep("|", energy_segments) .. string.rep(".", 10 - energy_segments)
	local needs_text = string.format(
		"SED [%s] %02d/20   ENERGIA [%s] %03d/100%s",
		hydration_bar, hydration, energy_bar, energy, temperature_label
	)
	local needs_id = hud[name] and hud[name].needs
	if needs_id and player:hud_get(needs_id) then
		player:hud_change(needs_id, "text", needs_text)
	else
		hud[name] = hud[name] or {}
		hud[name].needs = player:hud_add({
			hud_elem_type = "text",
			position = {x = 0.5, y = 1},
			offset = {x = -135, y = -78},
			alignment = {x = 0, y = 0},
			text = needs_text,
			number = 0xFFFFFF,
			z_index = 1,
			name = "NEXORA Needs",
		})
	end
end

local function reset_player_survival(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	set_hunger(player, MAX_HUNGER)
	meta:set_int("nexora_hunger_initialized", 1)
	set_hydration(player, MAX_HYDRATION)
	meta:set_int("nexora_hydration_initialized", 1)
	set_energy(player, MAX_ENERGY)
	meta:set_int("nexora_energy_initialized", 1)
	set_body_temperature(player, 50)
	meta:set_int("nexora_body_temperature_initialized", 1)
	meta:set_float("nexora_hunger_elapsed", 0)
	meta:set_float("nexora_hydration_elapsed", 0)
	meta:set_float("nexora_starvation_elapsed", 0)
	meta:set_float("nexora_dehydration_elapsed", 0)
	players[name] = {
		hunger_elapsed = 0,
		hydration_elapsed = 0,
		starvation_elapsed = 0,
		dehydration_elapsed = 0,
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

minetest.register_craftitem(modname .. ":berries", {
	description = "Bayas silvestres (+5 hambre, +1 sed)",
	inventory_image = "nexora_bush.png",
	stack_max = 99,
	on_use = function(itemstack, user)
		if user and user:is_player() then
			local improved = add_hunger(user, 5)
			local hydrated = add_hydration(user, 1)
			if improved or hydrated then
				itemstack:take_item()
			end
		end
		return itemstack
	end,
})

minetest.register_craftitem(EMPTY_CANTEEN, {
	description = "Cantimplora vacia (rellenar en agua)",
	inventory_image = "nexora_wood_top.png",
	stack_max = 1,
})

minetest.register_craftitem(WATER_CANTEEN, {
	description = "Cantimplora de agua (+8 sed, 3 usos)",
	inventory_image = "nexora_water.png",
	stack_max = 1,
	on_use = function(itemstack, user)
		if not user or not user:is_player() then return itemstack end
		local charges = itemstack:get_meta():get_int("charges")
		if charges <= 0 then charges = 3 end
		if add_hydration(user, 8) then
			charges = charges - 1
			if charges <= 0 then
				itemstack:set_name(EMPTY_CANTEEN)
				itemstack:get_meta():set_int("charges", 0)
			else
				itemstack:get_meta():set_int("charges", charges)
			end
		end
		return itemstack
	end,
})

local function create_player_state(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	get_hunger(player)
	get_meta_value(player, "nexora_hydration", MAX_HYDRATION, MAX_HYDRATION)
	get_meta_value(player, "nexora_energy", MAX_ENERGY, MAX_ENERGY)
	get_meta_value(player, "nexora_body_temperature", 100, 50)
	local state = {
		hunger_elapsed = clamp(meta:get_float("nexora_hunger_elapsed"), 0, HUNGER_INTERVAL - 0.01),
		hydration_elapsed = clamp(meta:get_float("nexora_hydration_elapsed"), 0, 0.99),
		starvation_elapsed = clamp(meta:get_float("nexora_starvation_elapsed"), 0, STARVATION_INTERVAL - 0.01),
		dehydration_elapsed = clamp(meta:get_float("nexora_dehydration_elapsed"), 0, DEHYDRATION_INTERVAL - 0.01),
		regen_wait = 0,
		regen_elapsed = 0,
		hud_elapsed = 0,
		save_elapsed = 0,
		energy = get_energy(player),
		body_temperature = get_body_temperature(player),
		previous_vertical_speed = 0,
	}
	players[name] = state
	update_hud(player)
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
		meta:set_float("nexora_hydration_elapsed", state.hydration_elapsed or 0)
		meta:set_float("nexora_starvation_elapsed", state.starvation_elapsed or 0)
		meta:set_float("nexora_dehydration_elapsed", state.dehydration_elapsed or 0)
		meta:set_float("nexora_energy", state.energy or get_energy(player))
		meta:set_float("nexora_body_temperature", state.body_temperature or get_body_temperature(player))
	end
	players[name] = nil
	hud[name] = nil
	physics_cache[name] = nil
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

		-- Hidratacion: consumo base mas rapido al correr, nadar o sufrir calor.
		local hydration_rate = 1 / 180
		if sprinting then hydration_rate = hydration_rate + 1 / 90 end
		if swimming then hydration_rate = hydration_rate + 1 / 80 end
		if hot then hydration_rate = hydration_rate + 1 / 90 end
		state.hydration_elapsed = state.hydration_elapsed + dtime * hydration_rate
		while state.hydration_elapsed >= 1 do
			state.hydration_elapsed = state.hydration_elapsed - 1
			local hydration = get_hydration(player)
			if hydration > 0 then set_hydration(player, hydration - 1) end
		end

		-- El hambre y la deshidratacion causan dano solo cuando llegan a cero.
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

		if get_hydration(player) <= 0 then
			state.dehydration_elapsed = state.dehydration_elapsed + dtime
			while state.dehydration_elapsed >= DEHYDRATION_INTERVAL do
				state.dehydration_elapsed = state.dehydration_elapsed - DEHYDRATION_INTERVAL
				local hp = player:get_hp()
				if hp > 0 then
					player:set_hp(hp - 1, {type = "set_hp", custom_type = modname .. ":dehydration"})
				end
			end
		else
			state.dehydration_elapsed = 0
		end

		-- La salud se recupera cuando ambas necesidades estan suficientemente altas.
		local hp = player:get_hp()
		local properties = player:get_properties() or {}
		local hp_max = properties.hp_max or 20
		local can_regenerate = hp > 0 and hp < hp_max
			and get_hunger(player) >= REGEN_THRESHOLD_HUNGER
			and get_hydration(player) >= REGEN_THRESHOLD_HYDRATION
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
			meta:set_float("nexora_hydration_elapsed", state.hydration_elapsed)
			meta:set_float("nexora_starvation_elapsed", state.starvation_elapsed)
			meta:set_float("nexora_dehydration_elapsed", state.dehydration_elapsed)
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
			"NEXORA | salud=%d/20 | hambre=%d/20 | sed=%d/20 | energia=%d/100 | temperatura=%.1f (%s) | posicion Y=%.2f | conservar inventario=%s",
			hp,
			get_hunger(player),
			get_hydration(player),
			math.floor(get_energy(player) + 0.5),
			temperature,
			status,
			pos and pos.y or 0,
			api.keep_inventory_on_death(player) and "SI" or "NO"
		)
		return true, message
	end,
})

minetest.log("action", "[NEXORA] Supervivencia central: salud, hambre, hidratacion, energia, temperatura, cantimplora y HUD cargados.")
