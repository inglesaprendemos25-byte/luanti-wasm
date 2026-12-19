-- NEXORA CORE: sistema de hambre, barra visible y alimentos.

local modname = minetest.get_current_modname() or "nexora_core"

local MAX_HUNGER = 20
local HUNGER_INTERVAL = 60
local STARVATION_INTERVAL = 8
local HUNGER_COLOR = 0xF4D58D

local hunger_timers = {}
local starvation_timers = {}
local hud_timers = {}
local hunger_hud = {}

local function get_hunger(player)
	local meta = player:get_meta()
	if meta:get_int("nexora_hunger_initialized") ~= 1 then
		meta:set_int("nexora_hunger", MAX_HUNGER)
		meta:set_int("nexora_hunger_initialized", 1)
	end
	return math.max(0, math.min(MAX_HUNGER, meta:get_int("nexora_hunger")))
end

local function hunger_text(value)
	local filled = math.floor((value + 1) / 2)
	local bar = string.rep("|", filled) .. string.rep(".", 10 - filled)
	return "HAMBRE: " .. value .. "/" .. MAX_HUNGER .. "  [" .. bar .. "]"
end

local function update_hunger_hud(player)
	local name = player:get_player_name()
	local text = hunger_text(get_hunger(player))
	local id = hunger_hud[name]
	if id and player:hud_get(id) then
		player:hud_change(id, "text", text)
	else
		hunger_hud[name] = player:hud_add({
			hud_elem_type = "text",
			position = {x = 0, y = 0},
			offset = {x = 16, y = 18},
			alignment = {x = 0, y = 0},
			text = text,
			number = HUNGER_COLOR
		})
	end
end

-- API compartida para que los alimentos del catalogo recuperen hambre.
_G.nexora_core_api = _G.nexora_core_api or {}
function nexora_core_api.add_hunger(player, amount)
	if not player or not player:is_player() then return false end
	local current = get_hunger(player)
	if current >= MAX_HUNGER then return false end
	local next_value = math.min(MAX_HUNGER, current + math.max(0, amount or 0))
	if next_value <= current then return false end
	player:get_meta():set_int("nexora_hunger", next_value)
	update_hunger_hud(player)
	return true
end

minetest.register_craftitem(modname .. ":berries", {
	description = "Bayas silvestres (+5 hambre)",
	inventory_image = "nexora_bush.png",
	stack_max = 99,
	on_use = function(itemstack, user)
		if user and user:is_player() and nexora_core_api.add_hunger(user, 5) then
			itemstack:take_item()
		end
		return itemstack
	end
})

minetest.register_on_joinplayer(function(player)
	get_hunger(player)
	update_hunger_hud(player)
	local name = player:get_player_name()
	hunger_timers[name] = 0
	starvation_timers[name] = 0
	hud_timers[name] = 0
end)

minetest.register_on_respawnplayer(function(player)
	player:get_meta():set_int("nexora_hunger", MAX_HUNGER)
	player:get_meta():set_int("nexora_hunger_initialized", 1)
	update_hunger_hud(player)
end)

minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	hunger_timers[name] = nil
	starvation_timers[name] = nil
	hud_timers[name] = nil
	hunger_hud[name] = nil
end)

minetest.register_globalstep(function(dtime)
	for _, player in ipairs(minetest.get_connected_players()) do
		local name = player:get_player_name()
		hunger_timers[name] = (hunger_timers[name] or 0) + dtime
		starvation_timers[name] = starvation_timers[name] or 0
		hud_timers[name] = (hud_timers[name] or 0) + dtime
		while hunger_timers[name] >= HUNGER_INTERVAL do
			hunger_timers[name] = hunger_timers[name] - HUNGER_INTERVAL
			player:get_meta():set_int("nexora_hunger", math.max(0, get_hunger(player) - 1))
		end
		if get_hunger(player) <= 0 then
			starvation_timers[name] = starvation_timers[name] + dtime
			if starvation_timers[name] >= STARVATION_INTERVAL then
				starvation_timers[name] = starvation_timers[name] - STARVATION_INTERVAL
				local hp = player:get_hp()
				if hp > 0 then player:set_hp(hp - 1, {type = "set_hp", from = "mod"}) end
			end
		else
			starvation_timers[name] = 0
		end
		if hud_timers[name] >= 1 then
			hud_timers[name] = 0
			update_hunger_hud(player)
		end
	end
end)

minetest.log("action", "[NEXORA] Hambre, HUD y API de alimentos cargados.")
