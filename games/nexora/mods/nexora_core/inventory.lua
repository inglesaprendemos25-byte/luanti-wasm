-- NEXORA CORE: inicio limpio, salud y aparicion segura
local modname = minetest.get_current_modname() or "nexora_core"

local SPAWN_POS = {x = 0, y = 7.5, z = 0}
local SPAWN_MIN = {x = -8, y = 2, z = -8}
local SPAWN_MAX = {x = 8, y = 20, z = 8}

local function prepare_spawn_platform()
	-- Plataforma abierta de 13 x 13, sin paredes ni techo.
	for x = -6, 6 do
		for z = -6, 6 do
			minetest.set_node({x = x, y = 4, z = z}, {name = modname .. ":stone"})
			minetest.set_node({x = x, y = 5, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":grass"})
			for y = 7, 18 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end
end

local function move_to_safe_spawn(player, restore_health)
	local player_name = player:get_player_name()
	player:set_velocity({x = 0, y = 0, z = 0})
	player:set_physics_override({gravity = 0})

	minetest.emerge_area(SPAWN_MIN, SPAWN_MAX, function(_, _, calls_remaining)
		if calls_remaining ~= 0 then
			return
		end

		local current = minetest.get_player_by_name(player_name)
		if not current then
			return
		end

		prepare_spawn_platform()
		current:set_pos(SPAWN_POS)
		current:set_velocity({x = 0, y = 0, z = 0})
		current:set_physics_override({gravity = 1})
		current:set_properties({hp_max = 20})

		if restore_health then
			current:set_hp(20, {type = "set_hp", from = "mod"})
			current:get_meta():set_int("nexora_hunger", 20)
		end
	end)
end

minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	player:set_properties({hp_max = 20})

	-- Migracion: limpia una sola vez los objetos que quedaron guardados
	-- de las pruebas anteriores, incluso si el mundo ya existia.
	if meta:get_int("nexora_empty_start_v2") ~= 1 then
		local player_name = player:get_player_name()
		minetest.after(0.25, function()
			local current = minetest.get_player_by_name(player_name)
			if not current then
				return
			end
			local inv = current:get_inventory()
			if inv then
				inv:set_size("main", 32)
				inv:set_list("main", {})
			end
			current:set_wielded_item(ItemStack(""))
			current:set_wield_index(1)
			if current.hud_set_hotbar_itemcount then
				current:hud_set_hotbar_itemcount(9)
			end
			current:set_hp(20, {type = "set_hp", from = "mod"})
			current:get_meta():set_int("nexora_empty_start_v2", 1)
		end)
	end

	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(9)
	end

	-- Los jugadores de mundos anteriores reciben el nuevo punto seguro
	-- una sola vez. Las siguientes entradas conservan su ubicacion.
	if meta:get_int("nexora_safe_spawn_v2") ~= 1 then
		meta:set_int("nexora_safe_spawn_v2", 1)
		move_to_safe_spawn(player, true)
	end
end)

minetest.register_on_respawnplayer(function(player)
	-- Espera a que el area este cargada y vuelve a colocar al jugador
	-- sobre la plataforma; asi no reaparece dentro del terreno ni cae.
	move_to_safe_spawn(player, true)
	return true
end)

minetest.log("action", "[NEXORA] Migracion de inventario y aparicion segura v2 cargada")
