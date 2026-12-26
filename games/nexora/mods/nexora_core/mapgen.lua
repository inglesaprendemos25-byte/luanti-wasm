-- NEXORA CORE: generacion procedural optimizada para cada zona.
-- El juego selecciona singlenode; NEXORA construye terreno, arboles y vegetacion.

local function coordinate_roll(x, z, salt)
	local n = (x * 374761393 + z * 668265263 + salt * 1442695041) % 2147483647
	n = (n * 48271) % 2147483647
	return n % 1000
end

-- El relieve no depende de objetos Perlin externos al callback.
-- Usamos ruido de valor determinista: las mismas coordenadas siempre generan
-- la misma altura, incluso cuando Luanti crea fragmentos en hilos distintos.
local function smoothstep(value)
	return value * value * (3 - 2 * value)
end

local function lerp(a, b, amount)
	return a + (b - a) * amount
end

local function interpolated_noise(x, z, cell_size, salt)
	local grid_x = math.floor(x / cell_size)
	local grid_z = math.floor(z / cell_size)
	local local_x = smoothstep((x / cell_size) - grid_x)
	local local_z = smoothstep((z / cell_size) - grid_z)

	local function sample(gx, gz)
		return (coordinate_roll(gx, gz, salt) / 499.5) - 1
	end

	local north = lerp(
		sample(grid_x, grid_z),
		sample(grid_x + 1, grid_z),
		local_x
	)
	local south = lerp(
		sample(grid_x, grid_z + 1),
		sample(grid_x + 1, grid_z + 1),
		local_x
	)
	return lerp(north, south, local_z)
end

local function get_surface_y(x, z)
	local broad = interpolated_noise(x, z, 96, 31) * 3.0
	local medium = interpolated_noise(x, z, 40, 73) * 1.6
	local detail = interpolated_noise(x, z, 18, 127) * 0.6
	return math.floor(16 + broad + medium + detail)
end

-- get_content_id() lanza un error si recibe un item o un nodo inexistente.
-- El generador se protege comprobando el registro antes de pedir el ID.
-- Los nodos opcionales ausentes se sustituyen por un fallback valido y se
-- informa una sola vez en el log para que el mapa pueda seguir generandose.
local warned_missing_nodes = {}

local function safe_content_id(name, fallback)
	if minetest.registered_nodes[name] then
		return minetest.get_content_id(name)
	end

	fallback = fallback or "air"
	if not minetest.registered_nodes[fallback] then
		fallback = "air"
	end

	if not warned_missing_nodes[name] then
		minetest.log("warning", "[NEXORA] El nodo '" .. name ..
			"' no esta registrado; se usara '" .. fallback .. "' en el generador.")
		warned_missing_nodes[name] = true
	end

	return minetest.get_content_id(fallback)
end

local tree_types = {
	{trunk = "nexora_core:log_spruce", leaf = "nexora_core:leaves_spruce", style = "pine", height = 8},
	{trunk = "nexora_core:log_acacia", leaf = "nexora_core:leaves_acacia", style = "flat", height = 5},
	{trunk = "nexora_core:log_oak", leaf = "nexora_core:leaves_oak", style = "round", height = 5},
	{trunk = "nexora_core:log_birch", leaf = "nexora_core:leaves_birch", style = "round", height = 6},
	{trunk = "nexora_core:log_cherry", leaf = "nexora_core:leaves_cherry", style = "wide", height = 5},
	{trunk = "nexora_core:log_jungle", leaf = "nexora_core:leaves_jungle", style = "jungle", height = 9},
	{trunk = "nexora_core:log_dark_oak", leaf = "nexora_core:leaves_dark_oak", style = "dark", height = 6},
	{trunk = "nexora_core:log_mangrove", leaf = "nexora_core:leaves_mangrove", style = "mangrove", height = 6},
}

minetest.register_on_generated(function(minp, maxp)
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	if not vm or not emin or not emax then
		minetest.log("error", "[NEXORA] No se pudo obtener VoxelManip.")
		return
	end

	local area = VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local data = vm:get_data()
	local c_air = safe_content_id("air")
	local c_stone = safe_content_id("nexora_core:stone", "air")
	local c_dirt = safe_content_id("nexora_core:dirt", "nexora_core:stone")
	local c_grass = safe_content_id("nexora_core:grass", "nexora_core:dirt")
	-- El arbusto base se registra en nodes.lua con este nombre.
	local c_bush = safe_content_id("nexora_core:bush", "air")
	local tree_ids = {}
	for i, spec in ipairs(tree_types) do
		tree_ids[i] = {
			leaf = safe_content_id(spec.leaf, "nexora_core:leaves"),
			trunk = safe_content_id(spec.trunk, "nexora_core:wood"),
		}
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
		flower_ids[i] = safe_content_id(name)
	end
	local mushroom_ids = {
		-- El hongo marron del catalogo es un alimento (craftitem), no un nodo.
		-- Para la decoracion se usan los tres hongos que si son plantables.
		safe_content_id("nexora_core:mushrooms_crimson_mushroom", "nexora_core:bush"),
		safe_content_id("nexora_core:mushrooms_warped_mushroom", "nexora_core:bush"),
		safe_content_id("nexora_core:mushrooms_giant_mushroom", "nexora_core:bush")
	}
	-- Nombre real del cactus en el catalogo natural de NEXORA.
	local c_cactus = safe_content_id("nexora_core:natural_cactus", "air")
	local c_bamboo = safe_content_id("nexora_core:plants_bamboo")
	local c_sugar_cane = safe_content_id("nexora_core:plants_sugar_cane")
	-- Si una mena aun no esta registrada en el catalogo cargado, esa veta
	-- queda como piedra hasta que el bloque correspondiente este disponible.
	local ore_ids = {
		coal = safe_content_id("nexora_core:mineral_ores_coal_ore", "nexora_core:stone"),
		copper = safe_content_id("nexora_core:mineral_ores_copper_ore", "nexora_core:stone"),
		lapis = safe_content_id("nexora_core:mineral_ores_lapis_lazuli_ore", "nexora_core:stone"),
		diamond = safe_content_id("nexora_core:mineral_ores_diamond_ore", "nexora_core:stone"),
		emerald = safe_content_id("nexora_core:mineral_ores_emerald_ore", "nexora_core:stone"),
	}

	-- Guardar una altura por columna evita recalcular el ruido durante la decoracion.
	local heights = {}
	for x = minp.x, maxp.x do
		heights[x] = {}
		for z = minp.z, maxp.z do
			local surface_y = get_surface_y(x, z)
			-- La Capital tiene una plaza amplia y abierta, no una cubeta.
			-- El anillo exterior sube gradualmente hasta recuperar el relieve natural.
			local capital_radius = math.max(math.abs(x), math.abs(z))
			if capital_radius <= 24 then
				surface_y = 16
			elseif capital_radius <= 40 then
				local transition = smoothstep((capital_radius - 24) / 16)
				surface_y = math.floor(lerp(16, surface_y, transition) + 0.5)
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

	local function build_tree(x, y, z, spec, leaf_id, trunk_id)
		local top = y + spec.height
		if spec.style == "dark" then
			for dy = 1, spec.height do
				for dx = 0, 1 do
					for dz = 0, 1 do
						set_voxel(x + dx, y + dy, z + dz, trunk_id, false)
					end
				end
			end
		else
			for dy = 1, spec.height do
				set_voxel(x, y + dy, z, trunk_id, false)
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
					build_tree(x, surface_y, z, tree_types[index], tree_ids[index].leaf, tree_ids[index].trunk)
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
