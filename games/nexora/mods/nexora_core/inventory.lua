-- NEXORA CORE: inventario inicial vacio, salud y aparicion segura.
-- La posicion de un jugador Luanti corresponde a sus pies, no al centro del cuerpo.

local modname = minetest.get_current_modname() or "nexora_core"

-- La Capital usa la misma altura base del relieve: superficie en Y=16.
-- El jugador aparece con los pies justo sobre la cara superior del cesped.
local SPAWN_SURFACE_Y = 16
local SPAWN_POS = {x = 0, y = SPAWN_SURFACE_Y + 0.5, z = 0}
local EMPTY_START_VERSION = 4
local SAFE_SPAWN_VERSION = 10
local spawn_requests = {}
local spawn_well_pending = {}
local spawn_request_serial = 0
local SPAWN_MIN = {x = -32, y = 0, z = -32}
local SPAWN_MAX = {x = 32, y = 40, z = 32}

local function stop_player_motion(player)
	-- ObjectRef:set_velocity es solo para Lua entities; en jugadores no funciona.
	-- add_velocity si admite jugadores, por eso compensamos la velocidad actual.
	local velocity = player:get_velocity() or {x = 0, y = 0, z = 0}
	player:add_velocity({
		x = -(velocity.x or 0),
		y = -(velocity.y or 0),
		z = -(velocity.z or 0),
	})
end

local function prepare_spawn_platform()
	-- Plaza segura amplia: 49 x 49 bloques al nivel de la superficie.
	-- Asi el terreno natural no deja paredes altas alrededor del punto inicial.
	for x = -24, 24 do
		for z = -24, 24 do
			for y = 7, SPAWN_SURFACE_Y - 2 do
				minetest.set_node({x = x, y = y, z = z}, {name = modname .. ":stone"})
			end
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y - 1, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y, z = z}, {name = modname .. ":grass"})

			-- Se despeja el volumen vertical completo de la plaza.
			for y = SPAWN_SURFACE_Y + 1, SPAWN_SURFACE_Y + 20 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end

	if minetest.fix_light then
		minetest.fix_light(SPAWN_MIN, SPAWN_MAX)
	end
end

local function is_safe_spawn_floor(pos)
	local node = minetest.get_node_or_nil(pos)
	if not node or node.name == "ignore" then return false end
	local def = minetest.registered_nodes[node.name]
	if not def or not def.walkable then return false end
	if (def.liquidtype and def.liquidtype ~= "none")
		or minetest.get_item_group(node.name, "water") > 0
		or minetest.get_item_group(node.name, "leaves") > 0
		or minetest.get_item_group(node.name, "flora") > 0
		or minetest.get_item_group(node.name, "attached_node") > 0 then
		return false
	end
	return true
end

local function is_spawn_space_clear(pos)
	local node = minetest.get_node_or_nil(pos)
	if not node or node.name == "ignore" then return false end
	if node.name == "air" then return true end
	local def = minetest.registered_nodes[node.name]
	return def ~= nil and (not def.walkable or def.buildable_to == true)
end

-- Un suelo rodeado por paredes varios bloques mas altas es el fondo de un
-- hueco, no una superficie apropiada para la aparicion.
local function is_surface_not_in_depression(x, y, z)
	local samples = {
		{-3, 0}, {3, 0}, {0, -3}, {0, 3},
		{-3, -3}, {-3, 3}, {3, -3}, {3, 3},
	}
	local higher_sides = 0
	for _, sample in ipairs(samples) do
		local higher_ground = false
		for check_y = y + 3, y + 12 do
			if is_safe_spawn_floor({
				x = x + sample[1],
				y = check_y,
				z = z + sample[2],
			}) then
				higher_ground = true
				break
			end
		end
		if higher_ground then
			higher_sides = higher_sides + 1
			if higher_sides >= 4 then
				return false
			end
		end
	end
	return true
end

-- Busca el bloque transitable mas alto de la columna solicitada. Si esta
-- ocupado, prueba columnas cercanas, siempre comprobando dos bloques libres.
local function find_safe_surface_spawn(target)
	local center_x = math.floor(target.x + 0.5)
	local center_z = math.floor(target.z + 0.5)
	local offsets = {
		{0, 0},
		{1, 0}, {0, 1}, {-1, 0}, {0, -1},
		{1, 1}, {-1, 1}, {-1, -1}, {1, -1},
		{2, 0}, {0, 2}, {-2, 0}, {0, -2},
		{2, 1}, {1, 2}, {-1, 2}, {-2, 1},
		{-2, -1}, {-1, -2}, {1, -2}, {2, -1},
		{3, 0}, {0, 3}, {-3, 0}, {0, -3},
		{3, 2}, {2, 3}, {-2, 3}, {-3, 2},
		{-3, -2}, {-2, -3}, {2, -3}, {3, -2},
		{4, 0}, {0, 4}, {-4, 0}, {0, -4},
	}
	local highest_y = math.floor(target.y + 34)
	local lowest_y = math.floor(target.y - 34)

	for _, offset in ipairs(offsets) do
		local x = center_x + offset[1]
		local z = center_z + offset[2]
		for y = highest_y, lowest_y, -1 do
			local floor_pos = {x = x, y = y, z = z}
			if is_safe_spawn_floor(floor_pos)
				and is_spawn_space_clear({x = x, y = y + 1, z = z})
				and is_spawn_space_clear({x = x, y = y + 2, z = z})
				and is_surface_not_in_depression(x, y, z) then
				return {x = x, y = y + 0.5, z = z}
			end
		end
	end
	return nil
end

local function clear_initial_inventory(player)
	local inv = player:get_inventory()
	if not inv then
		return false
	end

	inv:set_size("main", 36)
	inv:set_list("main", {})

	if inv:get_size("craft") > 0 then
		inv:set_list("craft", {})
	end

	player:set_wielded_item(ItemStack(""))
	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(9)
	end

	return true
end


local function build_spawn_water_well(player)
	if player:get_meta():get_int("nexora_spawn_well_v2") == 1 then return end
	for x = 4, 6 do
		for z = -1, 1 do
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y - 1, z = z}, {name = modname .. ":stone"})
			if x == 5 and z == 0 then
				minetest.set_node({x = x, y = SPAWN_SURFACE_Y, z = z}, {name = modname .. ":water_source"})
			else
				minetest.set_node({x = x, y = SPAWN_SURFACE_Y, z = z}, {name = modname .. ":stone"})
			end
		end
	end
	player:get_meta():set_int("nexora_spawn_well_v2", 1)
end

local function ensure_spawn_water_well(player)
	local name = player:get_player_name()
	if player:get_meta():get_int("nexora_spawn_well_v2") == 1 or spawn_well_pending[name] then
		return
	end
	spawn_well_pending[name] = true
	minetest.emerge_area(SPAWN_MIN, SPAWN_MAX, function(_, _, calls_remaining)
		if calls_remaining ~= 0 then return end
		spawn_well_pending[name] = nil
		local current = minetest.get_player_by_name(name)
		if current then build_spawn_water_well(current) end
	end)
end

local function move_to_safe_spawn(player, restore_health, create_platform, clear_inventory_after)
	local player_name = player:get_player_name()
	local survival_api = _G.nexora_core_api
	local custom_spawn = survival_api and survival_api.get_respawn_point and survival_api.get_respawn_point(player)
	local target_pos = (create_platform and SPAWN_POS) or custom_spawn or SPAWN_POS
	local horizontal_radius = create_platform and 32 or 8
	local emerge_min = {
		x = math.floor(target_pos.x) - horizontal_radius,
		y = create_platform and 0 or math.floor(target_pos.y - 34),
		z = math.floor(target_pos.z) - horizontal_radius,
	}
	local emerge_max = {
		x = math.floor(target_pos.x) + horizontal_radius,
		y = create_platform and 40 or math.floor(target_pos.y + 34),
		z = math.floor(target_pos.z) + horizontal_radius,
	}
	spawn_request_serial = spawn_request_serial + 1
	local request_id = spawn_request_serial
	spawn_requests[player_name] = request_id

	stop_player_motion(player)
	if survival_api and survival_api.apply_physics then
		survival_api.apply_physics(player, {gravity = 0})
	else
		player:set_physics_override({gravity = 0})
	end

	minetest.emerge_area(emerge_min, emerge_max, function(_, _, calls_remaining)
		if calls_remaining ~= 0 or spawn_requests[player_name] ~= request_id then
			return
		end

		local current = minetest.get_player_by_name(player_name)
		if not current then
			spawn_requests[player_name] = nil
			return
		end

		if create_platform then
			prepare_spawn_platform()
		end
		build_spawn_water_well(current)

		local safe_pos = find_safe_surface_spawn(target_pos)
		if not safe_pos then
			minetest.log("warning", "[NEXORA] No se encontro suelo seguro en el punto solicitado; se usara la plataforma de la Capital.")
			prepare_spawn_platform()
			safe_pos = find_safe_surface_spawn(SPAWN_POS) or SPAWN_POS
		end

		current:set_pos(safe_pos)
		stop_player_motion(current)
		if survival_api and survival_api.apply_physics then
			survival_api.apply_physics(current, {gravity = 1})
		else
			current:set_physics_override({gravity = 1})
		end
		current:set_properties({hp_max = 20})

		if restore_health then
			current:set_hp(20, {type = "set_hp", custom_type = modname .. ":safe_spawn"})
			if survival_api and survival_api.reset_survival then
				survival_api.reset_survival(current)
			else
				minetest.log("error", "[NEXORA] No se pudo reiniciar supervivencia: API no disponible.")
			end
		end

		if clear_inventory_after then
			clear_initial_inventory(current)
		end

		current:get_meta():set_int("nexora_safe_spawn_v10", 1)
		spawn_requests[player_name] = nil
		minetest.log("action", "[NEXORA] Aparicion segura v10 sobre superficie completada para " .. player_name)
	end)

	-- Si el mapa tarda en emerger, no se restaura la gravedad antes de colocar
	-- al jugador: eso podia dejarlo caer y recibir dano. El callback pendiente
	-- completara el traslado cuando termine la carga.
	minetest.after(12, function()
		if spawn_requests[player_name] == request_id then
			minetest.log("warning", "[NEXORA] La aparicion de " .. player_name ..
				" sigue esperando la carga del area; el jugador permanece protegido.")
		end
	end)
end

minetest.register_on_leaveplayer(function(player)
	-- Invalida cualquier emerge_area pendiente de una sesion anterior.
	spawn_requests[player:get_player_name()] = nil
end)

minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	player:set_properties({hp_max = 20})

	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(9)
	end

	-- Actualiza el tamano para jugadores existentes sin borrar sus objetos.
	local inv = player:get_inventory()
	if inv then
		inv:set_size("main", 36)
	end

	-- Limpia objetos antiguos una sola vez, conservando la regla de inventario inicial vacio.
	if meta:get_int("nexora_empty_start_v" .. EMPTY_START_VERSION) ~= 1 then
		if clear_initial_inventory(player) then
			meta:set_int("nexora_empty_start_v" .. EMPTY_START_VERSION, 1)
		end
	end

	-- v9 repara la antigua depresion de la Capital y traslada al jugador
	-- a la superficie nueva, incluso si ya tenia guardada la version v8.
	if meta:get_int("nexora_safe_spawn_v" .. SAFE_SPAWN_VERSION) ~= 1 then
		move_to_safe_spawn(player, true, true, false)
	else
		-- La plataforma ya existe; solo se completa el pozo si falta.
		ensure_spawn_water_well(player)
	end
end)

minetest.register_on_respawnplayer(function(player)
	-- Reutiliza la Capital o el punto personal (cama/altar) si existe.
	-- La perdida de objetos se decide por la regla configurada en la sala.
	local survival_api = _G.nexora_core_api
	local keep_inventory = true
	if survival_api and survival_api.keep_inventory_on_death then
		keep_inventory = survival_api.keep_inventory_on_death(player)
	end
	move_to_safe_spawn(player, true, false, not keep_inventory)
	return true
end)

minetest.log("action", "[NEXORA] Inventario vacio de 36 espacios y aparicion segura v10 sobre superficie cargados.")
