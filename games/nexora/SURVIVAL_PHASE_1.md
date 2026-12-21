# NEXORA SURVIVAL — Fase 1

## Correcciones
- Usa disable_settings en game.conf para ocultar las casillas de daño y modo creativo, y disabled_settings = !enable_damage,creative_mode para iniciar con daño activo y modo creativo desactivado. minetest.conf y el mod refuerzan estos valores.
- Reemplaza el texto de hambre por una barra statbar de 10 iconos completos: el HUD usa 20 medias texturas para representar 20 puntos de hambre.
- Mantiene el hambre en PlayerMetaData y conserva el tiempo parcial entre desconexiones.
- Reduce el hambre en 1 punto cada 60 segundos.
- Aplica 1 HP de dano por hambre cada 8 segundos cuando el hambre llega a cero.
- Regenera 1 HP cada 10 segundos si hambre >=18, despues de 10 segundos sin recibir dano.
- Incluye /nexora_survival para diagnosticar dano, inmortalidad, salud, hambre y coordenada Y.
- Corrige la aparicion a Y=6.5, donde los pies del jugador coinciden con la superficie del suelo.
- Migra jugadores ya existentes con la marca nexora_safe_spawn_v6.
- Ajusta el inventario principal a 36 espacios sin vaciar inventarios ya existentes.

## Prueba dentro del juego
1. Crear o abrir un mundo NEXORA.
2. Ejecutar /nexora_survival. Debe mostrar dano=ACTIVO e inmortal=NO.
3. La salud nativa debe mostrar 10 corazones (20 HP); el hambre debe mostrar 10 iconos.
4. Ejecutar /nexora_survival al entrar para comprobar la posicion Y=6.50 en el centro de inicio.
5. Esperar la primera reduccion de hambre (60 s) o consumir bayas para comprobar la restauracion.
6. Probar una caida normal y comprobar que la aparicion inicial ya no empieza 1.5 nodos por encima de la plataforma.
7. Morir y reaparecer para comprobar la recuperacion de 20 HP y 20 hambre.

La compilacion correcta no sustituye las pruebas jugables indicadas arriba.
