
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

-- Césped NEXORA (textura provisional)
minetest.register_node("nexora_core:grass", {
    description = "Cesped NEXORA",
    tiles = {"nexora_block.png"},
    is_ground_content = true,
    groups = {
        crumbly = 3,
        oddly_breakable_by_hand = 3
    }
})

-- Piedra NEXORA
minetest.register_node("nexora_core:stone", {
    description = "Piedra NEXORA",
    tiles = {"nexora_block.png"},
    is_ground_content = true,
    groups = {
        cracky = 3
    }
})

-- Madera NEXORA
minetest.register_node("nexora_core:wood", {
    description = "Madera NEXORA",
    tiles = {"nexora_block.png"},
    groups = {
        choppy = 2,
        oddly_breakable_by_hand = 2
    }
})

minetest.log("action", "[NEXORA] Primeros bloques registrados")
