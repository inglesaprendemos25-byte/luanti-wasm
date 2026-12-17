-- games/nexora/mods/nexora_core/nodes.lua
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_node(modname .. ":nexora_block", {
	description = "Bloque NEXORA",
	tiles = {"nexora_block.png"},
	is_ground_content = true,
	groups = {cracky = 3, oddly_breakable_by_hand = 3}
})

minetest.register_node(modname .. ":dirt", {
	description = "Tierra NEXORA",
	tiles = {"nexora_dirt.png"},
	is_ground_content = true,
	groups = {crumbly = 3, oddly_breakable_by_hand = 3}
})

minetest.register_node(modname .. ":grass", {
	description = "Cesped NEXORA",
	tiles = {
		"nexora_grass_top.png",
		"nexora_dirt.png",
		"nexora_grass_side.png",
		"nexora_grass_side.png",
		"nexora_grass_side.png",
		"nexora_grass_side.png"
	},
	is_ground_content = true,
	groups = {crumbly = 3, oddly_breakable_by_hand = 3},
	drop = modname .. ":dirt"
})

minetest.register_node(modname .. ":stone", {
	description = "Piedra NEXORA",
	tiles = {"nexora_stone.png"},
	is_ground_content = true,
	groups = {cracky = 3}
})

minetest.register_node(modname .. ":wood", {
	description = "Madera NEXORA",
	tiles = {
		"nexora_wood_top.png",
		"nexora_wood_top.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png"
	},
	groups = {choppy = 2, oddly_breakable_by_hand = 2, tree = 1}
})

minetest.register_node(modname .. ":leaves", {
	description = "Hojas NEXORA",
	tiles = {"nexora_grass_top.png"},
	paramtype = "light",
	drawtype = "allfaces_optional",
	walkable = true,
	groups = {snappy = 3, leafdecay = 3, leaves = 1}
})

minetest.register_node(modname .. ":bush", {
	description = "Vegetacion NEXORA",
	tiles = {"nexora_grass_top.png"},
	inventory_image = "nexora_grass_top.png",
	wield_image = "nexora_grass_top.png",
	drawtype = "plantlike",
	paramtype = "light",
	walkable = false,
	buildable_to = true,
	selection_box = {
		type = "fixed",
		fixed = {-0.4, -0.5, -0.4, 0.4, 0.2, 0.4}
	},
	groups = {snappy = 3, flora = 1, attached_node = 1}
})

minetest.log("action", "[NEXORA] Nodos, arboles y vegetacion cargados")
