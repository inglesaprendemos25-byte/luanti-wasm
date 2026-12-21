-- NEXORA SURVIVAL: salud nativa + hambre persistente + HUD visual.
-- Fase 1: salud y hambre. Sed, energia y temperatura se añadiran despues.
-- La salud usa el sistema HP de Luanti (20 HP = 10 corazones).

local modname = minetest.get_current_modname() or "nexora_core"
local MAX_HUNGER = 20
-- El statbar usa medias texturas: 20 puntos equivalen a 10 iconos completos.
local HUNGER_INTERVAL = 60
local STARVATION_INTERVAL = 8
local REGEN_THRESHOLD = 18
local REGEN_DELAY = 10
local REGEN_INTERVAL = 10
local HUNGER_FULL_TEXTURE = "nexora_hunger_full.png"
local HUNGER_EMPTY_TEXTURE = "nexora_hunger_empty.png"

local hunger_elapsed = {}
local starvation_elapsed = {}
local regen_wait = {}
local regen_elapsed = {}
local save_elapsed = {}
local hunger_hud = {}

local function get_hunger(player)
	local meta = player:get_meta()
	if meta:get_int("nexora_hunger_initialized") ~= 1 then
		meta:set_int("nexora_hunger", MAX_HUNGER)
		meta:set_int("nexora_hunger_initialized", 1)
	end

	local value = meta:get_int("nexora_hunger")
	local clamped = math.max(0, math.min(MAX_HUNGER, value))
	if clamped ~= value then
		meta:set_int("nexora_hunger", clamped)
	end
	return clamped
end

local function update_hunger_hud(player)
	if not player or not player:is_player() then
		return
	end

	local name = player:get_player_name()
	local value = get_hunger(player)
	local id = hunger_hud[name]

	if id and player:hud_get(id) then
		player:hud_change(id, "number", value)
	else
		hunger_hud[name] = player:hud_add({
			hud_elem_type = "statbar",
			position = {x = 0.5, y = 1},
			offset = {x = -90, y = -(48 + 24 + 40)},
			alignment = {x = 0, y = 0},
			direction = 0,
			text = HUNGER_FULL_TEXTURE,
			text2 = HUNGER_EMPTY_TEXTURE,
			number = value,
			item = MAX_HUNGER,
			size = {x = 18, y = 18},
			z_index = 1,
			name = "NEXORA Hunger",
		})
	end
end

local function set_hunger(player, value)
	local clamped = math.max(0, math.min(MAX_HUNGER, math.floor(value or 0)))
	player:get_meta():set_int("nexora_hunger", clamped)
	update_hunger_hud(player)
	return clamped
end

-- API compartida para alimentos y futuros sistemas de supervivencia.
_G.nexora_core_api = _G.nexora_core_api or {}
local api = _G.nexora_core_api

function api.get_hunger(player)
	if not player or not player:is_player() then return 0 end
	return get_hunger(player)
end

function api.add_hunger(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	if amount <= 0 then return false end
	local current = get_hunger(player)
	local next_value = math.min(MAX_HUNGER, current + amount)
	if next_value <= current then return false end
	set_hunger(player, next_value)
	return true
end

function api.add_health(player, amount)
	if not player or not player:is_player() then return false end
	amount = math.max(0, math.floor(tonumber(amount) or 0))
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

minetest.register_craftitem(modname .. ":berries", {
	description = "Bayas silvestres (+5 hambre)",
	inventory_image = "nexora_bush.png",
	stack_max = 99,
	on_use = function(itemstack, user)
		if user and user:is_player() and api.add_hunger(user, 5) then
			itemstack:take_item()
		end
		return itemstack
	end,
})

local function reset_player_survival(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	meta:set_int("nexora_hunger", MAX_HUNGER)
	meta:set_int("nexora_hunger_initialized", 1)
	meta:set_float("nexora_hunger_elapsed", 0)
	meta:set_float("nexora_starvation_elapsed", 0)
	hunger_elapsed[name] = 0
	starvation_elapsed[name] = 0
	regen_wait[name] = 0
	regen_elapsed[name] = 0
	update_hunger_hud(player)
end

-- La reaparicion y la migracion de spawn llaman a esta funcion despues de
-- colocar al jugador en el punto seguro. Mantiene juntos hambre, temporizadores
-- y HUD para evitar que dos callbacks reinicien el estado en momentos distintos.
function api.reset_survival(player)
	if not player or not player:is_player() then
		return false
	end
	reset_player_survival(player)
	return true
end

minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	local name = player:get_player_name()
	get_hunger(player)
	hunger_elapsed[name] = math.max(0, math.min(HUNGER_INTERVAL - 0.01, meta:get_float("nexora_hunger_elapsed")))
	starvation_elapsed[name] = math.max(0, math.min(STARVATION_INTERVAL - 0.01, meta:get_float("nexora_starvation_elapsed")))
	regen_wait[name] = 0
	regen_elapsed[name] = 0
	save_elapsed[name] = 0
	update_hunger_hud(player)
end)

minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	meta:set_float("nexora_hunger_elapsed", hunger_elapsed[name] or 0)
	meta:set_float("nexora_starvation_elapsed", starvation_elapsed[name] or 0)
	hunger_elapsed[name] = nil
	starvation_elapsed[name] = nil
	regen_wait[name] = nil
	regen_elapsed[name] = nil
	save_elapsed[name] = nil
	hunger_hud[name] = nil
end)

-- Espera 10 segundos despues de recibir dano y regenera 1 HP cada 10 segundos
-- mientras el jugador mantenga al menos 18/20 de hambre.
minetest.register_on_player_hpchange(function(player, hp_change)
	if hp_change < 0 then
		local name = player:get_player_name()
		regen_wait[name] = REGEN_DELAY
		regen_elapsed[name] = 0
	end
end, false)

minetest.register_globalstep(function(dtime)
	for _, player in ipairs(minetest.get_connected_players()) do
		local name = player:get_player_name()
		local meta = player:get_meta()

		hunger_elapsed[name] = (hunger_elapsed[name] or 0) + dtime
		starvation_elapsed[name] = starvation_elapsed[name] or 0
		regen_wait[name] = regen_wait[name] or 0
		regen_elapsed[name] = regen_elapsed[name] or 0
		save_elapsed[name] = (save_elapsed[name] or 0) + dtime

		local hunger = get_hunger(player)
		local changed = false

		while hunger_elapsed[name] >= HUNGER_INTERVAL do
			hunger_elapsed[name] = hunger_elapsed[name] - HUNGER_INTERVAL
			if hunger > 0 then
				hunger = hunger - 1
				meta:set_int("nexora_hunger", hunger)
				changed = true
			end
		end

		if hunger <= 0 then
			starvation_elapsed[name] = starvation_elapsed[name] + dtime
			while starvation_elapsed[name] >= STARVATION_INTERVAL do
				starvation_elapsed[name] = starvation_elapsed[name] - STARVATION_INTERVAL
				local hp = player:get_hp()
				if hp > 0 then
					player:set_hp(hp - 1, {
						type = "set_hp",
						custom_type = modname .. ":starvation",
					})
				end
			end
		else
			starvation_elapsed[name] = 0
		end

		local hp = player:get_hp()
		local properties = player:get_properties() or {}
		local hp_max = properties.hp_max or 20

		if hp > 0 and hp < hp_max and hunger >= REGEN_THRESHOLD then
			if regen_wait[name] > 0 then
				regen_wait[name] = math.max(0, regen_wait[name] - dtime)
			else
				regen_elapsed[name] = regen_elapsed[name] + dtime
				while regen_elapsed[name] >= REGEN_INTERVAL and player:get_hp() < hp_max do
					regen_elapsed[name] = regen_elapsed[name] - REGEN_INTERVAL
					player:set_hp(math.min(hp_max, player:get_hp() + 1), {
						type = "set_hp",
						custom_type = modname .. ":natural_regeneration",
					})
				end
			end
		else
			regen_elapsed[name] = 0
		end

		if changed then
			update_hunger_hud(player)
		end

		if save_elapsed[name] >= 5 then
			save_elapsed[name] = 0
			meta:set_float("nexora_hunger_elapsed", hunger_elapsed[name])
			meta:set_float("nexora_starvation_elapsed", starvation_elapsed[name])
		end
	end
end)

minetest.register_chatcommand("nexora_survival", {
	params = "",
	description = "Diagnostico de salud, hambre y dano de NEXORA",
	privs = {},
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then
			return false, "Jugador no disponible."
		end
		local damage_enabled = minetest.settings:get_bool("enable_damage", false)
		local hp = player:get_hp()
		local props = player:get_properties() or {}
		local pos = player:get_pos()
		local armor_groups = player:get_armor_groups() or {}
		local immortal = armor_groups.immortal == 1
		local message = string.format(
			"NEXORA SURVIVAL | dano=%s | inmortal=%s | salud=%d/%d | hambre=%d/20 | posicion Y=%.2f",
			damage_enabled and "ACTIVO" or "INACTIVO",
			immortal and "SI" or "NO",
			hp,
			props.hp_max or 20,
			get_hunger(player),
			pos and pos.y or 0
		)
		return true, message
	end,
})

minetest.log("action", "[NEXORA] Supervivencia Fase 1: salud, hambre, HUD de comida, regeneracion y diagnostico cargados.")
