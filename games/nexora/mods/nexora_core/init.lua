-- =================================
-- NEXORA CORE
-- Cargador principal de sistemas
-- =================================

local modpath = minetest.get_modpath(minetest.get_current_modname() or "nexora_core")
local active_mapgen = minetest.get_mapgen_setting("mg_name")

if active_mapgen ~= "singlenode" then
	minetest.log("error", "[NEXORA] Este mundo fue creado con mapgen '" ..
		tostring(active_mapgen) .. "'. NEXORA necesita un mundo NUEVO con singlenode.")
end

dofile(modpath .. "/hunger.lua")
dofile(modpath .. "/nodes.lua")
dofile(modpath .. "/flora.lua")
dofile(modpath .. "/crafting.lua")
dofile(modpath .. "/tools.lua")
dofile(modpath .. "/inventory.lua")
dofile(modpath .. "/mapgen.lua")

minetest.log("action", "[NEXORA] Sistemas y catalogo de recursos cargados. Mapgen: " .. tostring(active_mapgen))
