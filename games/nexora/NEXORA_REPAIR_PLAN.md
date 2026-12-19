# NEXORA — Plan maestro de corrección técnica

**Estado:** diagnóstico basado en el código de la rama `nexora-dev` y en la captura de la partida del 19-12-2026.  
**Objetivo:** no volver a declarar resuelto un problema por el mero hecho de que GitHub compile o Render publique. Cada corrección debe superar las pruebas de aceptación descritas aquí.

## 1. Diagnóstico principal: el juego NEXORA no está siendo aplicado de forma verificable

La captura muestra una partida con objetos en la barra y sin HUD de hambre. El código actual de `games/nexora/mods/nexora_core/init.lua` carga `hunger.lua`, `inventory.lua` y `mapgen.lua`, y estos módulos registran mensajes de inicio. Si el inventario sigue poblado y el HUD no aparece, la primera hipótesis que debe comprobarse es que el mundo no está ejecutando `nexora_core` como parte del juego seleccionado, o que el mod falla antes de completar su inicialización.

El archivo actual `games/nexora/game.conf` declara:

```ini
first_mod = nexora_core
default_mapgen = singlenode
allowed_mapgens = singlenode
```

La documentación oficial de Luanti indica que `allowed_mapgens` restringe los generadores disponibles para un juego y que `first_mod` determina qué mod debe cargarse primero. Por tanto, si al crear un mundo se muestran generadores como `v7`, `valleys` y `carpathian`, hay que verificar el identificador de juego que realmente recibe el menú y queda guardado en el mundo. No se debe asumir que el rótulo NEXORA de la página web demuestra que el juego NEXORA fue seleccionado.

### Correcciones requeridas

1. **Fijar la selección del juego antes de abrir el menú de mundos.**
   - Revisar el punto exacto del lanzador donde se construye el objeto de argumentos del motor.
   - Confirmar que `gameid = "nexora"` se establece antes de que Luanti inicialice el menú principal, no solamente al pulsar un botón que podría ejecutarse demasiado tarde.
   - Confirmar que el identificador de juego se transmite al motor y se conserva al crear el mundo.
   - Si el lanzador utiliza una configuración persistente, establecer también `menu_last_game = nexora` en el momento correcto.
   - No ocultar ni modificar la lista de generadores como sustituto de seleccionar el juego correcto.

2. **Añadir una comprobación visible de identidad y carga.**
   - Al iniciar el servidor, registrar el identificador del juego, el generador activo y la ruta del mod principal.
   - Mostrar en el registro una línea inequívoca: `[NEXORA] CORE LOADED`.
   - Añadir un comando de diagnóstico de solo lectura, por ejemplo `/nexora_status`, que indique juego, generador y sistemas activos.
   - Si el mod no está cargado, mostrar un mensaje de error claro y no simular que NEXORA está funcionando.

3. **Validar la estructura y el arranque del juego.**
   - Confirmar que `games/nexora/game.conf` está en la raíz exacta del paquete instalado.
   - Confirmar que `games/nexora/mods/nexora_core/mod.conf` y `init.lua` se empaquetan dentro del paquete web.
   - Comprobar que cada archivo llamado por `init.lua` existe: `hunger.lua`, `nodes.lua`, `flora.lua`, `crafting.lua`, `tools.lua`, `inventory.lua`, `mapgen.lua`.
   - Capturar y tratar errores Lua de carga; no continuar etiquetando el build como funcional si un módulo no se carga.

## 2. Inventario inicial vacío

El código actual intenta vaciar el inventario en el primer ingreso mediante el indicador persistente `nexora_empty_start_v3`. La captura muestra varios objetos en la barra, por lo que primero hay que demostrar que el callback de `nexora_core` se ejecuta en esa partida.

### Correcciones requeridas

- Mantener el inventario inicial vacío: lista principal y lista de fabricación vacías, sin herramientas ni bloques entregados automáticamente.
- No borrar inventarios existentes repetidamente ni destruir objetos de jugadores que ya progresaron.
- Aplicar la migración una sola vez por jugador y mundo, con una versión de migración explícita.
- Registrar en el log cuándo se ejecutó la limpieza y cuántos espacios quedaron ocupados.
- Comprobar también el inventario después de morir, reaparecer, salir y volver a entrar.

## 3. Hambre: HUD y persistencia

El módulo actual define 20 puntos, una barra de texto y consumo periódico. Como el HUD no aparece en la captura, no se debe empezar ajustando colores o posición hasta verificar que el módulo se carga.

### Correcciones requeridas

- Confirmar que `hunger.lua` termina de ejecutarse y que el callback `register_on_joinplayer` se registra.
- Confirmar que el identificador HUD devuelto por `hud_add` es válido y que el elemento se crea después de entrar al mundo.
- Colocar el indicador en una zona visible, sin quedar tapado por corazones, hotbar, minimapa o controles móviles.
- Mantener 20 puntos máximos, persistencia al salir y restauración definida al reaparecer.
- Probar que las bayas recuperan hambre y que el valor mostrado cambia inmediatamente.
- Evitar que la sed, temperatura o energía se agreguen antes de estabilizar este sistema.

## 4. Aparición segura y reaparición

El código actual usa una plataforma en las coordenadas cercanas al origen, solicita la carga del área y aplica temporalmente gravedad cero. Esto debe verificarse en ejecución real; la presencia del código no prueba que el callback de emergencia haya terminado correctamente.

### Correcciones requeridas

- Asegurar que el área de aparición se haya emergido antes de mover al jugador.
- Comprobar que el jugador sigue conectado cuando termina la operación asíncrona.
- Colocar una plataforma estable y despejar únicamente el volumen de aire necesario.
- Colocar al jugador con los pies sobre la superficie, no dentro ni demasiado por encima del suelo.
- Restaurar siempre la gravedad aunque la operación falle o el jugador salga.
- No recrear la plataforma en cada reaparición ni borrar construcciones cercanas.
- Probar primera entrada, muerte, reaparición y reconexión.

## 5. Generación del mundo: densidad, continuidad y expansión

El generador actual usa `singlenode` y construye el terreno desde `register_on_generated`. La documentación oficial confirma que `singlenode` genera aire por defecto y está pensado para que un mod genere el mundo desde cero. Por eso NEXORA debe producir el terreno en cada zona solicitada por el motor.

En el código actual, la vegetación se decide por columna: árboles cuando el resultado es menor que 4, arbustos hasta 12, flores hasta 19, hongos hasta 21 y otros elementos hasta 24. Esto puede llenar grandes extensiones de vegetación; además, los árboles tienen copas amplias. La captura de un bosque muy tupido coincide con la necesidad de reducir y espaciar la vegetación.

### Correcciones requeridas

1. **Densidad y distribución**
   - Sustituir la probabilidad aislada por columna por una distribución con distancia mínima entre troncos.
   - Reducir la frecuencia inicial de árboles y arbustos.
   - Separar biomas o zonas vegetales para que no todo el paisaje sea un bosque uniforme.
   - Evitar que las copas se superpongan de forma excesiva.
   - Mantener variedad de flores, hongos y plantas sin cubrir cada claro.

2. **Continuidad de chunks**
   - Escribir dentro del volumen realmente generado y respetar los límites del VoxelManip.
   - Evitar que un chunk recién generado sobrescriba árboles o decoraciones de un chunk vecino.
   - Asegurar que la selección de árboles y plantas sea determinista por coordenadas para que los bordes no cambien al volver a cargar.
   - Comprobar iluminación y actualización de nodos después de escribir los datos.

3. **Expansión en todas las direcciones**
   - No imponer límites artificiales en X o Z.
   - Usar la misma función de altura para coordenadas positivas y negativas.
   - Registrar los límites `minp` y `maxp` de cada generación para confirmar que el motor solicita zonas en las cuatro direcciones.
   - Probar desplazamientos al norte, sur, este y oeste, y diagonales; cada región debe generarse sin depender de la dirección desde la que se llegó.
   - Si el motor no solicita nuevos chunks, revisar distancia de visión, carga de mapa y parámetros del cliente; no intentar resolverlo solamente aumentando el tamaño del terreno.

4. **Rendimiento**
   - Medir tiempo de generación por chunk.
   - Evitar cálculos repetidos y búsquedas innecesarias dentro de bucles tridimensionales.
   - Mantener generación determinista y no hacer operaciones costosas por cada nodo si se pueden calcular por columna o por zona.

## 6. Pruebas obligatorias antes de publicar

La compilación y el deploy son controles de empaquetado, no pruebas de jugabilidad. La versión no se declara corregida hasta completar todos estos pasos:

| Prueba | Resultado obligatorio |
|---|---|
| Selección de juego | El mundo se crea con gameid `nexora` |
| Generadores | La lista del juego muestra solo los permitidos por NEXORA |
| Carga del mod | El log confirma `[NEXORA] CORE LOADED` |
| Inventario | Primera entrada completamente vacía |
| Hambre | HUD visible con 20/20 |
| Aparición | Jugador sobre suelo estable, sin caída inicial |
| Reaparición | Regresa a la zona segura y conserva el comportamiento previsto |
| Vegetación | Bosques menos densos y claros naturales |
| Expansión | Terreno generado en las cuatro direcciones y diagonales |
| Reconexión | Los datos del jugador persisten correctamente |

### Política de publicación

- No desplegar automáticamente una versión que solo haya pasado el chequeo de sintaxis si faltan las pruebas de carga del mod.
- Registrar el commit exacto incluido en el paquete y el commit exacto publicado por Render.
- Después del deploy, verificar que el paquete servido corresponde al commit esperado.
- No afirmar que el juego funciona hasta que las pruebas dentro del navegador se hayan realizado.

## 7. Orden de ejecución

1. Corregir y verificar la selección del juego `nexora` en el lanzador.
2. Añadir diagnóstico de carga del juego y del mod.
3. Recompilar y comprobar en un mundo nuevo que el mod realmente se ejecuta.
4. Corregir inventario, HUD de hambre y aparición segura.
5. Corregir densidad y bordes del generador.
6. Probar expansión en ocho direcciones.
7. Publicar solamente después de superar las pruebas anteriores.

## Fuentes técnicas oficiales

- Luanti API — Games y `game.conf`: https://api.luanti.org/games/
- Luanti Docs — Map generator y `singlenode`: https://docs.luanti.org/for-creators/mapgen/
- Luanti Docs — Custom Lua Mapgen: https://docs.luanti.org/for-creators/mapgen/custom-lua-mapgen/
- Luanti Docs — Mod Dependency Management: https://docs.luanti.org/for-creators/mod-dependency-management/
- Luanti API — Mods y rutas de carga: https://api.luanti.org/mods/
- Luanti Docs — Mods y verificación de mods activos: https://docs.luanti.org/for-players/mods/
