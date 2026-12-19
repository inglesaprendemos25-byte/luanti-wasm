-- NEXORA CORE: generacion procedural optimizada para cada zona.
-- El juego selecciona singlenode; NEXORA construye terreno, arboles y vegetacion.

local height_noise = minetest.get_perlin({
	offset = 8,
	scale = 5,
	spread = {x = 160, y = 160, z = 160},
	seed = 9234,
	octaves = 3,
	persist = 0.55,
	lacunarity = 2.0
})

local function get_surface_y(x, z)
	return math.floor(8 + height_noise:get_2d({x = x, y = z}))
end

local function coordinate_roll(x, z, salt)
	local n = (x * 374761393 + z * 668265263 + salt * 1442695041) % 2147483647
	n = (n * 48271) % 2147483647
	return n % 1000
end

local tree_types = {
	{leaf = "nexora_core:leaves_spruce_leaves", style = "pine", height = 8},
	{leaf = "nexora_core:leaves_acacia_leaves", style = "flat", height = 5},
	{leaf = "nexora_core:leaves_oak_leaves", style = "round", height = 5},
	{leaf = "nexora_core:leaves_birch_leaves", style = "round", height = 6},
	{leaf = "nexora_core:leaves_cherry_leaves", style = "wide", height = 5},
	{leaf = "nexora_core:leaves_jungle_leaves", style = "jungle", height = 9},
	{leaf = "nexora_core:leaves_dark_oak_leaves", style = "dark", height = 6},
	{leaf = "nexora_core:leaves_mangrove_leaves", style = "mangrove", height = 6},
}

minetest.register_on_generated(function(minp, maxp)
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	if not vm or not emin or not emax then
		minetest.log("error", "[NEXORA] No se pudo obtener VoxelManip.")
		return
	end

	local area = VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local data = vm:get_data()
	local c_air = minetest.get_content_id("air")
	local c_stone = minetest.get_content_id("nexora_core:stone")
	local c_dirt = minetest.get_content_id("nexora_core:dirt")
	local c_grass = minetest.get_content_id("nexora_core:grass")
	local c_wood = minetest.get_content_id("nexora_core:wood")
	local c_bush = minetest.get_content_id("nexora_core:shrubs_sweet_berry_bush")
	local tree_ids = {}
	for i, spec in ipairs(tree_types) do
		tree_ids[i] = minetest.get_content_id(spec.leaf)
	end

	local flower_names = {
		"nexora_core:flowers_allium",
		"nexora_core:flowers_poppy",
		"nexora_core:flowers_cornflower",
		"nexora_core:flowers_dandelion",
		"nexora_core:flowers_lily_of_the_valley",
		"nexora_core:flowers_oxeye_daisy",
		"nexora_core:flowers_red_tulip",
		"nexora_core:flowers_orange_tulip",
		"nexora_core:flowers_white_tulip",
		"nexora_core:flowers_pink_tulip",
		"nexora_core:flowers_peony"
	}
	local flower_ids = {}
	for i, name in ipairs(flower_names) do
		flower_ids[i] = minetest.get_content_id(name)
	end
	local mushroom_ids = {
		minetest.get_content_id("nexora_core:mushrooms_brown_mushroom"),
		minetest.get_content_id("nexora_core:mushrooms_crimson_mushroom"),
		minetest.get_content_id("nexora_core:mushrooms_warped_mushroom")
	}
	local c_cactus = minetest.get_content_id("nexora_core:other_natural_cactus")
	local c_bamboo = minetest.get_content_id("nexora_core:plants_bamboo")
	local c_sugar_cane = minetest.get_content_id("nexora_core:plants_sugar_cane")
	local ore_ids = {
		coal = minetest.get_content_id("nexora_core:mineral_ores_coal_ore"),
		copper = minetest.get_content_id("nexora_core:mineral_ores_copper_ore"),
		lapis = minetest.get_content_id("nexora_core:mineral_ores_lapis_lazuli_ore"),
		diamond = minetest.get_content_id("nexora_core:mineral_ores_diamond_ore"),
		emerald = minetest.get_content_id("nexora_core:mineral_ores_emerald_ore"),
	}

	-- Guardar una altura por columna evita recalcular el ruido durante la decoracion.
	local heights = {}
	for x = minp.x, maxp.x do
		heights[x] = {}
		for z = minp.z, maxp.z do
			local surface_y = get_surface_y(x, z)
			if math.abs(x) <= 8 and math.abs(z) <= 8 then
				surface_y = 6
			end
			heights[x][z] = surface_y

			for y = minp.y, maxp.y do
				local index = area:index(x, y, z)
				if y < surface_y - 3 then
					-- Menas distribuidas en profundidad con una semilla determinista por bloque.
					local ore_seed = (x * 73856093 + y * 19349663 + z * 83492791 + 17 * 1442695041) % 2147483647
					ore_seed = (ore_seed * 48271) % 2147483647
					local ore_roll = ore_seed % 10000
					if ore_roll < 22 then
						data[index] = ore_ids.coal
					elseif ore_roll < 40 then
						data[index] = ore_ids.copper
					elseif ore_roll < 44 then
						data[index] = ore_ids.lapis
					elseif ore_roll < 47 then
						data[index] = ore_ids.diamond
					elseif ore_roll < 48 then
						data[index] = ore_ids.emerald
					else
						data[index] = c_stone
					end
				elseif y < surface_y then
					data[index] = c_dirt
				elseif y == surface_y then
					data[index] = c_grass
				else
					data[index] = c_air
				end
			end
		end
	end

	local function set_voxel(x, y, z, content_id, only_air)
		if x < emin.x or x > emax.x or y < emin.y or y > emax.y
			or z < emin.z or z > emax.z then
			return
		end
		local index = area:index(x, y, z)
		if not only_air or data[index] == c_air then
			data[index] = content_id
		end
	end

	local function build_tree(x, y, z, spec, leaf_id)
		local top = y + spec.height
		if spec.style == "dark" then
			for dy = 1, spec.height do
				for dx = 0, 1 do
					for dz = 0, 1 do
						set_voxel(x + dx, y + dy, z + dz, c_wood, false)
					end
				end
			end
		else
			for dy = 1, spec.height do
				set_voxel(x, y + dy, z, c_wood, false)
			end
		end

		local function leaf(dx, dy, dz)
			set_voxel(x + dx, top + dy, z + dz, leaf_id, true)
		end

		if spec.style == "pine" then
			for layer = 1, 6 do
				local radius = math.min(3, math.max(1, math.floor((7 - layer) / 1.5)))
				for dx = -radius, radius do
					for dz = -radius, radius do
						if math.abs(dx) + math.abs(dz) <= radius + 1 then
							leaf(dx, layer - 2, dz)
						end
					end
				end
			end
		elseif spec.style == "flat" then
			for dy = -1, 1 do
				for dx = -3, 3 do
					for dz = -2, 2 do
						if math.abs(dx) + math.abs(dz) <= 5 then
							leaf(dx, dy, dz)
						end
					end
				end
			end
		else
			local radius = spec.style == "mangrove" and 2 or 3
			for dy = -1, 2 do
				for dx = -radius, radius do
					for dz = -radius, radius do
						if dx * dx + dz * dz + (dy * 0.8)^2 <= radius * radius + 1 then
							leaf(dx, dy, dz)
						end
					end
				end
			end
		end
	end

	for x = minp.x + 3, maxp.x - 3 do
		for z = minp.z + 3, maxp.z - 3 do
			local surface_y = heights[x][z]
			local outside_spawn_clear = math.abs(x) > 8 or math.abs(z) > 8
			if outside_spawn_clear and surface_y >= minp.y and surface_y <= maxp.y then
				local roll = coordinate_roll(x, z, 19)
				if roll < 5 then
					local index = (coordinate_roll(x, z, 47) % #tree_types) + 1
					build_tree(x, surface_y, z, tree_types[index], tree_ids[index])
				elseif roll < 30 then
					set_voxel(x, surface_y + 1, z, c_bush, true)
				elseif roll < 100 then
					local index = (coordinate_roll(x, z, 61) % #flower_ids) + 1
					set_voxel(x, surface_y + 1, z, flower_ids[index], true)
				elseif roll < 115 then
					local index = (coordinate_roll(x, z, 73) % #mushroom_ids) + 1
					set_voxel(x, surface_y + 1, z, mushroom_ids[index], true)
				elseif roll == 115 then
					set_voxel(x, surface_y + 1, z, c_cactus, true)
				elseif roll == 116 then
					set_voxel(x, surface_y + 1, z, c_bamboo, true)
				elseif roll == 117 then
					set_voxel(x, surface_y + 1, z, c_sugar_cane, true)
				end
			end
		end
	end

	vm:set_data(data)
	vm:calc_lighting()
	vm:write_to_map()
end)

minetest.log("action", "[NEXORA] Generador: arboles, arbustos, flores, hongos, cactus y cultivos por zona.")
