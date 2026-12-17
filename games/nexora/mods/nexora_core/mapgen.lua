-- NEXORA CORE: generacion inicial de terreno y bosque
local modname = minetest.get_current_modname() or "nexora_core"

-- Altura suave y reproducible para cada columna.
local function get_surface_y(x, z)
    return math.floor(4
        + 2 * math.sin(x * 0.05)
        + 2 * math.cos(z * 0.05))
end

-- Hash determinista: el mismo lugar siempre obtiene el mismo resultado.
local function coordinate_roll(x, z, salt)
    local n = (x * 374761393 + z * 668265263 + salt * 1442695041) % 2147483647
    n = (n * 48271) % 2147483647
    return n % 100
end

local function place_tree(x, ground_y, z)
    local trunk_height = 4 + (coordinate_roll(x, z, 7) % 2)

    -- Tronco
    for dy = 1, trunk_height do
        minetest.set_node(
            {x = x, y = ground_y + dy, z = z},
            {name = modname .. ":wood"}
        )
    end

    -- Copa redondeada de hojas
    for dx = -2, 2 do
        for dz = -2, 2 do
            for dy = trunk_height - 2, trunk_height + 2 do
                local vertical = math.abs(dy - (trunk_height - 1))
                local distance = math.abs(dx) + math.abs(dz) + vertical

                if distance <= 4 and not (dx == 0 and dz == 0 and dy <= trunk_height) then
                    local pos = {
                        x = x + dx,
                        y = ground_y + dy,
                        z = z + dz
                    }
                    if minetest.get_node(pos).name == "air" then
                        minetest.set_node(pos, {name = modname .. ":leaves"})
                    end
                end
            end
        end
    end
end

minetest.register_on_generated(function(minp, maxp, blockseed)
    -- Construir suelo. La altura depende de la coordenada, por lo que
    -- los bordes de los bloques del mapa mantienen continuidad.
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
        end
    end

    -- Decoracion determinista. Dejamos margen en los bordes del sector
    -- para que la copa de un arbol no quede cortada entre sectores.
    for x = minp.x + 3, maxp.x - 3 do
        for z = minp.z + 3, maxp.z - 3 do
            local surface_y = get_surface_y(x, z)

            if surface_y >= minp.y and surface_y + 8 <= maxp.y then
                local roll = coordinate_roll(x, z, 19)

                if roll < 3 then
                    place_tree(x, surface_y, z)
                elseif roll < 15 then
                    local bush_pos = {x = x, y = surface_y + 1, z = z}
                    if minetest.get_node(bush_pos).name == "air" then
                        minetest.set_node(bush_pos, {name = modname .. ":bush"})
                    end
                end
            end
        end
    end
end)

minetest.log("action", "[NEXORA] Generador de terreno y bosque registrado")
