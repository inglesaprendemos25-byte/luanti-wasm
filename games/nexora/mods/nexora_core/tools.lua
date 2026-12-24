-- games/nexora/mods/nexora_core/tools.lua
local modname = minetest.get_current_modname() or "nexora_core"

-- La mano vacia puede romper bloques naturales lentamente.
-- La herramienta adecuada reduce el tiempo y determina los drops.
minetest.override_item("", {
	tool_capabilities = {
		full_punch_interval = 1.0,
		max_drop_level = 0,
		groupcaps = {
			cracky = {times = {[1] = 120.0, [2] = 90.0, [3] = 60.0}, uses = 0, maxlevel = 3},
			crumbly = {times = {[1] = 12.0, [2] = 9.0, [3] = 6.0}, uses = 0, maxlevel = 3},
			choppy = {times = {[1] = 24.0, [2] = 18.0, [3] = 12.0}, uses = 0, maxlevel = 3},
			snappy = {times = {[1] = 10.0, [2] = 7.0, [3] = 4.0}, uses = 0, maxlevel = 3},
			oddly_breakable_by_hand = {times = {[1] = 8.0, [2] = 5.0, [3] = 3.0}, uses = 0, maxlevel = 3}
		},
		damage_groups = {fleshy = 1}
	}
})

-- Pico de madera: primera herramienta de progresion.
-- La madera se tala a mano; las tablas y palos permiten fabricar este pico.
minetest.register_tool(modname .. ":pick_wood", {
	description = "Pico de madera NEXORA",
	inventory_image = "nexora_tool_pick_wood.png",
	tool_capabilities = {
		full_punch_interval = 1.2,
		max_drop_level = 0,
		groupcaps = {
			cracky = {times = {[3] = 2.8}, uses = 20, maxlevel = 0}
		},
		damage_groups = {fleshy = 2}
	}
})

minetest.register_tool(modname .. ":pick_stone", {
	description = "Pico de piedra NEXORA",
	inventory_image = "nexora_tool_pick_stone.png",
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

-- Espada de piedra NEXORA. Su receta usa dos adoquines y un palo.
minetest.register_tool(modname .. ":sword_stone", {
	description = "Espada de piedra NEXORA",
	inventory_image = "nexora_tool_sword_stone.png",
	groups = {weapon = 1},
	tool_capabilities = {
		full_punch_interval = 1.1,
		max_drop_level = 0,
		groupcaps = {
			snappy = {times = {[1] = 2.0, [2] = 1.3, [3] = 0.8}, uses = 131, maxlevel = 1},
		},
		damage_groups = {fleshy = 6},
	},
})

minetest.log("action", "[NEXORA] Herramientas de recoleccion registradas")
