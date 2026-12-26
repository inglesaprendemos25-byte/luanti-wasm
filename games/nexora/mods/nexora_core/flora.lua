-- NEXORA CORE: catalogo de 76 recursos originales de 16x16.
-- Las texturas se extraen desde assets/nexora_assets_atlas.png.b64 durante el build.
local modname = minetest.get_current_modname() or "nexora_core"
local api = _G.nexora_core_api or {}

-- Las plantas y hojas se pueden romper con la mano; los grupos de herramienta
-- permiten que las herramientas especializadas las recojan mas rapido.

-- category, id, name, kind, hunger. El orden coincide exactamente con el atlas.
local catalog = {
	{"plants", "bamboo", "Bambu", "plant", 0},
	{"plants", "bamboo_with_leaves", "Bambu con hojas", "plant", 0},
	{"plants", "sugar_cane", "Cana de azucar", "plant", 0},
	{"plants", "vines", "Enredaderas", "plant", 0},
	{"plants", "crimson_fungus", "Hongo carmesi", "plant", 0},
	{"plants", "warped_fungus", "Hongo distorsionado", "plant", 0},
	{"plants", "nether_sprouts", "Brotes del Nether", "plant", 0},
	{"plants", "nether_special_vegetation", "Vegetacion especial del Nether", "cube", 0},

	{"flowers", "allium", "Allium", "plant", 0},
	{"flowers", "poppy", "Amapola", "plant", 0},
	{"flowers", "cornflower", "Azulillo", "plant", 0},
	{"flowers", "dandelion", "Diente de leon", "plant", 0},
	{"flowers", "lily_of_the_valley", "Lirio del valle", "plant", 0},
	{"flowers", "oxeye_daisy", "Margarita ojo de buey", "plant", 0},
	{"flowers", "red_tulip", "Tulipan rojo", "plant", 0},
	{"flowers", "orange_tulip", "Tulipan naranja", "plant", 0},
	{"flowers", "white_tulip", "Tulipan blanco", "plant", 0},
	{"flowers", "pink_tulip", "Tulipan rosa", "plant", 0},
	{"flowers", "rose_bush_legacy", "Arbusto de rosas (referencia antigua)", "plant", 0},
	{"flowers", "peony", "Peonia", "plant", 0},
	{"flowers", "lily_pad_flower", "Lirio de agua (flor)", "plant", 0},

	{"crops", "pumpkin", "Calabaza", "cube", 0},
	{"crops", "sunflower", "Girasol", "plant", 0},
	{"crops", "melon", "Melon", "cube", 0},
	{"crops", "potato", "Papa", "food", 3},
	{"crops", "beetroot", "Remolacha", "food", 2},
	{"crops", "wheat", "Trigo", "item", 0},
	{"crops", "sugar_cane_crop", "Cana de azucar (cultivo)", "plant", 0},
	{"crops", "sweet_berries", "Bayas dulces", "food", 3},
	{"crops", "cocoa_beans", "Cacao / granos de cacao", "item", 0},
	{"crops", "crimson_nether_growth", "Cultivo carmesi del Nether", "plant", 0},
	{"crops", "warped_nether_growth", "Cultivo distorsionado del Nether", "plant", 0},

	{"aquatic", "kelp", "Alga marina", "plant", 0},
	{"aquatic", "sea_pickle", "Pepino de mar", "glow_plant", 0},
	{"aquatic", "red_coral_block", "Coral rojo (bloque)", "cube", 0},
	{"aquatic", "blue_coral_block", "Coral azul (bloque)", "cube", 0},
	{"aquatic", "yellow_coral_block", "Coral amarillo (bloque)", "cube", 0},
	{"aquatic", "purple_coral_block", "Coral purpura (bloque)", "cube", 0},
	{"aquatic", "red_coral_fan", "Abanico de coral rojo", "plant", 0},
	{"aquatic", "blue_coral_fan", "Abanico de coral azul", "plant", 0},
	{"aquatic", "yellow_coral_fan", "Abanico de coral amarillo", "plant", 0},
	{"aquatic", "purple_coral_fan", "Abanico de coral purpura", "plant", 0},
	{"aquatic", "seagrass", "Hierba marina", "plant", 0},
	{"aquatic", "lily_pad", "Lirio de agua (acuatico)", "lily", 0},

	{"trees", "spruce_tree", "Abeto", "sapling", 0},
	{"trees", "acacia_tree", "Acacia", "sapling", 0},
	{"trees", "oak_tree", "Arce (Oak Tree)", "sapling", 0},
	{"trees", "birch_tree", "Abedul", "sapling", 0},
	{"trees", "cherry_tree", "Cerezo japones", "sapling", 0},
	{"trees", "jungle_tree", "Arbol de jungla", "sapling", 0},
	{"trees", "dark_oak_tree", "Roble oscuro", "sapling", 0},
	{"trees", "mangrove_tree", "Manglar", "sapling", 0},
	{"trees", "giant_mushrooms_tree", "Hongos gigantes", "sapling", 0},
	{"trees", "nether_trees", "Arboles del Nether", "sapling", 0},

	{"leaves", "birch_leaves", "Hojas de abedul", "leaf", 0},
	{"leaves", "spruce_leaves", "Hojas de abeto", "leaf", 0},
	{"leaves", "acacia_leaves", "Hojas de acacia", "leaf", 0},
	{"leaves", "cherry_leaves", "Hojas de cerezo", "leaf", 0},
	{"leaves", "oak_leaves", "Hojas de roble", "leaf", 0},
	{"leaves", "dark_oak_leaves", "Hojas de roble oscuro", "leaf", 0},
	{"leaves", "jungle_leaves", "Hojas de jungla", "leaf", 0},
	{"leaves", "mangrove_leaves", "Hojas de manglar", "leaf", 0},
	{"leaves", "crimson_foliage", "Hojas carmesies", "leaf", 0},
	{"leaves", "warped_foliage", "Hojas distorsionadas", "leaf", 0},
	{"leaves", "azalea_leaves", "Hojas de azalea", "leaf", 0},

	{"mushrooms", "crimson_mushroom", "Hongo carmesi", "plant", 0},
	{"mushrooms", "brown_mushroom", "Hongo marron", "food", 2},
	{"mushrooms", "warped_mushroom", "Hongo distorsionado", "plant", 0},
	{"mushrooms", "giant_mushroom", "Hongo gigante (rojo o marron)", "plant", 0},

	{"natural", "snow_layer", "Capa de nieve", "snow_layer", 0},
	{"natural", "snow_block", "Bloque de nieve", "cube", 0},
	{"natural", "ice", "Hielo", "ice", 0},
	{"natural", "dirt_path", "Tierra de camino", "cube", 0},
	{"natural", "cactus", "Cactus", "cactus", 0},
	{"natural", "bamboo_top", "Tallo de bambu con cimas", "plant", 0},
	{"natural", "nether_wart_block", "Bloque de verrugas del Nether", "cube", 0},
}

local function item_name(category, id, kind)
	if kind == "leaf" then return modname .. ":leaves_" .. id end
	if kind == "sapling" then return modname .. ":sapling_" .. id end
	return modname .. ":" .. category .. "_" .. id
end

local function food_on_use(amount)
	return function(stack, user)
		if user and user:is_player() and api.add_hunger and api.add_hunger(user, amount) then
			stack:take_item()
		end
		return stack
	end
end

local function register_plant(def, name, texture)
	minetest.register_node(name, {
		description = def[3], drawtype = "plantlike", tiles = {texture},
		inventory_image = texture, wield_image = texture,
		paramtype = "light", sunlight_propagates = true, use_texture_alpha = "clip",
		walkable = false, buildable_to = true, waving = 1,
		light_source = def[4] == "glow_plant" and 5 or 0,
		selection_box = {type = "fixed", fixed = {-0.38, -0.5, -0.38, 0.38, 0.5, 0.38}},
		groups = {snappy = 3, flora = 1, attached_node = 1},
		drop = name,
	})
end

local function register_cube(name, texture, description)
	minetest.register_node(name, {
		description = description, tiles = {texture}, is_ground_content = false,
		groups = {cracky = 3}, drop = name,
	})
end

local function register_leaf(def, name, texture)
	minetest.register_node(name, {
		description = def[3], drawtype = "allfaces_optional", tiles = {texture},
		paramtype = "light", sunlight_propagates = true, use_texture_alpha = "clip",
		waving = 1, is_ground_content = false,
		groups = {snappy = 3, leaves = 1, leafdecay = 3, flora = 1},
		drop = {max_items = 1, items = {{items = {name}, rarity = 8}, {items = {}}}},
	})
end

local tree_defs = {
	{"spruce_tree", "Abeto", "leaves_spruce", "pine", 8, "log_spruce"},
	{"acacia_tree", "Acacia", "leaves_acacia", "flat", 5, "log_acacia"},
	{"oak_tree", "Arce (Oak Tree)", "leaves_oak", "round", 5, "log_oak"},
	{"birch_tree", "Abedul", "leaves_birch", "round", 6, "log_birch"},
	{"cherry_tree", "Cerezo japones", "leaves_cherry", "wide", 5, "log_cherry"},
	{"jungle_tree", "Arbol de jungla", "leaves_jungle", "jungle", 9, "log_jungle"},
	{"dark_oak_tree", "Roble oscuro", "leaves_dark_oak", "dark", 6, "log_dark_oak"},
	{"mangrove_tree", "Manglar", "leaves_mangrove", "mangrove", 6, "log_mangrove"},
	{"giant_mushrooms_tree", "Hongos gigantes", "mushrooms_giant_mushroom", "mushroom", 5, "wood"},
	{"nether_trees", "Arboles del Nether", "leaves_crimson_foliage", "nether", 7, "log_crimson"},
}

local function can_grow(pos, height, radius)
	local soil = minetest.get_node_or_nil({x = pos.x, y = pos.y - 1, z = pos.z})
	if not soil or (soil.name ~= modname .. ":grass" and soil.name ~= modname .. ":dirt") then return false end
	for y = 1, height + 4 do
		for x = -radius, radius do
			for z = -radius, radius do
				local node = minetest.get_node_or_nil({x = pos.x + x, y = pos.y + y, z = pos.z + z})
				if not node then return false end
				if node.name ~= "air" and not minetest.get_item_group(node.name, "leaves") then return false end
			end
		end
	end
	return true
end

local function grow_tree(pos, tree)
	local radius = (tree[4] == "jungle" or tree[4] == "dark" or tree[4] == "wide" or tree[4] == "pine" or tree[4] == "nether" or tree[4] == "mushroom") and 3 or 2
	if not can_grow(pos, tree[5], radius) then return false end
	local wood = modname .. ":" .. (tree[6] or "wood")
	local leaves = modname .. ":" .. tree[3]
	local top = pos.y + tree[5]
	if tree[4] == "dark" then
		for y = 1, tree[5] do for x = 0, 1 do for z = 0, 1 do minetest.set_node({x=pos.x+x,y=pos.y+y,z=pos.z+z},{name=wood}) end end end
	else
		for y = 1, tree[5] do minetest.set_node({x=pos.x,y=pos.y+y,z=pos.z},{name=wood}) end
	end
	local function leaf(dx, dy, dz)
		minetest.set_node({x=pos.x+dx,y=top+dy,z=pos.z+dz},{name=leaves})
	end
	if tree[4] == "pine" then
		for layer=1,6 do local r=math.min(3,math.max(1,math.floor((7-layer)/1.5))); for dx=-r,r do for dz=-r,r do if math.abs(dx)+math.abs(dz)<=r+1 then leaf(dx,layer-2,dz) end end end end
	elseif tree[4] == "flat" then
		for dy=-1,1 do for dx=-3,3 do for dz=-2,2 do if math.abs(dx)+math.abs(dz)<=5 then leaf(dx,dy,dz) end end end end
	else
		local r = tree[4] == "mangrove" and 2 or 3
		for dy=-1,2 do for dx=-r,r do for dz=-r,r do if dx*dx+dz*dz+(dy*0.8)^2<=r*r+1 then leaf(dx,dy,dz) end end end end
	end
	if tree[4] == "mangrove" then
		for _, o in ipairs({{-1,-1},{1,-1},{-1,1},{1,1}}) do
			minetest.set_node({x=pos.x+o[1],y=pos.y,z=pos.z+o[2]},{name=wood})
		end
	end
	minetest.remove_node(pos)
	return true
end

local tree_by_id = {}
for _, tree in ipairs(tree_defs) do tree_by_id[tree[1]] = tree end

for _, def in ipairs(catalog) do
	local category, id, description, kind, food = unpack(def)
	local name = item_name(category, id, kind)
	local texture = "nexora_" .. category .. "_" .. id .. ".png"
	if kind == "leaf" then
		register_leaf(def, name, texture)
	elseif kind == "sapling" then
		local tree = tree_by_id[id]
		minetest.register_node(name, {
			description = "Planton de " .. description,
			drawtype = "plantlike", tiles = {texture}, inventory_image = texture, wield_image = texture,
			paramtype = "light", sunlight_propagates = true, use_texture_alpha = "clip",
			walkable = false, buildable_to = false,
			selection_box = {type = "fixed", fixed = {-0.4,-0.5,-0.4,0.4,0.5,0.4}},
			groups = {snappy = 3, flora = 1, sapling = 1},
			on_construct = function(pos) minetest.get_node_timer(pos):start(35 + math.random(0, 25)) end,
			on_timer = function(pos) return not grow_tree(pos, tree) end,
		})
	elseif kind == "food" then
		minetest.register_craftitem(name, {description = description, inventory_image = texture, stack_max = 99, on_use = food_on_use(food)})
	elseif kind == "item" then
		minetest.register_craftitem(name, {description = description, inventory_image = texture, stack_max = 99})
	elseif kind == "cube" then
		register_cube(name, texture, description)
	elseif kind == "snow_layer" then
		minetest.register_node(name, {
			description = description, drawtype = "nodebox",
			node_box = {type = "fixed", fixed = {-0.5,-0.5,-0.5,0.5,-0.375,0.5}},
			tiles = {texture}, paramtype = "light", sunlight_propagates = true,
			walkable = false, groups = {crumbly = 3, snowy = 1, flora = 1}, drop = name,
		})
	elseif kind == "ice" then
		minetest.register_node(name, {description=description, tiles={texture}, is_ground_content=false,
			use_texture_alpha="clip", paramtype="light", sunlight_propagates=true,
			groups={cracky=3, slippery=3}, drop=name})
	elseif kind == "cactus" then
		minetest.register_node(name, {description=description, drawtype="nodebox",
			node_box={type="fixed",fixed={-0.31,-0.5,-0.31,0.31,0.5,0.31}},
			tiles={texture}, paramtype="light", sunlight_propagates=true,
			groups={cracky=3}, is_ground_content=false, drop=name})
	elseif kind == "lily" then
		minetest.register_node(name, {description=description, drawtype="nodebox",
			node_box={type="fixed",fixed={-0.5,-0.5,-0.5,0.5,-0.4375,0.5}},
			tiles={texture,texture,texture,texture,texture,texture}, paramtype="light",
			sunlight_propagates=true, use_texture_alpha="clip", walkable=false,
			groups={cracky=3,flora=1}, drop=name})
	else
		register_plant(def, name, texture)
	end
end

-- Atajo de prueba para revisar el catalogo sin llenar el inventario al aparecer.
minetest.register_chatcommand("nexora_catalog", {
	description = "Recibir una unidad de cada recurso del catalogo NEXORA",
	privs = {server = true},
	func = function(player_name)
		local player = minetest.get_player_by_name(player_name)
		if not player then return false, "No se encontro al jugador." end
		local inv = player:get_inventory()
		if not inv then return false, "No se pudo abrir el inventario." end
		inv:set_size("main", math.max(inv:get_size("main"), 96))
		local added = 0
		for _, def in ipairs(catalog) do
			local name = item_name(def[1], def[2], def[4])
			if minetest.registered_items[name] then inv:add_item("main", ItemStack(name)); added = added + 1 end
		end
		return true, "Se anadieron " .. added .. " elementos del catalogo NEXORA."
	end,
})

minetest.log("action", "[NEXORA] Catalogo registrado: 76 elementos y 10 plantones de arbol.")
