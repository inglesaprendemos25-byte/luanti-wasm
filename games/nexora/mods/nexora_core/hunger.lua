-- NEXORA CORE: sistema inicial de hambre y alimento
local modname = minetest.get_current_modname() or "nexora_core"

local MAX_HUNGER = 20
local HUNGER_INTERVAL = 60
local STARVATION_INTERVAL = 8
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
	return "HAMBRE  [" .. bar .. "]  " .. value .. "/" .. MAX_HUNGER
end

local function update_hunger_hud(player)
	local name = player:get_player_name()
	local value = get_hunger(player)
	local text = hunger_text(value)
	local id = hunger_hud[name]

	if id and player:hud_get(id) then
		player:hud_change(id, "text", text)
	else
		hunger_hud[name] = player:hud_add({
			hud_elem_type = "text",
			name = "NEXORA hunger",
			position = {x = 0, y = 0},
			offset = {x = 16, y = 16},
			alignment = {x = 0, y = 0},
			text = text,
			number = 0xF4D58D,
			scale = {x = 100, y = 100},
			z_index = 100
		})
	end
end

minetest.register_craftitem(modname .. ":berries", {
	description = "Bayas silvestres (+5 hambre)",
	inventory_image = "nexora_bush.png",
	stack_max = 99,
	on_use = function(itemstack, user)
		if not user or not user:is_player() then
			return itemstack
		end
		local meta = user:get_meta()
		local current = get_hunger(user)
		if current >= MAX_HUNGER then
			minetest.chat_send_player(user:get_player_name(), "No tienes hambre.")
			return itemstack
		end
		meta:set_int("nexora_hunger", math.min(MAX_HUNGER, current + 5))
		itemstack:take_item()
		update_hunger_hud(user)
		return itemstack
	end
})

minetest.register_on_joinplayer(function(player)
	get_hunger(player)
	update_hunger_hud(player)
	hunger_timers[player:get_player_name()] = 0
	starvation_timers[player:get_player_name()] = 0
	hud_timers[player:get_player_name()] = 0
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
			local meta = player:get_meta()
			meta:set_int("nexora_hunger", math.max(0, get_hunger(player) - 1))
		end

		if get_hunger(player) <= 0 then
			starvation_timers[name] = starvation_timers[name] + dtime
			if starvation_timers[name] >= STARVATION_INTERVAL then
				starvation_timers[name] = starvation_timers[name] - STARVATION_INTERVAL
				local hp = player:get_hp()
				if hp > 0 then
					player:set_hp(hp - 1, {type = "set_hp", from = "mod"})
				end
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

minetest.log("action", "[NEXORA] Barra de hambre, desgaste y bayas cargados")
