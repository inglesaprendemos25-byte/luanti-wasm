# NEXORA — reglas de mundo, interfaz y fabricación

## Separación de sistemas

### Interfaz (no es un objeto del mundo ni una receta)
- Inventario abierto con E/I/P.
- Cuatro ranuras de armadura y ranura de mano secundaria.
- Vista previa del personaje.
- Cuadrícula 2x2 del inventario y cuadrícula 3x3 de la mesa.
- Inventario principal 3x9, hotbar 9 y casilla de resultado.
- Flecha, consumo de ingredientes y libro de recetas (búsqueda, filtros, categorías e información).

Estos elementos son formularios y listas internas de inventario de Luanti. No se registran como nodos, objetos fabricables ni bloques de generación natural.

### Mundo / generación natural actual
Los nodos que el código de generación utiliza como terreno y vegetación incluyen tronco `nexora_core:wood`, piedra `nexora_core:stone`, tierra, césped, hojas, arbustos y recursos de flora registrados por `flora.lua`. El agua del pozo de aparición es generada por el sistema de aparición, no por una receta.

### Resultados fabricables y materiales obtenidos
- `nexora_core:planks`: tablones fabricados con tronco.
- `nexora_core:stick`: palos fabricados con tablones.
- `nexora_core:crafting_table`: bloque de mesa fabricado con tablones.
- `nexora_core:pick_wood`: pico de madera.
- `nexora_core:cobblestone`: adoquín que se obtiene al minar piedra con un pico.
- `nexora_core:pick_stone`, `axe_stone`, `shovel_stone`, `sword_stone`: herramientas/arma de piedra fabricadas con adoquín y palos.

## Recetas autorizadas en esta versión

| Ingredientes | Cuadrícula / estación | Resultado | Cantidad |
|---|---|---|---:|
| 1 tronco | Inventario 2x2 | 4 tablones | 4 |
| 2 tablones en vertical | Inventario 2x2 | 4 palos | 4 |
| 4 tablones en cuadrado | Inventario 2x2 | Mesa de trabajo | 1 |
| 3 tablones arriba + 2 palos debajo del centro | Mesa 3x3 | Pico de madera | 1 |
| 3 adoquines arriba + 2 palos debajo del centro | Mesa 3x3 | Pico de piedra | 1 |
| Patrón clásico de hacha: 3 adoquines + 2 palos | Mesa 3x3 | Hacha de piedra | 1 |
| 1 adoquín arriba + 2 palos debajo | Mesa 3x3 | Pala de piedra | 1 |
| 2 adoquines en columna + 1 palo debajo | Mesa 3x3 | Espada de piedra | 1 |

Las recetas son con forma: las posiciones relativas importan. No existe receta de madera + piedra que produzca una herramienta. Las herramientas requieren su material de cabeza y los palos de mango.

## Elementos todavía no disponibles como nodos/recetas

En los archivos cargados actualmente no hay registros funcionales para mena de hierro, lingote de hierro, carbón como objeto, antorcha ni horno/fundición. El generador tiene referencias opcionales a algunas menas, pero usa piedra de sustitución cuando esos nodos no están registrados. Por eso esos nombres no se muestran en el libro ni se pueden usar como ingredientes. No se inventa una receta de mena + carbón: el carbón, cuando se incorpore un horno, será combustible de fundición y no ingrediente de cuadrícula.

## Regla del libro de recetas

El libro usa una lista blanca explícita en `crafting.lua`. Solo muestra recetas incluidas allí y efectivamente registradas por Luanti. La UI no recorre indiscriminadamente todos los objetos del mod, evitando que ranuras, sistemas, objetos sin receta o contenido no aprobado aparezcan como recetas.

## Fuente de verdad del proyecto

- Nodos y spawn: `nodes.lua`, `flora.lua`, `mapgen.lua`, `inventory.lua`.
- Recetas y lista blanca: `crafting.lua`.
- Capacidades de herramientas: `tools.lua`.
- UI/libro de recetas: `inventory_ui.lua`.
- Mesa 3x3, resultado y consumo: `crafting_station.lua`.

Esta lista describe el estado implementado en NEXORA, no todas las recetas existentes en Minecraft.
