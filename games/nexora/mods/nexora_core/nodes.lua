-- NEXORA CORE: bloques y vegetacion
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_node(modname .. ":nexora_block", {
	description = "Bloque NEXORA",
	tiles = {"nexora_block.png"},
	is_ground_content = true,
	groups = {cracky = 3}
})

minetest.register_node(modname .. ":dirt", {
	description = "Tierra NEXORA",
	tiles = {"nexora_dirt.png"},
	is_ground_content = true,
	groups = {crumbly = 3}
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
	groups = {crumbly = 3},
	drop = modname .. ":dirt"
})

minetest.register_node(modname .. ":stone", {
	description = "Piedra NEXORA",
	tiles = {"nexora_stone.png"},
	is_ground_content = true,
	groups = {cracky = 3},
	-- Se puede romper a mano, pero solo los picos entregan piedra.
	drop = {
		max_items = 1,
		items = {
			{items = {modname .. ":cobblestone"}, tools = {
				modname .. ":pick_wood",
				modname .. ":pick_stone"
			}}
		}
	}
})

-- El adoquín es el resultado de minar piedra con un pico.
-- No aparece como terreno natural ni se fabrica en cuadrícula.
minetest.register_node(modname .. ":cobblestone", {
	description = "Adoquín NEXORA",
	tiles = {"nexora_cobblestone.png"},
	is_ground_content = false,
	groups = {cracky = 3, stone = 1},
	drop = modname .. ":cobblestone",
})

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

minetest.register_node(modname .. ":leaves", {
	description = "Hojas de arbol NEXORA",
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

minetest.register_node(modname .. ":bush", {
	description = "Arbusto silvestre",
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
	groups = {cracky = 3, flora = 1, attached_node = 1},
	drop = modname .. ":berries"
})


-- Agua de NEXORA: fuente y corriente para beber y rellenar cantimploras.
local function water_rightclick(pos, node, clicker, itemstack)
	if not clicker or not clicker:is_player() then return itemstack end
	if itemstack and itemstack:get_name() == modname .. ":canteen_empty" then
		itemstack:set_name(modname .. ":canteen_water")
		itemstack:get_meta():set_int("charges", 3)
		minetest.chat_send_player(clicker:get_player_name(), "Cantimplora rellenada: 3 usos.")
		return itemstack
	end

	local survival_api = _G.nexora_core_api
	if survival_api and survival_api.add_hydration then
		if survival_api.add_hydration(clicker, 4) then
			minetest.chat_send_player(clicker:get_player_name(), "Has bebido agua: +4 de hidratacion.")
		else
			minetest.chat_send_player(clicker:get_player_name(), "Tu hidratacion ya esta completa.")
		end
	end
	return itemstack
end

local water_source = modname .. ":water_source"
local water_flowing = modname .. ":water_flowing"

minetest.register_node(water_flowing, {
	description = "Agua NEXORA en movimiento",
	drawtype = "flowingliquid",
	tiles = {"nexora_water.png"},
	special_tiles = {
		{name = "nexora_water.png", backface_culling = false},
		{name = "nexora_water.png", backface_culling = true},
	},
	use_texture_alpha = "blend",
	paramtype = "light",
	paramtype2 = "flowingliquid",
	walkable = false,
	pointable = true,
	diggable = false,
	buildable_to = true,
	drop = "",
	liquidtype = "flowing",
	liquid_alternative_flowing = water_flowing,
	liquid_alternative_source = water_source,
	liquid_viscosity = 1,
	liquid_range = 8,
	liquid_move_physics = true,
	post_effect_color = {a = 85, r = 35, g = 115, b = 190},
	groups = {water = 3, liquid = 3, not_in_creative_inventory = 1},
	on_rightclick = water_rightclick,
})

minetest.register_node(water_source, {
	description = "Agua NEXORA",
	drawtype = "liquid",
	tiles = {"nexora_water.png"},
	special_tiles = {
		{name = "nexora_water.png", backface_culling = false},
	},
	use_texture_alpha = "blend",
	paramtype = "light",
	walkable = false,
	pointable = true,
	diggable = false,
	buildable_to = true,
	drop = "",
	liquidtype = "source",
	liquid_alternative_flowing = water_flowing,
	liquid_alternative_source = water_source,
	liquid_viscosity = 1,
	liquid_range = 8,
	liquid_renewable = true,
	liquid_move_physics = true,
	post_effect_color = {a = 85, r = 35, g = 115, b = 190},
	groups = {water = 3, liquid = 3},
	on_rightclick = water_rightclick,
})

minetest.log("action", "[NEXORA] Bloques y vegetacion registrados.")
