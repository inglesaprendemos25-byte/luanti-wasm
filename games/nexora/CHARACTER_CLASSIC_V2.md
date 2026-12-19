# NEXORA — Personaje clásico v2

Se incorpora el personaje clásico predeterminado al mod nexora_core.

## Recursos
- Modelo glTF binario: se conserva comprimido como `wasmgame/assets/nexora_character_classic_v2.glb.gz` para reducir el tamaño del repositorio. `wasmgame/build.sh` lo descomprime antes de empaquetar NEXORA.
- Textura externa: `games/nexora/mods/nexora_core/textures/nexora_core_classic_atlas.png`.
- Controlador: `games/nexora/mods/nexora_core/character_model.lua`.
- Se carga desde `init.lua` después de inventory.lua.

## Animaciones
Idle, Walk, Run, Jump, Swim y Use_Item. El controlador las selecciona según el movimiento y las acciones del jugador.

## Compatibilidad y límites
- GLB: clientes Luanti 5.10 o posterior.
- Pistas glTF nombradas: clientes Luanti 5.17 o posterior.
- La rama usa Luanti 5.18.0-dev según CMakeLists.txt.
- Este modelo sustituye la apariencia visual del jugador, no el inventario, la salud, el hambre, la colisión o el sistema de generación.
- La integración se empaqueta con Render desde la rama nexora-dev. Es obligatorio abrir el juego publicado y probar la carga del modelo, las texturas, la escala y los seis estados de animación. El commit por sí solo no prueba la partida.
