-- games/nexora/mods/nexora_core/mapgen.lua
local modname = minetest.get_current_modname() or "nexora_core"

local function get_surface_y(x, z)
	return math.floor(4 + 2 * math.sin(x * 0.05) + 2 * math.cos(z * 0.05))
end

local function place_tree(x, ground_y, z)
	local trunk_height = 4
	for dy = 1, trunk_height do
		minetest.set_node({x = x, y = ground_y + dy, z = z}, {name = modname .. ":wood"})
	end

	-- Copa de hojas alrededor de la cima del tronco
	for dx = -2, 2 do
		for dz = -2, 2 do
			for dy = trunk_height - 1, trunk_height + 1 do
				local dist = math.abs(dx) + math.abs(dz) + math.abs(dy - trunk_height)
				if dist <= 3 and not (dx == 0 and dz == 0 and dy <= trunk_height) then
					local leaf_pos = {x = x + dx, y = ground_y + dy, z = z + dz}
					if minetest.get_node(leaf_pos).name == "air" then
						minetest.set_node(leaf_pos, {name = modname .. ":leaves"})
					end
				end
			end
		end
	end
end

minetest.register_on_generated(function(minp, maxp, blockseed)
	local prng = PcgRandom(blockseed)

	for x = minp.x, maxp.x do
		for z = minp.z, maxp.z do
			local surface_y = get_surface_y(x, z)

			for y = minp.y, maxp.y do
				local pos = {x = x, y = y, z = z}

				if y < surface_y - 3 then
					minetest.set_node(pos, {name = modname .. ":stone"})
				elseif y < surface_y then
					minetest.set_node(pos, {name = modname .. ":dirt"})
				elseif y == surface_y then
					minetest.set_node(pos, {name = modname .. ":grass"})
				end
			end

			-- Bioma de bosque: arboles espaciados y vegetacion baja
			if surface_y >= minp.y and surface_y + 5 <= maxp.y then
				local roll = prng:next(1, 100)
				if roll <= 3 and (x % 5 == 0) and (z % 5 == 0) then
					place_tree(x, surface_y, z)
				elseif roll <= 14 then
					local bush_pos = {x = x, y = surface_y + 1, z = z}
					if minetest.get_node(bush_pos).name == "air" then
						minetest.set_node(bush_pos, {name = modname .. ":bush"})
					end
				end
			end
		end
	end
end)

minetest.log("action", "[NEXORA] Generador de terreno y bioma de bosque registrados")
