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

-- Variantes visuales del catalogo de madera (texturas 16x16).
-- No se agregan recetas ni se entregan objetos automáticamente.
local wood_variants = {
	{"acacia", "acacia"}, {"birch", "abedul"}, {"cherry", "cerezo"},
	{"crimson", "carmesi"}, {"dark_oak", "roble oscuro"}, {"jungle", "jungla"},
	{"mangrove", "manglar"}, {"oak", "roble"}, {"spruce", "abeto"},
	{"warped", "distorsionado"},
}

for _, variant in ipairs(wood_variants) do
	local id, label = variant[1], variant[2]
	minetest.register_node(modname .. ":log_" .. id, {
		description = "Tronco de " .. label .. " NEXORA",
		tiles = {"nexora_log_" .. id .. ".png"},
		paramtype2 = "facedir",
		is_ground_content = false,
		groups = {choppy = 2, tree = 1},
	})
	minetest.register_node(modname .. ":plank_" .. id, {
		description = "Tablones de " .. label .. " NEXORA",
		tiles = {"nexora_plank_" .. id .. ".png"},
		is_ground_content = false,
		groups = {choppy = 3, wood = 1},
	})
end

local leaf_variants = {
	{"acacia", "acacia"}, {"birch", "abedul"}, {"cherry", "cerezo"},
	{"dark_oak", "roble oscuro"}, {"jungle", "jungla"}, {"mangrove", "manglar"},
	{"oak", "roble"}, {"spruce", "abeto"},
}
for _, variant in ipairs(leaf_variants) do
	local id, label = variant[1], variant[2]
	minetest.register_node(modname .. ":leaves_" .. id, {
		description = "Hojas de " .. label .. " NEXORA",
		drawtype = "allfaces_optional",
		tiles = {"nexora_leaves_" .. id .. ".png"},
		use_texture_alpha = "clip",
		paramtype = "light",
		sunlight_propagates = true,
		is_ground_content = false,
		waving = 1,
		groups = {snappy = 3, leafdecay = 3, leaves = 1},
	})
end

-- Cofre funcional con 24 espacios; sin receta o entrega automática.
minetest.register_node(modname .. ":chest", {
	description = "Cofre NEXORA",
	tiles = {"nexora_chest.png"},
	paramtype2 = "facedir",
	is_ground_content = false,
	groups = {choppy = 2},
	on_construct = function(pos)
		local inv = minetest.get_meta(pos):get_inventory()
		inv:set_size("main", 24)
	end,
	on_rightclick = function(pos, node, clicker, itemstack)
		if not clicker or not clicker:is_player() then return itemstack end
		local player = clicker:get_player_name()
		local node_inv = "nodemeta:" .. pos.x .. "," .. pos.y .. "," .. pos.z
		local formspec = "formspec_version[4]size[8.5,9.5]" ..
			"label[0.35,0.15;COFRE NEXORA]" ..
			"list[" .. node_inv .. ";main;0.25,0.55;8,3;]" ..
			"list[current_player;main;0.25,4.65;8,4;]" ..
			"listring[" .. node_inv .. ";main]" ..
			"listring[current_player;main]"
		minetest.show_formspec(player, modname .. ":chest_" ..
			pos.x .. "_" .. pos.y .. "_" .. pos.z, formspec)
		return itemstack
	end,
})

-- Puerta y trampilla simples, con alternancia abierta/cerrada al pulsar.
local door_closed = modname .. ":door_oak"
local door_open = modname .. ":door_oak_open"
local door_closed_box = {type = "fixed", fixed = {-0.5, -0.5, -0.0625, 0.5, 0.5, 0.0625}}
local door_open_box = {type = "fixed", fixed = {-0.0625, -0.5, -0.5, 0.0625, 0.5, 0.5}}
local function toggle_pair(pos, node, clicker, itemstack, closed_name, open_name)
	if not clicker or not clicker:is_player() then return itemstack end
	minetest.swap_node(pos, {
		name = node.name == closed_name and open_name or closed_name,
		param2 = node.param2,
	})
	return itemstack
end
local function door_def(open)
	return {
		description = open and "Puerta de roble abierta" or "Puerta de roble",
		drawtype = "nodebox",
		node_box = open and door_open_box or door_closed_box,
		selection_box = open and door_open_box or door_closed_box,
		tiles = {"nexora_door_oak.png"},
		paramtype = "light", paramtype2 = "facedir",
		is_ground_content = false,
		groups = open and {choppy = 2, not_in_creative_inventory = 1} or {choppy = 2},
		drop = door_closed,
		on_rightclick = function(pos, node, clicker, itemstack)
			return toggle_pair(pos, node, clicker, itemstack, door_closed, door_open)
		end,
	}
end
minetest.register_node(door_closed, door_def(false))
minetest.register_node(door_open, door_def(true))

local trapdoor_closed = modname .. ":trapdoor_oak"
local trapdoor_open = modname .. ":trapdoor_oak_open"
local trapdoor_closed_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.375, 0.5}}
local trapdoor_open_box = {type = "fixed", fixed = {-0.0625, -0.5, -0.5, 0.0625, 0.5, 0.5}}
local function trapdoor_def(open)
	return {
		description = open and "Trampilla de roble abierta" or "Trampilla de roble",
		drawtype = "nodebox",
		node_box = open and trapdoor_open_box or trapdoor_closed_box,
		selection_box = open and trapdoor_open_box or trapdoor_closed_box,
		tiles = {"nexora_trapdoor_oak.png"},
		paramtype = "light", paramtype2 = "facedir",
		is_ground_content = false,
		groups = open and {choppy = 2, not_in_creative_inventory = 1} or {choppy = 2},
		drop = trapdoor_closed,
		on_rightclick = function(pos, node, clicker, itemstack)
			return toggle_pair(pos, node, clicker, itemstack, trapdoor_closed, trapdoor_open)
		end,
	}
end
minetest.register_node(trapdoor_closed, trapdoor_def(false))
minetest.register_node(trapdoor_open, trapdoor_def(true))

minetest.register_node(modname .. ":sign_oak", {
	description = "Cartel de roble",
	drawtype = "nodebox",
	node_box = {type = "fixed", fixed = {
		{-0.44, -0.25, -0.05, 0.44, 0.40, 0.05},
		{-0.04, -0.5, -0.03, 0.04, -0.25, 0.03},
	}},
	selection_box = {type = "fixed", fixed = {-0.44, -0.5, -0.05, 0.44, 0.40, 0.05}},
	tiles = {"nexora_sign_oak.png"},
	paramtype = "light", paramtype2 = "facedir",
	is_ground_content = false, walkable = false,
	groups = {choppy = 2},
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
	tiles = {"nexora_mar_agua_profunda.png"},
	special_tiles = {
		{name = "nexora_mar_agua_superficial.png", backface_culling = false},
		{name = "nexora_mar_agua_turquesa.png", backface_culling = true},
	},
	waving = 3,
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
	tiles = {"nexora_mar_agua_profunda.png"},
	special_tiles = {
		{name = "nexora_mar_agua_superficial.png", backface_culling = false},
	},
	waving = 3,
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
