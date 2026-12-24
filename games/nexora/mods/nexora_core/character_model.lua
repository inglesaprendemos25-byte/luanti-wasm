-- NEXORA CORE: personaje B3D importado desde el paquete nexora_core.
-- El modelo contiene seis animaciones por rangos de fotogramas, a 30 FPS.
-- Este controlador solo cambia la apariencia y las animaciones del jugador.

local MODEL = "nexora_char.b3d"
-- Nombre de textura de medios Luanti (el archivo físico está en textures/).
local TEXTURE = "nexora_char.png"
local ANIMATION_SPEED = 30
local UPDATE_INTERVAL = 0.12

local ANIMATIONS = {
	stand = {x = 0, y = 79},
	walk = {x = 80, y = 99},
	run = {x = 100, y = 119},
	dig = {x = 120, y = 139},
	sit = {x = 140, y = 159},
	lay = {x = 160, y = 179},
}

local animation_state = {}
local accumulator = 0

local function get_horizontal_speed(player)
	local velocity = player:get_velocity()
	if not velocity then return 0 end
	return math.sqrt((velocity.x or 0) ^ 2 + (velocity.z or 0) ^ 2)
end

local function set_character_animation(player, animation_name, speed)
	if not player or not player:is_player() then return end
	local range = ANIMATIONS[animation_name] or ANIMATIONS.stand
	animation_name = ANIMATIONS[animation_name] and animation_name or "stand"
	local name = player:get_player_name()
	if animation_state[name] == animation_name then return end
	player:set_animation({x = range.x, y = range.y}, speed or ANIMATION_SPEED, 0.12, true)
	animation_state[name] = animation_name
end

-- API para que otros sistemas de NEXORA puedan solicitar cualquiera de las seis animaciones.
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
	player:get_meta():set_string("nexora_character_model", "nexora_char_b3d")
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
	animation_state[player:get_player_name()] = nil
end)

minetest.register_globalstep(function(dtime)
	accumulator = accumulator + dtime
	if accumulator < UPDATE_INTERVAL then return end
	accumulator = accumulator - UPDATE_INTERVAL
	for _, player in ipairs(minetest.get_connected_players()) do
		local speed = get_horizontal_speed(player)
		local control = player:get_player_control()
		local animation_name
		if control.dig then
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

minetest.log("action", "[NEXORA] Personaje B3D activo: stand, walk, run, dig, sit y lay.")
