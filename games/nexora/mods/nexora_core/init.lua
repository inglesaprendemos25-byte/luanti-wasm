-- NEXORA CORE
-- Primer bloque del juego

minetest.register_node("nexora_core:nexora_block", {
    description = "Bloque NEXORA",
    tiles = {"nexora_block.png"},
    groups = {
        cracky = 3,
        oddly_breakable_by_hand = 3
    }
})

minetest.register_on_mods_loaded(function()
    minetest.log("action", "[NEXORA] NEXORA CORE cargado correctamente")
end)
