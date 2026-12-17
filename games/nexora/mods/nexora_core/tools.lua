-- games/nexora/mods/nexora_core/tools.lua
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_tool(modname .. ":pick_stone", {
	description = "Pico de piedra NEXORA",
	inventory_image = "nexora_stone.png",
	tool_capabilities = {
		full_punch_interval = 1.0,
		max_drop_level = 1,
		groupcaps = {
			cracky = {times = {[1] = 2.4, [2] = 1.4, [3] = 0.8}, uses = 35, maxlevel = 1}
		},
		damage_groups = {fleshy = 3}
	}
})

minetest.register_tool(modname .. ":axe_stone", {
	description = "Hacha de piedra NEXORA",
	inventory_image = "nexora_wood_side.png",
	tool_capabilities = {
		full_punch_interval = 1.0,
		max_drop_level = 1,
		groupcaps = {
			choppy = {times = {[1] = 2.2, [2] = 1.2, [3] = 0.7}, uses = 35, maxlevel = 1},
			snappy = {times = {[1] = 1.5, [2] = 0.9, [3] = 0.5}, uses = 35, maxlevel = 1}
		},
		damage_groups = {fleshy = 4}
	}
})

minetest.register_tool(modname .. ":shovel_stone", {
	description = "Pala de piedra NEXORA",
	inventory_image = "nexora_dirt.png",
	tool_capabilities = {
		full_punch_interval = 1.1,
		max_drop_level = 1,
		groupcaps = {
			crumbly = {times = {[1] = 1.5, [2] = 0.8, [3] = 0.4}, uses = 40, maxlevel = 1}
		},
		damage_groups = {fleshy = 2}
	}
})

minetest.log("action", "[NEXORA] Herramientas de recoleccion registradas")
