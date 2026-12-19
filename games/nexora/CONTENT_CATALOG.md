# Catálogo maestro de recursos de NEXORA

**Fuente principal:** `Catalogo_maestro_texturas_16x16_NEXORA.pdf` (48 páginas).  
**Guía de clasificación:** `Elementos naturales en Minecraft (versión actual 1.21).pdf`.  
Todas las 143 muestras de este catálogo se conservan como texturas PNG de 16 × 16 píxeles. Las entradas se mantienen separadas por categoría, aunque un mismo tipo de recurso aparezca en más de una sección del documento (por ejemplo, caña de azúcar, bayas o lirio de agua).

## Las 13 categorías oficiales

| N.º | Categoría del catálogo | Cantidad | Cómo se usa en NEXORA |
|---:|---|---:|---|
| 1 | Minerales y menas | 12 | Nodos de mena que se pueden extraer y recursos minerales representados como objetos. |
| 2 | Recursos minerales: lingotes y gemas | 10 | Objetos de inventario para futuras recetas, mejoras y comercio. |
| 3 | Bloques naturales | 25 | Bloques de terreno, roca, hielo, nieve, telaraña y materiales del mundo. |
| 4 | Bloques de construcción / procesados | 16 | Bloques colocables para construir; varios necesitarán recetas de fabricación. |
| 5 | Arbustos y plantas pequeñas | 4 | Arbustos, musgo y plantas de plataforma. |
| 6 | Plantas y vegetación | 8 | Bambú, caña, enredaderas y flora especial del Nether. |
| 7 | Flores coloridas | 13 | Plantas ornamentales colocables. |
| 8 | Cultivos | 11 | Frutos, alimentos, semillas/recursos y plantas de cultivo. |
| 9 | Árboles | 10 | Plantones y formaciones vegetales grandes. |
| 10 | Hojas | 11 | Follaje de cada familia de árboles. |
| 11 | Hongos | 4 | Hongos ambientales y comestibles. |
| 12 | Vegetación acuática | 12 | Algas, pepinos de mar, corales, abanicos y hierba marina. |
| 13 | Otros elementos naturales | 7 | Capa/bloque de nieve, hielo, caminos, cactus, bambú y bloque de verrugas. |
|   | **Total** | **143** | **Catálogo maestro completo.** |

## Clasificación de los recursos

- **Menas:** carbón, cobre, cuarzo del Nether, diamante, esmeralda y lapislázuli aparecen como nodos extraíbles cuando el mundo genera esas vetas. Sus materiales resultantes, como mineral crudo, chatarra y polvo, se registran como objetos.
- **Lingotes y gemas:** cuarzo, diamante, esmeralda, lapislázuli, lingotes de cobre/hierro/netherita/oro, polvo de redstone y fragmento de amatista se guardan como objetos de inventario.
- **Bloques naturales:** arcilla, basaltos, roca madre, cuarzo, diorita, andesita, granito, tierra, grava, netherrack, prismarina, roca del End, glowstone, bloque de verrugas, podzol, terracota, camino, césped, nieve, telaraña, hielo, hielo compactado, piedra y pizarra profunda se registran como nodos.
- **Bloques procesados:** adoquines, tablones, ladrillos, vidrio, bloques de hierro/oro, prismarina, concreto, estantería, horno y tolva se registran como nodos colocables. Las cadenas completas de recetas de fabricación siguen pendientes.
- **Vegetación terrestre:** arbusto de bayas, balancines, musgo, bambú, caña de azúcar, enredaderas, plantas del Nether, flores, hojas y hongos se registran como nodos vegetales o bloques según su forma.
- **Árboles:** los ocho árboles terrestres principales y el grupo de árboles del Nether tienen plantones con crecimiento básico; la ficha de hongos gigantes está registrada como elemento vegetal, pero falta su crecimiento gigante completo.
- **Cultivos y alimentos:** papa, remolacha, bayas dulces y hongo marrón pueden restaurar hambre. Calabaza y melón son nodos; trigo y cacao son recursos de inventario. El ciclo de semilla, etapas, maduración y cosecha aún no está completo.
- **Vegetación acuática:** se registran las doce texturas. El mundo actual aún no cuenta con océanos, ríos ni agua funcional, así que no se generan arrecifes ni se simula que el coral se marchite fuera del agua.

## Prueba del catálogo

En un mundo de prueba con permisos de servidor, abre el chat y ejecuta:

`/nexora_catalog`

El comando añade al inventario una unidad de cada entrada para revisar sus nombres e imágenes. **No se entregan al aparecer:** el inventario inicial normal debe seguir vacío.

## Qué no se debe inventar como textura

El propio catálogo clasifica el riel de redstone como construcción/procesado, no lo duplica como elemento natural; la baliza es un bloque construido y no tiene ficha en este catálogo; y los cristales de ametrino no se generan naturalmente ni tienen textura en estas 143 muestras. Se añadirán solo cuando exista un diseño gráfico y una categoría aprobados.

## Límites actuales de implementación

El catálogo y sus nodos/objetos quedan registrados en el mod. El generador actual coloca una selección de recursos (menas comunes, arbustos, flores, árboles, hongos y cactus), pero todavía no simula todos los biomas ni todas las reglas naturales de la referencia. También quedan pendientes las fases de agricultura, la física del balancín, trepar enredaderas, caída de hojas por distancia, agua y comportamiento de corales, crafteos de los bloques procesados y generación de Nether/End.

El objetivo de este archivo es dejar clara la clasificación y el estado real; no significa que todas esas mecánicas pendientes ya estén terminadas.
