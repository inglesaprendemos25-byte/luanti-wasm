-- NEXORA CORE: respaldo seguro del modelo del jugador.
-- El B3D anterior causa Illegal frame number / Illegal vertex index en Irrlicht.
-- El GLB comprimido no pasa la comprobación gzip; por eso no se sobreescribe
-- visual/mesh hasta disponer de un modelo importable y verificado.

local NEXORA_CUSTOM_CHARACTER_AVAILABLE = false

_G.nexora_character = _G.nexora_character or {}
_G.nexora_character.available = NEXORA_CUSTOM_CHARACTER_AVAILABLE
_G.nexora_character.animations = {}
_G.nexora_character.set_animation = function()
	return false
end

minetest.log("action",
	"[NEXORA] Malla personalizada desactivada temporalmente; se conserva el modelo estándar del motor.")
