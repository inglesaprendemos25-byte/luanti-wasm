# NEXORA SURVIVAL — Diseño funcional

Estado: **diseño organizado; implementación parcial**. Este documento define el sistema objetivo y evita presentar como terminadas funciones que todavía no están programadas y probadas.

## Principios

1. Supervivencia estratégica, no una colección de barras que castigan constantemente.
2. Las necesidades bajan despacio y con avisos; nunca deben sorprender al jugador.
3. Solo salud y hambre permanecen visibles siempre. Hidratación y energía usan indicadores compactos; temperatura aparece cuando hay riesgo.
4. Cada valor se guarda por jugador y persiste al salir y volver.
5. Las reglas de muerte, reaparición y pérdida de objetos se configuran por sala.
6. Las mecánicas deben funcionar en un jugador y prepararse para sincronización multijugador futura.

## A. Necesidades y valores

| Sistema | Valor máximo / escala | Comportamiento | Interfaz |
|---|---:|---|---|
| Salud | 20 HP (10 corazones) | Daño de caídas, criaturas y entorno; curación según hambre/estado y objetos permitidos. | Siempre visible. |
| Hambre | 20 (10 iconos) | Baja gradualmente y según esfuerzo; comida con valores distintos. En cero, penalización gradual y avisada. | Siempre visible. |
| Hidratación | 20 (10 gotas) | Baja lentamente; calor y esfuerzo la aceleran. Agua segura y bebidas la restauran. | Compacta; alerta cuando baja. |
| Energía | 100 | Se consume corriendo, nadando, escalando y con esfuerzo repetido; se recupera caminando o descansando. | Barra compacta al usarla o cuando está baja. |
| Temperatura corporal | Estado frío / estable / calor | Depende del bioma, clima, agua, refugio y ropa. Afecta energía y salud solo si el jugador ignora avisos. | Indicador contextual, no barra permanente. |

## B. Salud y recuperación

- Máximo inicial: 20 HP.
- Estados orientativos: estable 16–20; reducida 11–15; crítica 6–10; peligro 1–5.
- La curación natural será gradual y dependerá de que el jugador tenga alimentación suficiente y no esté sufriendo una condición ambiental.
- Alimentos y consumibles podrán recuperar salud o aplicar efectos temporales, con límites y duración definidos por cada objeto.
- La armadura reducirá únicamente los tipos de daño que se definan para cada pieza.
- Las caídas deben calcular daño según distancia real de caída y protección; no se debe aplicar daño excesivo por un spawn mal colocado.

## C. Hambre y alimentación

- Máximo: 20 puntos.
- Familias: frutas, carnes cocinadas, pescados, verduras, panes, sopas y comidas especiales de los reinos.
- Cada alimento define restauración de hambre, posible restauración de salud, tiempo/receta y efectos opcionales.
- La comida no debe tener efectos ocultos: el jugador verá qué recupera antes de consumirla.
- El sistema actual de hambre y bayas es una base parcial; todavía no equivale al sistema completo.

## D. Hidratación

- Máximo: 20 puntos.
- El agua se obtiene de fuentes del mundo y se transporta en recipientes.
- El agua no tratada podrá tener una regla de calidad solo cuando exista una mecánica clara para tratarla; no introducir penalizaciones aleatorias.
- Bebidas de reinos y recetas podrán restaurar hidratación y dar beneficios moderados.
- El calor y el esfuerzo aceleran el consumo; el frío lo reduce.
- No empezar a drenar hidratación hasta que existan fuentes de agua accesibles y una forma sencilla de conseguir recipientes.

## E. Energía / resistencia

- Máximo: 100 puntos.
- Acciones consumidoras: correr, nadar, escalar y saltar repetidamente.
- Caminar normalmente no debe vaciar la barra.
- Recuperación: caminar, permanecer en reposo o descansar en cama/refugio.
- Al llegar a cero, se limita temporalmente el esfuerzo; no se inmoviliza al jugador ni se le causa daño directo.
- El gasto debe sentirse gradual y permitir escapar de situaciones normales.

## F. Temperatura y ambiente

- Estados: frío extremo, frío, cómodo, calor y calor extremo.
- Fuentes: bioma, clima, exposición al agua, refugio y equipo de abrigo.
- Hielo: favorece el enfriamiento; desierto: favorece el calentamiento; bosque: condiciones moderadas y variables.
- La ropa y los refugios amortiguan los cambios.
- Los efectos empiezan con avisos visuales; solo una exposición prolongada y evitable produce consecuencias.
- Requiere que el mundo tenga biomas, agua y clima funcionales. El generador actual es terreno procedural terrestre básico, no tiene todavía un sistema completo de océanos, ríos o clima.

## G. Muerte, fichas y reaparición

1. Al llegar a 0 HP, se aplica el modo de muerte configurado por la sala.
2. Si la sala permite fichas de vida y el jugador dispone de una, puede elegir regresar.
3. Si no regresa, puede pasar a espectador o salir.
4. Puntos posibles: cama válida, altar habilitado o punto de la Capital, según reglas de partida.
5. Pérdida de objetos, tiempo de espectador, reanimación y fichas son opciones configurables.
6. En multijugador, el servidor debe validar el consumo de fichas y el punto de reaparición.

## H. Interfaz recomendada

- Fija: corazones y hambre.
- Contextual: hidratación y energía, con avisos al bajar.
- Situacional: temperatura, oxígeno bajo el agua y efectos temporales.
- Efectos: icono, nombre y tiempo restante.
- Evitar duplicar barras y no tapar el centro de la pantalla.

## I. Funciones complementarias — fases posteriores

- Armadura por piezas y materiales.
- Experiencia, niveles, habilidades y desbloqueo de recetas.
- Mochila adicional (27 espacios) con tamaños y recetas equilibradas.
- Oxígeno bajo el agua, cuando el mundo acuático esté listo.
- Altares de reaparición y protección temporal en Capital.
- Efectos de alimentos y pociones.
- Clasificación automática del inventario, si la interfaz lo permite.

Estas funciones son ampliaciones posteriores; no se consideran parte del primer lanzamiento del sistema básico.

## J. Orden real de implementación

### Fase 0 — Base segura
- Revisar spawn, daño de caída, muerte y reaparición.
- Unificar el guardado de necesidades en PlayerMetaData.
- Crear una API central de supervivencia para que comida, energía e hidratación no tengan sistemas separados que se contradigan.
- Mantener el inventario inicial vacío.

### Fase 1 — Hambre y salud
- Mantener los 20 HP y 20 puntos de hambre.
- Ajustar regeneración, daño por hambre y alimentos.
- Mostrar valores claros y comprobar persistencia tras reconectar.

### Fase 2 — Energía
- Añadir resistencia y gasto en acciones detectables por el motor.
- Recuperación gradual y HUD contextual.
- Coordinar cambios de velocidad con un único controlador de física.

### Fase 3 — Hidratación
- Primero crear fuentes de agua y recipientes.
- Luego activar descenso gradual, consumo y avisos.
- Probar que no sea una penalización constante.

### Fase 4 — Biomas y temperatura
- Crear biomas diferenciados, agua y condiciones ambientales.
- Después conectar frío/calor, ropa y refugios.

### Fase 5 — Progresión y complementos
- Armadura, experiencia, mochila, efectos, oxígeno y altares.
- Balancear por modo de juego y multijugador.

## K. Estado técnico comprobado del prototipo

- Existe `hunger.lua` con 20 puntos de hambre, HUD de texto, pérdida gradual y bayas que restauran hambre.
- Existe una base de salud/respawn en `inventory.lua`; debe probarse en partida antes de considerarla validada.
- El generador `mapgen.lua` crea terreno procedural y vegetación; todavía no registra biomas acuáticos ni un sistema de clima.
- No hay todavía módulos funcionales de hidratación, energía, temperatura, oxígeno, armadura completa, experiencia o mochila ampliada.
- El HUD de hambre actual es básico y no es todavía el diseño visual final.

## L. Reglas técnicas para evitar errores

- Guardar valores del jugador con PlayerMetaData y prefijos `nexora:`.
- Mantener un solo módulo/API como autoridad para calcular las necesidades y actualizar el HUD.
- Evitar que varios módulos llamen directamente a `player:set_physics_override` para cambiar velocidad o salto. Luanti advierte que estos cambios se pisan entre mods; usar un controlador central o una API de modificadores.
- Actualizar el HUD solo cuando cambie un valor o a intervalos moderados, no reconstruirlo innecesariamente cada frame.
- Probar cada fase en navegador y en un mundo nuevo antes de anunciarla como terminada.
