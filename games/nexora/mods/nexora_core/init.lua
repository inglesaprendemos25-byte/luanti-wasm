-- =================================
-- NEXORA CORE
-- Primeros bloques del juego
-- =================================

-- Bloque principal NEXORA
minetest.register_node("nexora_core:nexora_block", {
	description = "Bloque NEXORA",
	tiles = {"nexora_block.png"},
	is_ground_content = true,
	groups = {
		cracky = 3,
		oddly_breakable_by_hand = 3
	}
})

-- Tierra base NEXORA
minetest.register_node("nexora_core:dirt", {
	description = "Tierra NEXORA",
	tiles = {"nexora_dirt.png"},
	is_ground_content = true,
	groups = {
		crumbly = 3,
		oddly_breakable_by_hand = 3
	}
})

-- Césped NEXORA (arriba, abajo y 4 lados)
minetest.register_node("nexora_core:grass", {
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
	groups = {
		crumbly = 3,
		oddly_breakable_by_hand = 3
	},
	drop = "nexora_core:dirt"
})

-- Piedra NEXORA
minetest.register_node("nexora_core:stone", {
	description = "Piedra NEXORA",
	tiles = {"nexora_stone.png"},
	is_ground_content = true,
	groups = {
		cracky = 3
	}
})

-- Madera NEXORA (arriba/abajo y 4 lados)
minetest.register_node("nexora_core:wood", {
	description = "Madera NEXORA",
	tiles = {
		"nexora_wood_top.png",
		"nexora_wood_top.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png",
		"nexora_wood_side.png"
	},
	groups = {
		choppy = 2,
		oddly_breakable_by_hand = 2
	}
})

minetest.log("action", "[NEXORA] Primeros bloques con texturas registrados")
