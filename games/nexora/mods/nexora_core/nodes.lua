-- NEXORA CORE: bloques y vegetacion
local modname = minetest.get_current_modname() or "nexora_core"

-- Bloque base
minetest.register_node(modname .. ":nexora_block", {
	description = "Bloque NEXORA",
	tiles = {"nexora_block.png"},
	is_ground_content = true,
	groups = {cracky = 3, oddly_breakable_by_hand = 3}
})

-- Suelo
minetest.register_node(modname .. ":dirt", {
	description = "Tierra NEXORA",
	tiles = {"nexora_dirt.png"},
	is_ground_content = true,
	groups = {crumbly = 3, oddly_breakable_by_hand = 3}
})

-- Cesped con textura superior, inferior y laterales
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

-- Piedra
minetest.register_node(modname .. ":stone", {
	description = "Piedra NEXORA",
	tiles = {"nexora_stone.png"},
	is_ground_content = true,
	groups = {cracky = 3}
})

-- Tronco: extremos y corteza
minetest.register_node(modname .. ":wood", {
	description = "Tronco NEXORA",
	tiles = {
		"nexora_wood_top.png",
		"nexora_wood_top.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png"
	},
	paramtype2 = "facedir",
	is_ground_content = false,
	groups = {choppy = 2, oddly_breakable_by_hand = 2, tree = 1}
})

-- Hojas de arbol con textura NEXORA transparente
minetest.register_node(modname .. ":leaves", {
	description = "Hojas NEXORA",
	drawtype = "allfaces_optional",
	tiles = {"nexora_leaves.png"},
	use_texture_alpha = "clip",
	paramtype = "light",
	sunlight_propagates = true,
	is_ground_content = false,
	waving = 1,
	groups = {snappy = 3, leafdecay = 3, leaves = 1},
	drop = {
		max_items = 1,
		items = {
			{items = {modname .. ":leaves"}, rarity = 8},
			{items = {}}
		}
	}
})

-- Arbusto decorativo con una variante mas oscura de la vegetacion
minetest.register_node(modname .. ":bush", {
	description = "Arbusto NEXORA",
	drawtype = "plantlike",
	tiles = {"nexora_bush.png"},
	inventory_image = "nexora_bush.png",
	wield_image = "nexora_bush.png",
	use_texture_alpha = "clip",
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	buildable_to = true,
	waving = 1,
	selection_box = {
		type = "fixed",
		fixed = {-0.35, -0.5, -0.35, 0.35, 0.25, 0.35}
	},
	groups = {snappy = 3, flora = 1, attached_node = 1, oddly_breakable_by_hand = 3}
})

-- Alias esenciales para los generadores internos de Luanti.
-- NEXORA crea su propio terreno y todavia no incluye agua; usar aire evita
-- referencias a nodos "default" que no existen dentro de este juego.
minetest.register_alias("mapgen_stone", modname .. ":stone")
minetest.register_alias("mapgen_water_source", "air")
minetest.register_alias("mapgen_river_water_source", "air")

minetest.log("action", "[NEXORA] Bloques, troncos, hojas y arbustos registrados")
