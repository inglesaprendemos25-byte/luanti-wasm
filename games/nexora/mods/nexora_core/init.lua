-- =================================
-- NEXORA CORE
-- Cargador principal de sistemas
-- =================================

-- Forzar reglas de supervivencia NEXORA tambien como respaldo para mundos antiguos.
-- game.conf/minetest.conf establecen estos valores antes de crear mundos nuevos.
minetest.settings:set_bool("enable_damage", true)
minetest.settings:set_bool("creative_mode", false)

local modpath = minetest.get_modpath(minetest.get_current_modname() or "nexora_core")
local active_mapgen = minetest.get_mapgen_setting("mg_name")

if active_mapgen ~= "singlenode" then
	minetest.log("error", "[NEXORA] Este mundo fue creado con mapgen '" ..
		tostring(active_mapgen) .. "'. NEXORA necesita un mundo NUEVO con singlenode.")
end

dofile(modpath .. "/nodes.lua")
dofile(modpath .. "/survival.lua")
dofile(modpath .. "/flora.lua")
dofile(modpath .. "/crafting.lua")
dofile(modpath .. "/tools.lua")
dofile(modpath .. "/inventory.lua")
dofile(modpath .. "/character_model.lua")
dofile(modpath .. "/mapgen.lua")
dofile(modpath .. "/inventory_ui.lua")
dofile(modpath .. "/crafting_station.lua")

minetest.register_chatcommand("nexora_status", {
	params = "",
	description = "Muestra el estado de los sistemas NEXORA",
	privs = {},
	func = function(name)
		local player = minetest.get_player_by_name(name)
		local api = _G.nexora_core_api
		local hunger = player and api and api.get_hunger and api.get_hunger(player) or -1
		local hydration = player and api and api.get_hydration and api.get_hydration(player) or -1
		local energy = player and api and api.get_energy and api.get_energy(player) or -1
		local message = "NEXORA CORE activo | mapgen=" .. tostring(minetest.get_mapgen_setting("mg_name")) ..
			" | hambre=" .. tostring(hunger) .. "/20 | sed=" .. tostring(hydration) ..
			"/20 | energia=" .. tostring(energy) .. "/100 | modulo=" ..
			tostring(minetest.get_modpath("nexora_core") ~= nil)
		return true, message
	end
})

minetest.log("action", "[NEXORA] CORE LOADED; sistemas y catalogo de recursos cargados. Modelo de jugador estandar. Mapgen: " .. tostring(active_mapgen))
