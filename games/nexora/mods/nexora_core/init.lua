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

-- =================================
-- GENERADOR INICIAL DEL TERRENO NEXORA
-- =================================

minetest.register_on_generated(function(minp, maxp, blockseed)
	for x = minp.x, maxp.x do
		for z = minp.z, maxp.z do
			-- Relieve suave con césped en la superficie, tierra debajo y piedra al fondo
			local surface_y = math.floor(
				4 + 2 * math.sin(x * 0.05) + 2 * math.cos(z * 0.05)
			)

			for y = minp.y, maxp.y do
				local pos = {x = x, y = y, z = z}

				if y < surface_y - 3 then
					minetest.set_node(pos, {name = "nexora_core:stone"})
				elseif y < surface_y then
					minetest.set_node(pos, {name = "nexora_core:dirt"})
				elseif y == surface_y then
					minetest.set_node(pos, {name = "nexora_core:grass"})
				end
			end
		end
	end
end)

minetest.log("action", "[NEXORA] Generador del primer terreno registrado")
