-- NEXORA CORE: recetas verificadas y lista blanca del libro de recetas.
-- UI, spawn natural y resultados de crafteo se mantienen como categorías distintas.
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_craftitem(modname .. ":planks", {
	description = "Tablones NEXORA",
	inventory_image = "nexora_wood_top.png",
	groups = {wood = 1},
})

minetest.register_craftitem(modname .. ":stick", {
	description = "Palo NEXORA",
	inventory_image = "nexora_wood_side.png",
})

-- 1 tronco natural -> 4 tablones. Cabe en el inventario 2x2.
minetest.register_craft({
	output = modname .. ":planks 4",
	recipe = {
		{modname .. ":wood"},
	},
})

-- 2 tablones en vertical -> 4 palos. Inventario 2x2.
minetest.register_craft({
	output = modname .. ":stick 4",
	recipe = {
		{modname .. ":planks"},
		{modname .. ":planks"},
	},
})

-- 4 tablones -> 1 bloque de mesa de trabajo. Inventario 2x2.
minetest.register_craft({
	output = modname .. ":crafting_table",
	recipe = {
		{modname .. ":planks", modname .. ":planks"},
		{modname .. ":planks", modname .. ":planks"},
	},
})

-- Pico de madera: 3 tablones + 2 palos. Mesa 3x3.
minetest.register_craft({
	output = modname .. ":pick_wood",
	recipe = {
		{modname .. ":planks", modname .. ":planks", modname .. ":planks"},
		{"", modname .. ":stick", ""},
		{"", modname .. ":stick", ""},
	},
})

-- Pico de piedra: 3 adoquines + 2 palos. Mesa 3x3.
minetest.register_craft({
	output = modname .. ":pick_stone",
	recipe = {
		{modname .. ":cobblestone", modname .. ":cobblestone", modname .. ":cobblestone"},
		{"", modname .. ":stick", ""},
		{"", modname .. ":stick", ""},
	},
})

-- Hacha de piedra: patrón clásico de 3 adoquines y 2 palos.
minetest.register_craft({
	output = modname .. ":axe_stone",
	recipe = {
		{modname .. ":cobblestone", modname .. ":cobblestone"},
		{modname .. ":cobblestone", modname .. ":stick"},
		{"", modname .. ":stick"},
	},
})

-- Pala de piedra: 1 adoquín y 2 palos en vertical.
minetest.register_craft({
	output = modname .. ":shovel_stone",
	recipe = {
		{modname .. ":cobblestone"},
		{modname .. ":stick"},
		{modname .. ":stick"},
	},
})

-- Espada de piedra: 2 adoquines y 1 palo en columna.
minetest.register_craft({
	output = modname .. ":sword_stone",
	recipe = {
		{"", modname .. ":cobblestone", ""},
		{"", modname .. ":cobblestone", ""},
		{"", modname .. ":stick", ""},
	},
})

-- Única fuente autorizada para mostrar recetas en el libro.
-- No se enumeran sistemas de UI ni resultados sin una receta registrada.
_G.nexora_crafting_catalog = {
	{output = modname .. ":planks", station = "inventory", category = "materials"},
	{output = modname .. ":stick", station = "inventory", category = "materials"},
	{output = modname .. ":crafting_table", station = "inventory", category = "blocks"},
	{output = modname .. ":pick_wood", station = "crafting_table", category = "tools"},
	{output = modname .. ":pick_stone", station = "crafting_table", category = "tools"},
	{output = modname .. ":axe_stone", station = "crafting_table", category = "tools"},
	{output = modname .. ":shovel_stone", station = "crafting_table", category = "tools"},
	{output = modname .. ":sword_stone", station = "crafting_table", category = "tools"},
}

minetest.log("action", "[NEXORA] Recetas verificadas: tablones, palos, mesa y herramientas de madera/piedra.")
