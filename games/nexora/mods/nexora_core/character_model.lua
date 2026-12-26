-- NEXORA CORE: personaje GLB con animaciones nombradas.
-- El GLB se valida y copia a models/ durante wasmgame/build.sh.

local MODEL = "nexora_core_classic_v2.glb"
local TEXTURE = "nexora_char.png"
local ANIMATION_SPEED = 1.0
local ANIMATION_BLEND = 0.12
local UPDATE_INTERVAL = 0.12

local ANIMATIONS = {
	stand = "Idle",
	walk = "Walk",
	run = "Run",
	dig = "Use_Item",
	sit = "Idle",
	lay = "Idle",
	jump = "Jump",
	swim = "Swim",
}

local animation_state = {}
local warned_animation_error = {}
local accumulator = 0

local function get_horizontal_speed(player)
	local velocity = player:get_velocity()
	if not velocity then return 0 end
	return math.sqrt((velocity.x or 0) ^ 2 + (velocity.z or 0) ^ 2)
end

local function player_is_in_water(player)
	local pos = player:get_pos()
	if not pos then return false end
	local node = minetest.get_node_or_nil({
		x = math.floor(pos.x),
		y = math.floor(pos.y),
		z = math.floor(pos.z),
	})
	return node and minetest.get_item_group(node.name, "water") > 0 or false
end

local function set_character_animation(player, animation_name, speed)
	if not player or not player:is_player() then return false end
	local track = ANIMATIONS[animation_name] or ANIMATIONS.stand
	animation_name = ANIMATIONS[animation_name] and animation_name or "stand"
	local name = player:get_player_name()
	if animation_state[name] == animation_name then return true end

	local ok, err = pcall(function()
		player:play_animation(track, {
			speed = speed or ANIMATION_SPEED,
			blend = ANIMATION_BLEND,
			loop = true,
		})
	end)
	if not ok then
		if not warned_animation_error[name] then
			minetest.log("warning", "[NEXORA] No se pudo iniciar la animacion '" ..
				tostring(track) .. "' para " .. name .. ": " .. tostring(err))
			warned_animation_error[name] = true
		end
		animation_state[name] = nil
		return false
	end

	animation_state[name] = animation_name
	return true
end

_G.nexora_character = _G.nexora_character or {}
_G.nexora_character.animations = ANIMATIONS
_G.nexora_character.set_animation = set_character_animation

local function apply_character_model(player)
	if not player or not player:is_player() then return end
	local name = player:get_player_name()
	player:set_properties({
		visual = "mesh",
		mesh = MODEL,
		textures = {TEXTURE},
		visual_size = {x = 1, y = 1, z = 1},
	})
	animation_state[name] = nil
	set_character_animation(player, "stand")
	player:get_meta():set_string("nexora_character_model", "nexora_core_classic_v2_glb")
end

local function schedule_character_model(player)
	local name = player:get_player_name()
	minetest.after(0.2, function()
		local current = minetest.get_player_by_name(name)
		if current then apply_character_model(current) end
	end)
end

minetest.register_on_joinplayer(schedule_character_model)
minetest.register_on_respawnplayer(schedule_character_model)
minetest.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	animation_state[name] = nil
	warned_animation_error[name] = nil
end)

minetest.register_globalstep(function(dtime)
	accumulator = accumulator + dtime
	if accumulator < UPDATE_INTERVAL then return end
	accumulator = accumulator - UPDATE_INTERVAL
	for _, player in ipairs(minetest.get_connected_players()) do
		local speed = get_horizontal_speed(player)
		local control = player:get_player_control()
		local animation_name
		if control.jump then
			animation_name = "jump"
		elseif player_is_in_water(player) then
			animation_name = "swim"
		elseif control.dig then
			animation_name = "dig"
		elseif control.sneak and speed < 0.1 then
			animation_name = "sit"
		elseif speed > 0.18 then
			animation_name = control.aux1 and "run" or "walk"
		else
			animation_name = "stand"
		end
		set_character_animation(player, animation_name)
	end
end)

minetest.log("action", "[NEXORA] Personaje GLB activo: Idle, Walk, Run, Jump, Swim y Use_Item.")
