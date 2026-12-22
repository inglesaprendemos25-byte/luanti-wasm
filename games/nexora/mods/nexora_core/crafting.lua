-- games/nexora/mods/nexora_core/crafting.lua
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_craftitem(modname .. ":planks", {
	description = "Tablas NEXORA",
	inventory_image = "nexora_wood_top.png"
})

minetest.register_craftitem(modname .. ":stick", {
	description = "Palo NEXORA",
	inventory_image = "nexora_wood_side.png"
})

-- 1 tronco de madera -> 4 tablas
minetest.register_craft({
	output = modname .. ":planks 4",
	recipe = {
		{modname .. ":wood"}
	}
})

-- 2 tablas en vertical -> 4 palos
minetest.register_craft({
	output = modname .. ":stick 4",
	recipe = {
		{modname .. ":planks"},
		{modname .. ":planks"}
	}
})

-- Progresion inicial: 3 tablas + 2 palos -> pico de madera.
minetest.register_craft({
	output = modname .. ":pick_wood",
	recipe = {
		{modname .. ":planks", modname .. ":planks", modname .. ":planks"},
		{"", modname .. ":stick", ""},
		{"", modname .. ":stick", ""}
	}
})

-- Receta del pico de piedra
minetest.register_craft({
	output = modname .. ":pick_stone",
	recipe = {
		{modname .. ":stone", modname .. ":stone", modname .. ":stone"},
		{"", modname .. ":stick", ""},
		{"", modname .. ":stick", ""}
	}
})

-- Receta del hacha de piedra
minetest.register_craft({
	output = modname .. ":axe_stone",
	recipe = {
		{modname .. ":stone", modname .. ":stone"},
		{modname .. ":stone", modname .. ":stick"},
		{"", modname .. ":stick"}
	}
})

-- Receta de la pala de piedra
minetest.register_craft({
	output = modname .. ":shovel_stone",
	recipe = {
		{modname .. ":stone"},
		{modname .. ":stick"},
		{modname .. ":stick"}
	}
})


-- Cantimplora reutilizable: se rellena haciendo clic derecho sobre agua NEXORA.
minetest.register_craft({
	output = modname .. ":canteen_empty",
	recipe = {
		{modname .. ":planks", "", modname .. ":planks"},
		{"", modname .. ":stick", ""},
		{modname .. ":planks", "", modname .. ":planks"}
	}
})

-- Cuatro tablas en cuadrado -> mesa de trabajo 3x3.
minetest.register_craft({
	output = modname .. ":crafting_table",
	recipe = {
		{modname .. ":planks", modname .. ":planks"},
		{modname .. ":planks", modname .. ":planks"}
	}
})

minetest.log("action", "[NEXORA] Sistema de fabricacion registrado")
