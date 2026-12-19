-- NEXORA CORE: apariencia clasica 3D y controlador de animaciones glTF.
-- Luanti 5.17+ para reproducir las pistas glTF nombradas.
-- No modifica salud, hambre, inventario, colision ni generacion del mundo.

local MODEL = "models/nexora_core_classic_v2.glb"
local TEXTURE = "textures/nexora_core_classic_atlas.png"
local UPDATE_INTERVAL = 0.12

local animation_state = {}
local jump_time = {}
local use_item_time = {}
local previous_place = {}
local accumulator = 0
local warned_animation_api = false

local function get_horizontal_speed(player)
	local velocity = player:get_velocity()
	if not velocity then return 0 end
	return math.sqrt((velocity.x or 0) ^ 2 + (velocity.z or 0) ^ 2)
end

local function is_in_liquid(player)
	local pos = player:get_pos()
	if not pos then return false end
	for _, height in ipairs({0.35, 0.95}) do
		local node_pos = {x = math.floor(pos.x), y = math.floor(pos.y + height), z = math.floor(pos.z)}
		local node = minetest.get_node_or_nil(node_pos)
		local def = node and minetest.registered_nodes[node.name]
		if def and ((def.liquidtype and def.liquidtype ~= "none") or minetest.get_item_group(node.name, "water") > 0) then
			return true
		end
	end
	return false
end

local function play_named_animation(player, clip, loop)
	local name = player:get_player_name()
	if animation_state[name] == clip then return end
	if type(player.play_animation) ~= "function" then
		if not warned_animation_api then
			minetest.log("warning", "[NEXORA] Las animaciones glTF nombradas necesitan un cliente Luanti 5.17 o posterior.")
			warned_animation_api = true
		end
		return
	end
	local previous = animation_state[name]
	if previous and type(player.stop_animation) == "function" then
		player:stop_animation(previous)
	end
	player:play_animation(clip, {speed = 1.0, loop = loop, blend = 0.12, priority = 0})
	animation_state[name] = clip
end

local function apply_classic_model(player)
	if not player or not player:is_player() then return end
	local name = player:get_player_name()
	player:set_properties({
		visual = "mesh",
		mesh = MODEL,
		textures = {TEXTURE},
		visual_size = {x = 1, y = 1, z = 1},
	})
	if type(player.set_local_animation) == "function" then
		local none = {x = 0, y = 0}
		player:set_local_animation(none, none, none, none, 1)
	end
	if type(player.stop_animation) == "function" then player:stop_animation() end
	animation_state[name] = nil
	jump_time[name] = 0
	use_item_time[name] = 0
	previous_place[name] = false
	play_named_animation(player, "Idle", true)
	player:get_meta():set_string("nexora_character_model", "classic_v2")
end

local function schedule_model(player)
	local name = player:get_player_name()
	minetest.after(0.2, function()
		local current = minetest.get_player_by_name(name)
		if current then apply_classic_model(current) end
	end)
end

minetest.register_on_joinplayer(schedule_model)
minetest.register_on_respawnplayer(schedule_model)
minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	animation_state[name] = nil
	jump_time[name] = nil
	use_item_time[name] = nil
	previous_place[name] = nil
end)

minetest.register_globalstep(function(dtime)
	accumulator = accumulator + dtime
	if accumulator < UPDATE_INTERVAL then return end
	accumulator = accumulator - UPDATE_INTERVAL
	for _, player in ipairs(minetest.get_connected_players()) do
		local name = player:get_player_name()
		local speed = get_horizontal_speed(player)
		local velocity = player:get_velocity() or {x = 0, y = 0, z = 0}
		local control = player:get_player_control()
		local clip, loop
		local placing = control.place == true
		if placing and not previous_place[name] then use_item_time[name] = 0.85 end
		previous_place[name] = placing
		if is_in_liquid(player) then
			clip, loop = "Swim", true
		elseif (velocity.y or 0) > 1.4 then
			jump_time[name] = 0.78
			clip, loop = "Jump", false
		elseif (jump_time[name] or 0) > 0 then
			jump_time[name] = math.max(0, jump_time[name] - UPDATE_INTERVAL)
			clip, loop = "Jump", false
		elseif (use_item_time[name] or 0) > 0 then
			use_item_time[name] = math.max(0, use_item_time[name] - UPDATE_INTERVAL)
			clip, loop = "Use_Item", false
		elseif speed > 4.5 or (control.aux1 and speed > 1.5) then
			clip, loop = "Run", true
		elseif speed > 0.18 then
			clip, loop = "Walk", true
		else
			clip, loop = "Idle", true
		end
		play_named_animation(player, clip, loop)
	end
end)

minetest.log("action", "[NEXORA] Personaje clasico v2 y seis pistas de animacion cargados.")
