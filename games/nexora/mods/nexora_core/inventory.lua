-- NEXORA CORE: inventario inicial vacio, salud y aparicion segura.

local modname = minetest.get_current_modname() or "nexora_core"

-- En Luanti la posicion del jugador es el centro del cuerpo.
-- Con el cesped en Y=6 (superficie superior Y=7), Y=8.5 lo deja encima.
local SPAWN_POS = {x = 0, y = 8.5, z = 0}
local SPAWN_MIN = {x = -8, y = 0, z = -8}
local SPAWN_MAX = {x = 8, y = 24, z = 8}

local function prepare_spawn_platform()
	for x = -6, 6 do
		for z = -6, 6 do
			minetest.set_node({x = x, y = 4, z = z}, {name = modname .. ":stone"})
			minetest.set_node({x = x, y = 5, z = z}, {name = modname .. ":dirt"})
			minetest.set_node({x = x, y = 6, z = z}, {name = modname .. ":grass"})

			-- Solo se despeja el area durante la primera migracion.
			-- Al reaparecer no se destruyen construcciones del jugador.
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

	inv:set_size("main", 32)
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

local function move_to_safe_spawn(player, restore_health, create_platform)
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

		if create_platform then
			prepare_spawn_platform()
		end

		current:set_pos(SPAWN_POS)
		current:set_velocity({x = 0, y = 0, z = 0})
		current:set_physics_override({gravity = 1})
		current:set_properties({hp_max = 20})

		if restore_health then
			current:set_hp(20, {type = "set_hp", from = "mod"})
			current:get_meta():set_int("nexora_hunger", 20)
			current:get_meta():set_int("nexora_hunger_initialized", 1)
		end

		-- La migracion solo se marca como hecha cuando la posicion ya se fijo.
		current:get_meta():set_int("nexora_safe_spawn_v3", 1)
		minetest.log("action", "[NEXORA] Aparicion segura completada para " .. player_name)
	end)
end

minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	player:set_properties({hp_max = 20})

	-- Limpia una sola vez los objetos que quedaron guardados de pruebas anteriores.
	if meta:get_int("nexora_empty_start_v3") ~= 1 then
		if clear_initial_inventory(player) then
			meta:set_int("nexora_empty_start_v3", 1)
		end
	end

	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(9)
	end

	-- Reintenta en la siguiente entrada si la carga anterior no termino.
	if meta:get_int("nexora_safe_spawn_v3") ~= 1 then
		move_to_safe_spawn(player, true, true)
	end
end)

minetest.register_on_respawnplayer(function(player)
	-- Reutiliza la plataforma: no borra casas ni bloques colocados por el jugador.
	move_to_safe_spawn(player, true, false)
	return true
end)

minetest.log("action", "[NEXORA] Inventario inicial y aparicion segura v3 cargados.")
