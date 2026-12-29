-- NEXORA CORE: inventario inicial vacio, salud y aparicion segura.
-- La posicion de un jugador Luanti corresponde a sus pies, no al centro del cuerpo.

local modname = minetest.get_current_modname() or "nexora_core"

-- El inicio de NEXORA queda en la playa, junto al océano al este.
-- La Capital continúa en el centro; el muelle conecta la playa con el mar.
local SPAWN_SURFACE_Y = 15
local SPAWN_POS = {x = 64, y = SPAWN_SURFACE_Y + 0.5, z = 0}
local EMPTY_START_VERSION = 4
local SAFE_SPAWN_VERSION = 11
local spawn_requests = {}
local spawn_well_pending = {}
local spawn_request_serial = 0
local SPAWN_MIN = {x = 16, y = 0, z = -48}
local SPAWN_MAX = {x = 112, y = 40, z = 48}
local world_storage = minetest.get_mod_storage()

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
	-- Solo se prepara una vez por mundo. La bahía permite ver el mar incluso
	-- si el jugador ya tenía guardado un terreno generado antes del bioma marino.
	if world_storage:get_int("nexora_coastal_spawn_v1") == 1 then
		return
	end

	local water_source = modname .. ":water_source"
	local wet_sand = modname .. ":mar_sand_wet"
	local coral_red = modname .. ":mar_coral_red"
	local coral_blue = modname .. ":mar_coral_blue"
	local seagrass = modname .. ":mar_seagrass"
	local kelp = modname .. ":mar_kelp"

	-- Bahía irregular al este de la playa. Se genera en la franja exterior
	-- de la Capital para no modificar la plaza central ni el terreno de inicio.
	for z = -18, 18 do
		local water_start = 78 + math.floor(math.sin(z * 0.17) * 2
			+ math.sin(z * 0.41))
		for x = water_start, 104 do
			local depth = x - water_start
			local seabed_y = math.max(5, 10 - math.floor(depth * 0.13)
				+ math.floor(math.sin(x * 0.23 + z * 0.31) * 1.2))

			minetest.set_node({x = x, y = seabed_y, z = z}, {name = wet_sand})
			for y = seabed_y + 1, 12 do
				minetest.set_node({x = x, y = y, z = z}, {name = water_source})
			end
			for y = 13, 22 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end

			-- Vegetación y coral dispersos para que la bahía no se vea vacía.
			local reef_roll = (x * 73 + z * 151 + 9001) % 100
			if reef_roll < 5 then
				minetest.set_node({x = x, y = seabed_y + 1, z = z}, {name = coral_red})
			elseif reef_roll < 9 then
				minetest.set_node({x = x, y = seabed_y + 1, z = z}, {name = coral_blue})
			elseif reef_roll < 29 then
				minetest.set_node({x = x, y = seabed_y + 1, z = z}, {name = seagrass})
			elseif reef_roll < 34 and seabed_y + 2 <= 12 then
				minetest.set_node({x = x, y = seabed_y + 1, z = z}, {name = kelp})
				minetest.set_node({x = x, y = seabed_y + 2, z = z}, {name = kelp})
			end
		end
	end

	-- Muelle de roble desde la playa hasta el agua, con plataforma terminal.
	for x = 64, 90 do
		for z = -1, 1 do
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y, z = z},
				{name = modname .. ":plank_oak"})
		end
	end
	for x = 90, 94 do
		for z = -2, 2 do
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y, z = z},
				{name = modname .. ":plank_oak"})
		end
	end

	-- Pilares laterales visibles debajo del muelle y postes de baranda.
	for x = 70, 88, 6 do
		for _, z in ipairs({-1, 1}) do
			for y = 8, SPAWN_SURFACE_Y - 1 do
				minetest.set_node({x = x, y = y, z = z},
					{name = modname .. ":log_oak"})
			end
		end
	end
	for x = 68, 88, 4 do
		for _, z in ipairs({-2, 2}) do
			minetest.set_node({x = x, y = SPAWN_SURFACE_Y + 1, z = z},
				{name = modname .. ":log_oak"})
		end
	end

	-- Despeja solo el pequeño espacio donde aparece el jugador.
	for x = SPAWN_POS.x - 2, SPAWN_POS.x + 2 do
		for z = SPAWN_POS.z - 2, SPAWN_POS.z + 2 do
			for y = SPAWN_SURFACE_Y + 1, SPAWN_SURFACE_Y + 7 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end

	world_storage:set_int("nexora_coastal_spawn_v1", 1)
	if minetest.fix_light then
		minetest.fix_light(
			{x = 60, y = 5, z = -20},
			{x = 106, y = 23, z = 20}
		)
	end
	minetest.log("action", "[NEXORA] Bahia costera y muelle de inicio preparados junto al mar.")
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
	if player:get_meta():get_int("nexora_spawn_well_v3") == 1 then return end
	-- Fuente de agua dulce en la parte interior de la playa, junto al muelle.
	for x = 55, 57 do
		for z = -1, 1 do
			minetest.set_node({x = x, y = 16, z = z}, {name = modname .. ":stone"})
			if x == 56 and z == 0 then
				minetest.set_node({x = x, y = 17, z = z}, {name = modname .. ":water_source"})
			else
				minetest.set_node({x = x, y = 17, z = z}, {name = modname .. ":stone"})
			end
		end
	end
	player:get_meta():set_int("nexora_spawn_well_v3", 1)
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
			minetest.log("warning", "[NEXORA] No se encontro suelo seguro en la costa; se reconstruira el muelle.")
			prepare_spawn_platform()
			safe_pos = find_safe_surface_spawn(SPAWN_POS) or SPAWN_POS
		end

		current:set_pos(safe_pos)
		if current.set_look_horizontal then
			current:set_look_horizontal(-math.pi / 2)
		end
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

		current:get_meta():set_int("nexora_safe_spawn_v" .. SAFE_SPAWN_VERSION, 1)
		spawn_requests[player_name] = nil
		minetest.log("action", "[NEXORA] Aparicion segura costera v11 completada para " .. player_name)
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

	-- v11 traslada a los jugadores existentes desde la Capital hasta la costa.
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
