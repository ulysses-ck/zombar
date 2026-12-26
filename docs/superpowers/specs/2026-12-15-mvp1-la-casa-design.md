# Diseño — MVP-1 "La casa"

- **Estado:** aprobado
- **Fecha:** 2026-12-15
- **Aprobado:** 2026-12-15
- **Hito:** MVP-1, build para itch.io
- **Spec:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Capability map:** [`../../../spec/capability-map.md`](../../../spec/capability-map.md)
- **ADR de navegación:** [`../../../docs/decisions/0002-navigation-and-traversal.md`](../../../docs/decisions/0002-navigation-and-traversal.md)
- **Playtest de MVP-0:** [`../../../docs/playtests/2026-12-13-mvp0-la-horda.md`](../../../docs/playtests/2026-12-13-mvp0-la-horda.md)
- **Primer corte:** A — "La casa navegable" (este documento lo especifica en detalle)
- **Diseño del corte B:** [`2026-12-18-mvp1-corte-b-interaccion-design.md`](2026-12-18-mvp1-corte-b-interaccion-design.md)
- **Diseño del corte C:** [`2026-12-26-mvp1-corte-c-defensa-design.md`](2026-12-26-mvp1-corte-c-defensa-design.md)

## Intención

MVP-0 respondió que el combate funciona: 4/5 de feel y decisión de avanzar. También dejó el problema más caro a la vista: la horda no rodea estructuras, se amontona y tiembla en los huecos, y solo reacciona cuando el jugador se mueve. Eso no es un detalle de pulido: es la diferencia entre una arena y una casa.

MVP-1 existe para responder una pregunta distinta: **¿la horda y el jugador pueden habitar una casa de dos plantas y un patio, con pasos, ventanas, un pozo y barricadas, y seguir sintiéndose bien?** La casa no es decorado: es el escenario que obliga a resolver navegación, traversal y interacción.

El primer corte, **A — La casa navegable**, construye el escenario y la navegación antes que las interacciones. La razón es simple: si la horda no puede rodear una pared, subir una escalera o caer en un pozo y salir, las puertas y ventanas no tienen dónde funcionar. Las interacciones llegan después, sobre una casa que ya se puede recorrer.

## Éxito

### Del corte A

1. Un zombie puede rodear la casa y las paredes interiores sin trabarse ni atravesarlas.
2. Un zombie puede subir la escalera y alcanzar la planta alta.
3. Un zombie puede entrar por la ventana de prueba desde el patio.
4. Un zombie puede caer al pozo, quedar atrapado y salir por la rampa.
5. La pieza de prueba de rebake cambia la ruta al habilitarse o deshabilitarse.
6. Diez zombies mantienen 60 FPS y no forman un bloque en puertas ni esquinas.
7. `./tools/check.sh` verde, con tests nuevos para navegación y traversal.
8. El desarrollador quiere jugar otra noche en la casa.

### De MVP-1 completo

Los 14 criterios de `spec/SPEC-mvp.md`: mover, correr, saltar y subir escaleras; cámara 1ª/3ª; puertas, ventanas y cortinas; stealth por línea de visión; entrada de zombies por ventana; barricada atacada; pozo con caída y rampa; soga; combate; HUD; noche de 5–10 minutos; prop destructible; feedback de jugadores. Además: build de Windows y SFX placeholder.

## Alcance

### Corte A — dentro

- Casa graybox de dos plantas, con patio, escalera, ventana de prueba y pozo con rampa.
- `NavigationService` implementado sobre `NavigationRegion3D` + `NavigationLink3D`, con el contrato del ADR-002.
- Tres regiones: planta baja, planta alta y patio.
- Migración de la IA de zombie de steering directo a `NavigationAgent3D` + separación/avoidance, con consultas throttled.
- Estados nuevos: `FALL` y `TRAPPED`; `TRAVERSE` para el link de ventana.
- Link bidireccional en una ventana de planta baja al patio (siempre abierta en este corte).
- Pozo de 1,5 m con fondo y rampa caminables; el borde no tiene navmesh vertical.
- Pieza precolocada de escalera/plataforma con toggle de debug para validar `mark_region_dirty` → rebake → ruta nueva.
- `main.tscn` cambia la sala graybox por la casa; se conservan reloj, oleadas, combate, HUD, luz y fin de partida.
- Tests unitarios de `NavigationService` y de integración de zombie/casa.

### Corte A — fuera

- Puertas, ventanas y cortinas interactivas; barricadas; soga; stealth por línea de visión.
- Prop destructible y audio.
- Export a Windows y CSV de traducciones.
- Terreno voxel, construcción libre, inventario, loot, armas a distancia, guardado.
- Cambios de balance de combate: los números de MVP-0 se mantienen salvo que un test de navegación demuestre lo contrario.

### MVP-1 después del corte A

| Corte | Contenido | Criterios del spec que desbloquea |
|---|---|---|
| B — Interacción | Puertas, ventanas y cortinas; prompts; línea de visión; links dinámicos; soga one-way | 4, 5, 6, 9 |
| C — Defensa | Barricadas; zombie atacando barricada; prop pre-fracturado | 7, 13 |
| D — Cierre | SFX placeholder; export Windows; playtest con jugadores; pulido | 1, 10, 14 |

El orden B → C → D es una propuesta, no una obligación: cada corte se aprueba con su propio diseño antes de planificarse.

### Anti-goals

- **Horda en rieles:** zombies que siguen el navmesh como un tren, sin separación ni lectura de masa.
- **Casa-museo:** una casa que se recorre pero donde la horda no entra, no rodea o no cae.
- **Traversal mágico:** zombies que se teletransportan por la ventana sin animación legible.
- **Pozo softlock:** un zombie atrapado para siempre porque la rampa no está en el navmesh.
- **Scope creep:** puertas o barricadas colándose en el corte A.
- **Números nuevos sin playtest:** el corte A no re-balancea el combate.

## Restricciones

- Godot 4.8, GDScript tipado, Forward+, graybox.
- ~10 h/semana; el corte A debe ser un tramo corto, no medio MVP-1.
- Sin addons nuevos.
- La IA de zombie no llama a `NavigationServer3D`: usa `NavigationAgent3D` para seguir el path. `NavigationService` es la única capa que consulta el servidor para registro, paths y rebake.
- Todos los zombies comparten radio y altura; un solo navmesh por región.
- Texto visible por `tr()`; nada hardcodeado.
- Tests verdes antes de commit; `./tools/check.sh` es el gate.
- La API 3D de navegación de Godot está marcada como experimental: el contrato aísla el riesgo y los tests lo cubren.

## Enfoques considerados

El usuario eligió el orden; estas eran las alternativas:

### A — Navegación primero (elegido)

Casa-shell + navmesh + links + IA de zombie. Sin interacciones.

- **A favor:** ataca el riesgo mayor y el dolor del playtest; valida la arquitectura del ADR-002 antes de construir encima; el resto de cortes hereda una base probada.
- **En contra:** el primer corte se ve menos “casa jugable”; las puertas y ventanas llegan después.

### B — Interacciones primero

Puertas, ventanas, cortinas y barricadas en la arena actual; navegación al final.

- **A favor:** se ve antes la fantasía de la casa.
- **En contra:** la horda sigue rota; el riesgo técnico grande queda al final y puede obligar a rehacer interacciones.

### C — Casa completa de una vez

Construir todos los módulos y probar al final.

- **A favor:** un solo pase de integración.
- **En contra:** meses sin feedback; máximo riesgo; viola la regla de porciones verticales del capability map.

**Decisión:** A. La navegación es el cimiento; las interacciones se apoyan en ella.

## Diseño

### La casa

Lote de 30 × 24 m. Casa de 14 × 10 m en el centro-oeste; patio de 10 × 10 m al este. Planta baja a y=0, planta alta a y=3,0, tejado a y=6,0. Paredes de 0,3 m.

```
Vista en planta (x →, z ↓)

  +------------------------ lote 30 x 24 ------------------------+
  |                                                              |
  |   +----------------+          +---------------------+         |
  |   |  Casa 14 x 10  |          |  Patio 10 x 10      |         |
  |   |                |          |                     |         |
  |   |  Salón   Cocina|          |    Pozo 3 x 3       |         |
  |   |                |  ventana |    +-----+          |         |
  |   |   Escalera ^   | =========|    |     |  rampa   |         |
  |   |                |          |    +-----+          |         |
  |   |   Recibidor    |          |                     |         |
  |   +--------+-------+          +---------------------+         |
  |            | puerta sur (abierta)                            |
  +--------------------------------------------------------------+
```

- **Planta baja:** recibidor al sur, salón al oeste, cocina al este, escalera al norte. Puerta sur sin hoja en el corte A: un hueco caminable.
- **Planta alta:** rellano, dormitorio al oeste, estudio al este. Barandilla en el hueco de la escalera. Ventana superior al patio queda para el corte B (cortinas y soga).
- **Patio:** pozo de 3 × 3 m y 1,5 m de profundidad, con rampa de 1,2 m de ancho y ~30° en el lado norte. El fondo y la rampa son caminables; las paredes verticales no tienen navmesh.
- **Ventana de prueba:** en la pared este de la planta baja, al patio; hueco de 1,2 × 1,2 m con alféizar a 0,9 m. Tiene un `NavigationLink3D` bidireccional, siempre habilitado en el corte A.
- **Pieza de rebake:** una escalera/plataforma precolocada en el patio que se habilita y deshabilita con una tecla de debug (F3). Al cambiar, la región del patio se marca dirty y se rebakea.

### Navegación por capas

Se implementa el modelo del ADR-002 sin cambiarlo:

| Capa | Responsabilidad | Tecnología |
|---|---|---|
| Superficie caminable | Dónde se puede caminar | `NavigationRegion3D` por región |
| Traversal | Cómo se pasa de una superficie a otra | `NavigationLink3D` (ventana; después puertas y soga) |
| Movimiento local | Cómo se mueven de verdad | `NavigationAgent3D` + avoidance + física + separación |
| Comportamiento | Qué hace el zombie | FSM: chase, attack, fall, trapped, traverse |
| Actualización | Qué pasa cuando el mundo cambia | `mark_region_dirty` → rebake de la región |

Regiones:

- **`GroundRegion`:** planta baja y base de la escalera.
- **`UpperRegion`:** planta alta y rampa de la escalera hasta la planta baja. La escalera visual son escalones decorativos sin colisión; debajo hay una rampa invisible de colisión y navegación para que el navmesh la hornee de forma fiable. El jugador sube por la rampa; ve escalones.
- **`PatioRegion`:** patio, fondo del pozo y rampa del pozo.

Las regiones se conectan por sus bordes de navmesh; no se usan links para la escalera ni para el pozo. Los links quedan para traversal discreto: ventana en A; puertas y soga en B.

Capa de navegación 1 para zombies. La soga del corte B usará una capa propia para el jugador; no se implementa ahora.

### `NavigationService`

Nodo en `game/navigation/navigation_service.gd`, en el grupo `navigation_service`. Es el único que toca `NavigationServer3D`.

Contrato exacto del ADR-002:

```gdscript
class_name NavigationService
extends Node

signal navigation_ready

func get_path(from: Vector3, to: Vector3, layer: int = 1) -> PackedVector3Array
func is_reachable(from: Vector3, to: Vector3, layer: int = 1) -> bool
func register_region(region: NavigationRegion3D, region_id: StringName) -> void
func mark_region_dirty(region_id: StringName) -> void
func register_link(link: NavigationLink3D, link_id: StringName) -> void
func set_link_enabled(link_id: StringName, enabled: bool) -> void
func set_link_cost(link_id: StringName, cost: float) -> void
func wait_until_ready() -> void
```

Reglas de implementación:

- `_ready()` registra las regiones y links del árbol por nombre de nodo; los ids son estables y legibles (`"ground"`, `"upper"`, `"patio"`, `"window_patio"`). El registro y la sincronización se detallan en "Contrato de arranque".
- `get_path` usa `NavigationServer3D.map_get_path` sobre el mapa del mundo, con `optimize = true`.
- `is_reachable` no se fía de un path no vacío: comprueba que el último punto esté a menos de 0,5 m del destino. Un path parcial no cuenta como alcanzable.
- `mark_region_dirty` lanza `bake_navigation_mesh(true)` y emite `region_rebaked(region_id)` al terminar. El servicio expone `region_rebaked` para tests y para el toggle de debug.
- Los cambios de links se aplican en el siguiente frame de física, como dice el ADR. `set_link_enabled` y `set_link_cost` no consultan el path en el mismo frame.
- Las consultas solo se consideran válidas después de `navigation_ready`; un path vacío antes de esa señal no significa "inalcanzable". Los tests esperan la señal y usan timeouts generosos.

### Contrato de arranque

El primer spawn no puede depender de que el navmesh esté listo "por suerte". La secuencia es explícita:

1. `NavigationService` es hijo de `Main`, después de `House` en `main.tscn`. Su `_ready()` registra las regiones y links y arranca `_sync_map()`.
2. `_sync_map()` espera dos frames de física (`await get_tree().physics_frame` dos veces) y emite `navigation_ready`. `wait_until_ready()` retorna de inmediato si la señal ya ocurrió. Si el builder elige hornear en runtime, la sincronización incluye también el `bake_finished` de cada región; si hornea en el editor, los dos frames bastan. `navigation_ready` nunca se emite con una región a medio hornear.
3. `main.gd._ready()` cablea sesión, luz y HUD como hoy, luego hace `await navigation.wait_until_ready()` y solo entonces llama a `horde.setup(clock)`.
4. `HordeDirector.setup(clock)` conserva su comportamiento: conecta `hour_changed` y spawnea la hora actual de forma síncrona. El reloj arranca a las 18:00 y la primera hora dura 25 s; la espera de dos frames (~33 ms) no puede saltarse ninguna oleada.
5. Si no hay `NavigationService` (arenas de test), el zombie sigue funcionando con el fallback de `CHASE` descrito abajo. Los tests de combate no necesitan navmesh.

La API añadida es pequeña a propósito: `navigation_ready` y `wait_until_ready()`. No hay `setup()` ni estado "a medio arrancar": o el servicio está listo, o `wait_until_ready()` sigue esperando.

### IA de zombie

`Zombie` conserva su FSM y su combate; cambia cómo se mueve.

- `zombie.tscn` gana un `NavigationAgent3D`: radio 0,4 m, altura 1,8 m, velocidad máxima 4,2 m/s, avoidance activada, `neighbor_distance = 2,0`, `max_neighbors = 8`, `time_horizon = 0,5`.
- En `CHASE`, el zombie actualiza `agent.target_position` al jugador cada `path_update_interval` (0,5 s ± 0,2 aleatorio) y sigue `agent.get_next_path_position()`. Entre actualizaciones sigue el path actual; no hay A* por frame.
- Si el agente devuelve un path vacío (mapa sin sincronizar, región en rebake o escena sin navmesh), el zombie usa el steering directo de MVP-0 como **fallback de compatibilidad**: avanza hacia el jugador con separación y `StepClimber`. En cuanto hay path —aunque sea parcial— manda el path. Esto mantiene jugables las arenas de test sin navmesh y evita que la horda se congele durante un rebake; el steering directo no vuelve a ser el modo principal.
- Si el path es parcial (destino inalcanzable, por ejemplo el jugador sobre un prop), el zombie sigue el path hasta su último punto y se detiene ahí; no hace fallback directo contra la pared. Reintenta en el siguiente tick.
- La separación de MVP-0 se conserva sumada a la dirección del path. El avoidance del agente y la separación se complementan: avoidance evita choques locales, separación mantiene la masa.
- Con avoidance activada, el zombie asigna la velocidad deseada al agente y mueve el `CharacterBody3D` con la velocidad segura de `velocity_computed`; la separación se suma antes de esa asignación.
- `StepClimber` se conserva como red de seguridad para escalones pequeños que el navmesh no cubra.
- **`FALL`:** si el zombie deja de estar en el suelo y desciende más de 0,8 m, entra en caída: sin steering, solo gravedad. Al aterrizar, `_inside_well` decide: `TRAPPED` si cayó dentro del pozo, `CHASE` si no.
- **`TRAPPED`:** el zombie usa el agente para pathar hacia el `ExitPoint` de la rampa, que está fuera del área. Al cruzar el borde o quedar a menos de 0,5 m del punto, vuelve a `CHASE`. Si no hay path, se queda en el fondo y reintenta en el siguiente tick (no softlock silencioso: el test de integración lo detecta).
- **`TRAVERSE`:** cuando `NavigationAgent3D.link_reached` dispara para el link de ventana, el zombie entra en `TRAVERSE`: desactiva colisión y gravedad, se mueve por un tween de 0,4 s desde la entrada a la salida del link, y vuelve a `CHASE`. El link no mueve al agente solo.
- El ataque, windup, stagger y muerte no cambian.

La horda del corte A son 10 zombies. No hay paths compartidos ni flow field: con 10 agentes y consultas cada 0,5 s el coste es trivial. Si el playtest o un test de rendimiento lo pide, se añade un caché compartido; no se adelanta.

### Volumen del pozo

`house.tscn` incluye `WellVolume`, un `Area3D` en el grupo `well_volume`, con `monitoring = true` y `collision_mask = 4` (zombies), sin capa de colisión propia. Su caja cubre el interior del pozo (3 × 3 m, del fondo a −1,5 m hasta el borde a 0) y tiene un `Marker3D` hijo llamado `ExitPoint` en la salida de la rampa.

- En `_ready()`, el zombie busca las áreas del grupo `well_volume` y conecta `body_entered`/`body_exited`; si no hay ninguna (tests sin casa), no pasa nada.
- `body_entered` con `body == self` marca `_inside_well = true`; `body_exited` lo desmarca y, si el estado es `TRAPPED`, vuelve a `CHASE`.
- `FALL` se dispara por distancia de caída, no por el área: si el zombie deja el suelo y desciende más de 0,8 m, entra en `FALL`. Al aterrizar, `_inside_well` decide `TRAPPED` o `CHASE`.
- `TRAPPED` pathea hacia `ExitPoint`; al cruzar el borde del área (o quedar a menos de 0,5 m), vuelve a `CHASE`.

El área no sustituye al navmesh: el fondo y la rampa siguen siendo superficies caminables. Solo decide en qué estado entra el zombie al aterrizar y cuándo lo abandona.

### Horda y oleadas

`HordeDirector` conserva `WavePlan` (3/3/2/2 a las 18/20/22/00) y el reloj. Cambian los puntos de spawn: seis `Marker3D` en los bordes del lote, a más de 4 m del jugador, alternando lados. Los zombies se spawnean como hijos del director, igual que en MVP-0.

`main.gd` respeta el contrato de arranque: cablea sesión, luz y HUD, espera `navigation.wait_until_ready()` y solo entonces llama a `horde.setup(clock)`. El primer spawn ya tiene regiones registradas y mapa sincronizado. Un test comprueba que cada uno de los seis markers tiene path hasta el jugador.

### Cámara, combate y HUD

No cambian en el corte A. El bate sigue seleccionando objetivos por arco horizontal con tolerancia vertical de 1,2 m; el HUD, el reloj, la luz y el fin de partida se reutilizan tal cual. La única diferencia es que el jugador ahora puede subir a la planta alta y el combate debe funcionar ahí: el arco usa la posición del jugador, no la de la cámara.

### Colisiones y capas

| Capa | Uso |
|---|---|
| 1 | Jugador |
| 2 | Mundo (casa, patio, props) |
| 4 | Zombies |

- Jugador: `collision_layer = 1`, `collision_mask = 6`.
- Zombie: `collision_layer = 4`, `collision_mask = 3`.
- Suelo, paredes, escalera visual y rampa: capa 2.
- Los zombies no colisionan entre sí; la separación y el avoidance evitan apilarse.
- La ventana de prueba tiene un hueco físico real: el zombie lo cruza por el link, no atravesando la pared.

### Estructura de archivos

```
game/
  navigation/
    navigation_service.gd      (nuevo) contrato y registro
  levels/
    house.tscn                 (nuevo) casa, patio, regiones, links, pozo
    house.gd                   (nuevo, si hace falta para debug de rebake)
    graybox_room.tscn          (se conserva como arena de pruebas)
  zombies/
    zombie.gd                  (modificado: agente, FALL, TRAPPED, TRAVERSE)
    zombie.tscn                (modificado: NavigationAgent3D)
    horde_director.gd          (modificado: puntos de spawn del lote)
  main.gd                      (modificado: setup de navegación)
  main.tscn                    (modificado: House + NavigationService)
tests/
  unit/test_navigation_service.gd        (nuevo)
  integration/test_zombie_navigation.gd  (nuevo)
  integration/test_house_scene.gd        (nuevo)
  integration/test_main_scene.gd         (modificado: espera el arranque de navegación)
  fixtures/nav_test_map.tscn             (nuevo, si hace falta)
```

`graybox_room.tscn` deja de cargarse en `main.tscn`; se conserva como arena de pruebas de combate hasta que el corte B la reemplace. No se borra en A.

## Números de partida

Todos son exports o constantes de escena; estos son los valores iniciales.

| Parámetro | Valor |
|---|---|
| Lote | 30 × 24 m |
| Casa | 14 × 10 m, dos plantas |
| Altura entre plantas | 3,0 m |
| Paredes | 0,3 m |
| Puerta sur | hueco de 1,2 × 2,2 m |
| Ventana de prueba | 1,2 × 1,2 m, alféizar 0,9 m |
| Escalera | 3,0 m de subida, ~5,0 m de recorrido (31°) |
| Rampa invisible de escalera | misma pendiente, ancho 1,2 m |
| Pozo | 3 × 3 × 1,5 m |
| Rampa del pozo | 1,2 m de ancho, ~30° |
| Navmesh | cell 0,25, cell_height 0,25, radio 0,4, altura 1,8, pendiente máx. 45°, escalón máx. 0,3 |
| Agente zombie | radio 0,4, altura 1,8, vel. máx. 4,2, avoidance on |
| Actualización de path | 0,5 s ± 0,2 s |
| Traversal de ventana | 0,4 s |
| Caída al pozo | umbral 0,8 m |
| Rebake | objetivo < 150 ms por región |
| Zombies | 10, oleadas 3/3/2/2 |

## Testing

### Unitarios

- `NavigationService`: registro de regiones y links; `navigation_ready` se emite una sola vez tras dos frames de física y `wait_until_ready()` retorna de inmediato si ya está lista; `get_path` devuelve un path en una región plana; `is_reachable` verdadero dentro y falso al otro lado de una pared; un link deshabilitado hace inalcanzable el destino y habilitado lo vuelve alcanzable; `set_link_cost` cambia el coste sin romper el path; `mark_region_dirty` emite `region_rebaked` y la ruta cambia tras el rebake.
- Los tests esperan `navigation_ready` (o dos frames de física) tras registrar regions/links y usan timeouts generosos para el rebake.

### Integración

- `test_zombie_navigation`: un zombie y un jugador separados por una pared en L; el zombie rodea y reduce distancia sin atravesar la pared.
- Sin navmesh: el zombie persigue al jugador con el fallback directo (compatibilidad con las arenas de combate y los tests existentes).
- Escalera: zombie en planta baja, jugador en planta alta; el zombie alcanza y > 2,5 m de altura.
- Pozo: el zombie cae dentro de `WellVolume`, entra en `TRAPPED` y vuelve a estar sobre el patio por la rampa.
- Ventana: zombie en el patio, jugador dentro; el zombie cruza el link y queda dentro.
- `test_house_scene`: `main.tscn` espera `navigation_ready`, arranca con la casa, las tres regiones registradas, el jugador y 3 zombies; existe un path desde el primer spawn hasta el jugador y desde los seis markers.
- `test_main_scene` se adapta al arranque asíncrono: espera `navigation_ready` y el primer spawn antes de contar zombies.

Los tests de navegación son más lentos que los de lógica; se usan timeouts y aserciones de progreso (distancia que baja, altura que sube, posición dentro/fuera), no posiciones exactas.

### Manual

Playtest del corte A con checklist:

- La horda rodea la casa y las paredes interiores sin trabarse.
- Sube la escalera y baja; no se cae por la barandilla.
- Entra por la ventana de prueba de forma legible.
- Cae al pozo, se agrupa y sale por la rampa.
- El toggle F3 cambia la ruta del patio.
- 10 zombies a 60 FPS.
- El combate de MVP-0 sigue funcionando en planta baja y en la escalera.

## Riesgos

- **El navmesh no hornea bien la escalera.** Mitigación: rampa invisible de colisión/navegación bajo los escalones visuales, `agent_max_climb` 0,3, test de subida.
- **El traversal de ventana se ve teletransportado.** Mitigación: tween de 0,4 s, colisión y gravedad off durante el cruce, un solo link en A.
- **La horda se atasca en puertas y esquinas.** Mitigación: huecos de 1,2 m, avoidance + separación, test de rodeo y playtest.
- **El pozo hace softlock.** Mitigación: fondo y rampa en el navmesh; test de caída y salida; si falla, estado `TRAPPED` con ruta de emergencia scripteada.
- **El rebake async ensucia los tests.** Mitigación: señal `region_rebaked` con timeout; el toggle de debug no bloquea el frame.
- **Los zombies spawnean antes de que el navmesh esté listo.** Mitigación: `main.gd` espera `navigation_ready` antes de `horde.setup`; los seis spawns se validan con test de path.
- **La casa tapa la legibilidad nocturna.** Mitigación: ventanas y huecos dejan pasar la luz; el playtest lo decide.
- **Scope creep:** puertas y barricadas son tentadoras. Mitigación: el corte A las deja fuera explícitamente.

## Decisiones del builder (revisables)

- Rampa invisible bajo escalones visuales para un navmesh fiable.
- Los escalones visuales no colisionan; la rampa invisible es la única superficie física y de navegación de la escalera.
- Tres regiones; la escalera pertenece a `UpperRegion` y conecta por borde con `GroundRegion`.
- Una ventana de prueba con link bidireccional en A; el resto de ventanas y puertas en B.
- Paths por agente con consultas throttled; sin flow field compartido en A.
- El arranque es explícito: `NavigationService` se auto-registra y emite `navigation_ready`; `main.gd` espera antes de `horde.setup`.
- `CHASE` sigue el path del agente; el steering directo queda solo como fallback cuando el path está vacío (arenas sin navmesh y rebakes).
- El pozo se detecta con un `Area3D` (`WellVolume`) en el grupo `well_volume`, no con coordenadas dentro de `zombie.gd`; el área incluye un `ExitPoint`.
- Casa nueva en `house.tscn`; la sala graybox se conserva como arena de pruebas.
- El pozo tiene fondo y rampa caminables; las paredes verticales no.
- El toggle F3 es una herramienta de debug, no una mecánica de jugador.
- Los números de combate de MVP-0 no se tocan en A.

## Lo que queda al builder

- Layout exacto de habitaciones, puertas y ventanas dentro de las dimensiones dadas.
- Forma y animación graybox de la escalera, la barandilla y el pozo.
- Curvas y tiempos del tween de traversal.
- Coordenadas finas de los seis puntos de spawn.
- Nombres y organización final de los tests.
- Estrategia exacta de horneado (editor vs runtime) para las regiones estáticas.
- Ajuste de radios y distancias tras el primer playtest.

## Roadmap de MVP-1

1. **A — La casa navegable** (este documento): casa, patio, pozo, navegación, IA.
2. **B — Interacción:** puertas, ventanas, cortinas, prompts, línea de visión, links dinámicos, soga.
3. **C — Defensa:** barricadas, ataque a barricada, prop destructible.
4. **D — Cierre:** SFX placeholder, export a Windows, playtest con jugadores y pulido.

Cada corte se diseña, planifica e implementa por separado; no se abre el siguiente hasta que el anterior esté jugado y aprobado.
