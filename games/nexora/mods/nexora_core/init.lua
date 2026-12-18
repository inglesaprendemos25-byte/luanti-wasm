-- =================================
-- NEXORA CORE
-- Cargador principal de sistemas
-- =================================

local modpath = minetest.get_modpath(minetest.get_current_modname() or "nexora_core")

-- NEXORA genera el terreno sobre singlenode. El limite maximo de Luanti
-- se aplica igual en los seis sentidos; no crea un mundo infinito.
local function set_mapgen_option(name, value)
	if not minetest.set_mapgen_setting then
		minetest.log("warning", "[NEXORA] No se puede ajustar mapgen: falta set_mapgen_setting")
		return
	end

	local ok, err = pcall(minetest.set_mapgen_setting, name, value, true)
	if not ok then
		minetest.log("error", "[NEXORA] No se pudo ajustar " .. name .. ": " .. tostring(err))
	end
end

set_mapgen_option("mg_name", "singlenode")
set_mapgen_option("mapgen_limit", "31007")

dofile(modpath .. "/hunger.lua")
dofile(modpath .. "/nodes.lua")
dofile(modpath .. "/crafting.lua")
dofile(modpath .. "/tools.lua")
dofile(modpath .. "/inventory.lua")
dofile(modpath .. "/mapgen.lua")

minetest.log("action", "[NEXORA] Sistemas cargados. Generador singlenode; limite de mapa solicitado: 31007.")
