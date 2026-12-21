-- NEXORA CORE: inventario inicial vacio, salud y aparicion segura.
-- La posicion de un jugador Luanti corresponde a sus pies, no al centro del cuerpo.

local modname = minetest.get_current_modname() or "nexora_core"

-- El nodo de cesped esta centrado en Y=6 y su cara superior esta en Y=6.5.
-- El jugador aparece con los pies justo sobre esa cara superior.
local SPAWN_POS = {x = 0, y = 6.5, z = 0}
local EMPTY_START_VERSION = 4
local SAFE_SPAWN_VERSION = 7
local spawn_requests = {}
local spawn_well_pending = {}
local spawn_request_serial = 0
local SPAWN_MIN = {x = -8, y = 0, z = -8}
local SPAWN_MAX = {x = 8, y = 24, z = 8}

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
	for x = -6, 6 do
		for z = -6, 6 do
			minetest.set_node({x = x, y = 4, z = z}, {name = modname .. ":stone"})
			minetest.set_node({x = x, y = 5, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":grass"})

			-- Solo se despeja el area durante la migracion inicial.
			for y = 7, 20 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end

	if minetest.fix_light then
		minetest.fix_light(SPAWN_MIN, SPAWN_MAX)
	end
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
	if player:get_meta():get_int("nexora_spawn_well_v1") == 1 then return end
	for x = 4, 6 do
		for z = -1, 1 do
			minetest.set_node({x = x, y = 5, z = z}, {name = modname .. ":stone"})
			if x == 5 and z == 0 then
				minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":water_source"})
			else
				minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":stone"})
			end
		end
	end
	player:get_meta():set_int("nexora_spawn_well_v1", 1)
end

local function ensure_spawn_water_well(player)
	local name = player:get_player_name()
	if player:get_meta():get_int("nexora_spawn_well_v1") == 1 or spawn_well_pending[name] then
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
	local target_pos = custom_spawn or SPAWN_POS
	local emerge_min = {
		x = math.floor(target_pos.x) - 8,
		y = math.floor(target_pos.y) - 6,
		z = math.floor(target_pos.z) - 8,
	}
	local emerge_max = {
		x = math.floor(target_pos.x) + 8,
		y = math.floor(target_pos.y) + 18,
		z = math.floor(target_pos.z) + 8,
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

		current:set_pos(target_pos)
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

		current:get_meta():set_int("nexora_safe_spawn_v7", 1)
		spawn_requests[player_name] = nil
		minetest.log("action", "[NEXORA] Aparicion segura v7 completada para " .. player_name)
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

	-- v7 vuelve a aplicar la aparicion segura tras corregir la espera de carga.
	-- Si el jugador ya completo la migracion v6, conserva su plataforma existente
	-- para no borrar construcciones cercanas al spawn.
	if meta:get_int("nexora_safe_spawn_v" .. SAFE_SPAWN_VERSION) ~= 1 then
		local has_previous_platform = meta:get_int("nexora_safe_spawn_v6") == 1
		move_to_safe_spawn(player, true, not has_previous_platform, false)
	else
		-- Los jugadores que ya tenian el spawn v7 reciben el pozo sin moverlos.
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

minetest.log("action", "[NEXORA] Inventario vacio de 36 espacios y aparicion segura v7 cargados.")
