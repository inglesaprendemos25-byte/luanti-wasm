# NEXORA — Estado real del proyecto

## Visión del juego

NEXORA es un juego voxel de exploración, supervivencia y retos cooperativos. El ciclo de diseño es: prepararse en la Capital segura, explorar reinos temáticos, recolectar recursos, superar cinco pruebas del templo, enfrentarse al guardián, conseguir el plano del arma legendaria y regresar a la Capital. La Convergencia Total es el evento competitivo que cierra los portales, hace avanzar continuamente un domo durante 20 minutos y concentra el combate final en la Capital, con el castillo como último punto.

## Base técnica elegida

- Motor: Luanti mediante el fork Luanti-WASM.
- Repositorio: `inglesaprendemos25-byte/luanti-wasm`.
- Juego: `games/nexora/`.
- Mod principal: `games/nexora/mods/nexora_core/`.
- El proyecto web es un prototipo; no es una arquitectura multijugador autoritativa ni un MMO desplegado.

## Qué contiene el prototipo de código

- Un mundo base procedural construido por el mod sobre `singlenode`.
- Suelo inicial, superficie de césped, piedra y árboles/vegetación seleccionados.
- Aparición inicial con inventario vacío y una plataforma segura.
- Sistema básico de vida y hambre con HUD.
- Algunas herramientas y recetas de fabricación inicial.
- Catálogo maestro de 143 texturas 16×16, con registros de nodos y objetos en el mod.
- Menas comunes (carbón, cobre, lapislázuli, diamante y esmeralda) distribuidas en el subsuelo.
- Plantones de árboles con crecimiento básico.
- Comando de prueba `/nexora_catalog` para revisar todas las entradas sin llenar la barra inicial al aparecer.

**Importante:** las modificaciones se deben compilar y probar en el navegador antes de considerarlas verificadas en partida. Un commit guardado o una compilación satisfactoria no demuestran por sí solos que la jugabilidad esté funcionando correctamente.

## Sistemas diseñados, todavía pendientes

| Sistema del documento maestro | Estado |
|---|---|
| Capital segura independiente, plaza, fuente, castillo y distritos | Diseño; construcción pendiente |
| Portales y cuatro mapas/reinos independientes | Diseño; implementación pendiente |
| Dominio del Hielo y guardián Varkun | Diseño; implementación pendiente |
| Bosque Ancestral y guardián Tharion | Diseño; implementación pendiente |
| Desierto Dorado y guardián Azharek | Diseño; implementación pendiente |
| Tierras de las Cenizas y guardián Ignar | Diseño; implementación pendiente |
| Cinco misiones de templo por reino y planos de armas legendarias | Diseño; sistema de misiones pendiente |
| Economía, monedas, trueque seguro y casa de subastas | Diseño; implementación pendiente |
| Profesiones de herrero, alquimista, agricultor y minero | Diseño; implementación pendiente |
| Rangos del gremio, reputación, perfiles y logros | Diseño; implementación pendiente |
| Multijugador real, servidor autoritativo, sincronización y persistencia | Arquitectura propuesta; servidor pendiente |
| Convergencia Total sincronizada para todos los jugadores | Diseño acordado; implementación pendiente |
| Chat seguro, reportes y moderación | Diseño; implementación pendiente |

## Trabajo pendiente del catálogo y mundo natural

- Agricultura completa: semillas, parcelas, etapas de crecimiento, cosecha y replantado.
- Agua, océanos, ríos, arrecifes y reglas de coral/vegetación acuática.
- Física del balancín y trepar enredaderas.
- Comportamiento de caída/regeneración de hojas y árboles gigantes de hongos.
- Más biomas y generación específica de Nether/End.
- Recetas completas para los bloques procesados y cadenas de fundición para minerales.

## Criterio para seguir desarrollando

Primero se debe mantener el motor Luanti-WASM, validar la carga del juego y el mundo base; después completar la generación de terreno y recursos naturales; y solo entonces ampliar Capital, reinos y misiones. Las funciones del documento maestro se conservarán como objetivos, pero no se marcarán como terminadas hasta que estén programadas y comprobadas.
