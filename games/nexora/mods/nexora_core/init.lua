-- =================================
-- NEXORA CORE
-- Cargador principal de sistemas
-- =================================

local modpath = minetest.get_modpath(minetest.get_current_modname() or "nexora_core")

dofile(modpath .. "/hunger.lua")
dofile(modpath .. "/nodes.lua")
dofile(modpath .. "/crafting.lua")
dofile(modpath .. "/tools.lua")
dofile(modpath .. "/inventory.lua")
dofile(modpath .. "/mapgen.lua")

minetest.log("action", "[NEXORA] Todos los modulos de NEXORA CORE cargados")
