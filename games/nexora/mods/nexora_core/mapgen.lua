-- NEXORA CORE: generacion procedural completa en todas las direcciones.
-- El juego usa singlenode para evitar que queden restos del mapa base de Luanti.

local modname = minetest.get_current_modname() or "nexora_core"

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

-- Hash reproducible: no depende del orden en que se generen los bloques.
local function coordinate_roll(x, z, salt)
	local n = (x * 374761393 + z * 668265263 + salt * 1442695041) % 2147483647
	n = (n * 48271) % 2147483647
	return n % 100
end

minetest.register_on_generated(function(minp, maxp)
	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	if not vm or not emin or not emax then
		minetest.log("error", "[NEXORA] No se pudo obtener VoxelManip para generar el terreno.")
		return
	end

	local area = VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	local data = vm:get_data()

	local c_air = minetest.get_content_id("air")
	local c_stone = minetest.get_content_id(modname .. ":stone")
	local c_dirt = minetest.get_content_id(modname .. ":dirt")
	local c_grass = minetest.get_content_id(modname .. ":grass")
	local c_wood = minetest.get_content_id(modname .. ":wood")
	local c_leaves = minetest.get_content_id(modname .. ":leaves")
	local c_bush = minetest.get_content_id(modname .. ":bush")

	local function set_voxel(x, y, z, content_id, only_air)
		if x < emin.x or x > emax.x
			or y < emin.y or y > emax.y
			or z < emin.z or z > emax.z then
			return
		end

		local index = area:index(x, y, z)
		if not only_air or data[index] == c_air then
			data[index] = content_id
		end
	end

	-- Construye cada columna completa y limpia el aire por encima del suelo.
	-- Asi no quedan montanas ni bloques heredados del generador anterior.
	for z = minp.z, maxp.z do
		for x = minp.x, maxp.x do
			local surface_y = get_surface_y(x, z)

			-- Claro amplio y plano alrededor del punto inicial.
			if math.abs(x) <= 8 and math.abs(z) <= 8 then
				surface_y = 6
			end

			for y = minp.y, maxp.y do
				local index = area:index(x, y, z)

				if y < surface_y - 3 then
					data[index] = c_stone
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

	-- Vegetacion determinista. Los arboles se mantienen dentro del bloque
	-- generado para evitar troncos/hojas partidos en los bordes.
	for x = minp.x + 3, maxp.x - 3 do
		for z = minp.z + 3, maxp.z - 3 do
			local outside_spawn_clear = math.abs(x) > 8 or math.abs(z) > 8
			local surface_y = get_surface_y(x, z)

			if outside_spawn_clear
				and surface_y >= minp.y
				and surface_y + 8 <= maxp.y then

				local roll = coordinate_roll(x, z, 19)

				if roll < 3 then
					local trunk_height = 4 + (coordinate_roll(x, z, 7) % 2)

					for dy = 1, trunk_height do
						set_voxel(x, surface_y + dy, z, c_wood, false)
					end

					for dx = -2, 2 do
						for dz = -2, 2 do
							for dy = trunk_height - 2, trunk_height + 2 do
								local vertical = math.abs(dy - (trunk_height - 1))
								local distance = math.abs(dx) + math.abs(dz) + vertical

								if distance <= 4
									and not (dx == 0 and dz == 0 and dy <= trunk_height) then
									set_voxel(x + dx, surface_y + dy, z + dz, c_leaves, true)
								end
							end
						end
					end
				elseif roll < 15 then
					set_voxel(x, surface_y + 1, z, c_bush, true)
				end
			end
		end
	end

	vm:set_data(data)
	vm:calc_lighting()
	vm:write_to_map()
end)

minetest.log("action", "[NEXORA] Generador completo registrado: suelo, aire, arboles y arbustos.")
