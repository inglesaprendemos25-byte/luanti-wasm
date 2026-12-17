-- NEXORA CORE: inventario inicial, salud y punto de aparicion seguro
local modname = minetest.get_current_modname() or "nexora_core"

-- Plataforma plana y despejada en el centro del mundo.
-- La posicion corresponde al centro del jugador, no a sus pies.
local SPAWN_POS = {x = 0, y = 7.5, z = 0}

local function prepare_spawn_platform()
	for x = -4, 4 do
		for z = -4, 4 do
			minetest.set_node({x = x, y = 3, z = z}, {name = modname .. ":stone"})
			minetest.set_node({x = x, y = 4, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = 5, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":grass"})

			-- Quitar hojas, troncos o bloques que pudieran ocupar el espacio del jugador.
			for y = 7, 12 do
				minetest.remove_node({x = x, y = y, z = z})
			end
		end
	end
end

local function place_player_at_spawn(player, restore_health)
	prepare_spawn_platform()
	player:set_pos(SPAWN_POS)
	player:set_velocity({x = 0, y = 0, z = 0})
	player:set_properties({hp_max = 20})

	if restore_health then
		player:set_hp(20, {type = "set_hp", from = "mod"})
	end
end

minetest.register_on_joinplayer(function(player)
	local inv = player:get_inventory()
	local meta = player:get_meta()

	if inv then
		inv:set_size("main", 32)

		-- Elimina el kit de herramientas que se entregaba en las primeras pruebas,
		-- solo una vez. Las cosas que el jugador consiga despues se conservan.
		if meta:get_int("nexora_empty_start_v1") ~= 1 then
			inv:set_list("main", {})
			meta:set_int("nexora_empty_start_v1", 1)
		end
	end

	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(9)
	end

	player:set_properties({hp_max = 20})

	-- Solo el primer ingreso se lleva al punto inicial. Al volver a entrar,
	-- el jugador conserva su ubicacion, inventario y salud.
	if meta:get_int("nexora_safe_spawn_v1") ~= 1 then
		local player_name = player:get_player_name()

		-- Evitar que el jugador caiga mientras se prepara la zona inicial.
		player:set_physics_override({gravity = 0})
		minetest.emerge_area(
			{x = -5, y = 2, z = -5},
			{x = 5, y = 13, z = 5},
			function(_, _, calls_remaining)
				if calls_remaining ~= 0 then
					return
				end

				local current = minetest.get_player_by_name(player_name)
				if not current then
					return
				end

				place_player_at_spawn(current, true)
				current:set_physics_override({gravity = 1})
				current:get_meta():set_int("nexora_safe_spawn_v1", 1)
			end
		)
	end
end)

-- Al morir, regresar a la plataforma central con la salud restaurada por Luanti.
minetest.register_on_respawnplayer(function(player)
	place_player_at_spawn(player, false)
	return true
end)

minetest.log("action", "[NEXORA] Inventario vacio, nueve espacios y aparicion segura configurados")
