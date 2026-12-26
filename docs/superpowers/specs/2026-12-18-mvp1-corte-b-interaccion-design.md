# Diseño — MVP-1, corte B: Interacción, stealth y soga

- **Estado:** aprobado
- **Fecha:** 2026-12-18
- **Aprobado:** 2026-12-19
- **Hito:** MVP-1, corte B
- **Spec:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Capability map:** [`../../../spec/capability-map.md`](../../../spec/capability-map.md)
- **Diseño MVP-1:** [`2026-12-15-mvp1-la-casa-design.md`](2026-12-15-mvp1-la-casa-design.md)
- **Diseño MVP-2:** [`2026-12-18-mvp2-combate-simcade-design.md`](2026-12-18-mvp2-combate-simcade-design.md)
- **ADR de navegación/traversal:** [`../../../docs/decisions/0002-navigation-and-traversal.md`](../../../docs/decisions/0002-navigation-and-traversal.md)
- **Playtest del corte A:** [`../../../docs/playtests/2026-12-15-mvp1-la-casa-navegable.md`](../../../docs/playtests/2026-12-15-mvp1-la-casa-navegable.md)
- **Corte anterior:** A — La casa navegable (aprobado)
- **Aprobación:** aprobado por el desarrollador el 2026-12-19
- **Actualización 2026-12-26 (playtest):** el desarrollador pidió que la soga también permita ascender de forma scripteada desde el patio; ver Task 9 del plan.

## Intención

El corte A dejó una casa que se puede recorrer y una horda que la rodea, pero la casa todavía no se puede habitar: la ventana está siempre abierta, no hay puertas, las cortinas no existen, los zombies siempre saben dónde está el jugador y no hay forma de bajar del segundo piso salvo la escalera. El corte B convierte la casa en un espacio de decisiones: abrir para entrar o cerrar para bloquear, correr las cortinas para cortar la visión, usar la ventana como entrada de la horda y la soga como escape y regreso scripteado entre la ventana superior y el patio.

La pregunta del corte es: **¿la casa se siente como un refugio con decisiones tácticas, y no como un decorado con puertas de utilería?**

## Objetivos

- Puerta sur, puerta interior, ventana inferior, ventana superior, cortinas y soga, todas interactuables con `E` y prompt contextual.
- Links de navegación dinámicos: una abertura cerrada es una barrera de pathing; una abierta es un cruce legible.
- Stealth mínimo pero honesto: cono de visión, línea de visión, memoria corta y búsqueda; las cortinas, puertas y ventanas cerradas bloquean la visión.
- Soga bidireccional scripteada entre la ventana superior y el patio, visible y vulnerable en ambos sentidos.
- Tests nuevos y adaptación de los existentes; `./tools/check.sh` verde.
- Sin cambios de balance de combate ni de números de MVP-0/MVP-2.

## No objetivos

- Barricadas, ataque de zombies a barricadas y prop destructible: corte C.
- Oído, ruido, patrullas complejas, loot, inventario, armas a distancia o crafting.
- Salto/vault de ventanas por el jugador; los zombies abren puertas o ventanas.
- SFX, export a Windows y playtest formal con jugadores: corte D.
- Arte final de puertas, ventanas o cortinas: todo sigue en graybox.
- Cambios a la IA de horda más allá de lo necesario para el asedio y el stealth.

## Anti-goals

- Interactuar a través de paredes o a distancia irreal.
- Puerta cerrada que los zombies atraviesan o link que los teletransporta sin cruce legible.
- Cortina cerrada que no corta la visión, o zombie que sigue conociendo la posición exacta del jugador.
- Trepado libre por la soga con input o salto en cualquier momento, o descenso mágico con fundido.
- Horda que se queda congelada en el spawn porque nunca vio al jugador.
- Scope creep: barricadas, prop destructible o inventario colándose en B.

## Alcance

### Dentro

- `game/interaction/`: base `Interactable`, sensor de interacción, puerta, ventana, cortina y soga.
- `game/zombies/zombie_perception.gd`: percepción del zombie; estados `SEARCH` y `SIEGE`.
- Cambios en `house.tscn`/`house.gd`: umbrales, bloqueadores de navmesh, links, ventana superior, cortinas, soga y puntos de asedio.
- Prompt en el HUD y bloqueo de input/combate durante el descenso.
- Tests unitarios, de integración y adaptaciones de los tests de navegación/combate existentes.

### Fuera

- Barricadas, ataque a barricada, prop pre-fracturado (corte C).
- SFX placeholder, export, playtest formal (corte D).
- Voz, oído, percepción avanzada, patrullas, loot, inventario, armas a distancia.
- Cambios de arte final; la casa y los props siguen en graybox.

### Criterios del spec que desbloquea

| Criterio | Cómo lo cubre B |
|---|---|
| 4. Abrir/cerrar una puerta, una ventana y sus cortinas | Puerta sur, puerta interior, ventana inferior, ventana superior y cortinas superiores, con prompt y `E` |
| 5. Cerrar cortinas y que un zombie deje de verte | Percepción con línea de visión; la cortina cerrada bloquea el raycast |
| 6. Ver zombies entrar por una ventana abierta | Ventana inferior con link dinámico; el zombie cruza con `TRAVERSE` |
| 9. Bajar del segundo piso con la soga | Soga bidireccional scripteada en la ventana superior; descenso y ascenso visibles y vulnerables |

## Approaches

Se evaluaron cuatro decisiones de arquitectura. El desarrollador eligió **A en las cuatro** el 2026-12-18. Las alternativas quedan registradas para que el builder entienda por qué no se eligieron.

### 1. Interacción

- **A (elegida) — Base `Interactable` + sensor en el jugador.** Cada objeto extiende una base chica con `get_prompt()` e `interact(player)` y vive en una capa de interacción propia. El jugador lanza un raycast desde la cámara, muestra el prompt en el HUD y con `E` interactúa. Una sola regla de input y prioridad; cada objeto conserva su estado; se testea sin HUD.
- **B — Manager central.** Un `InteractionManager` recorre los objetos y elige el más cercano. Centraliza la prioridad, pero agrega una capa de indirección y estado global que no hacen falta para una casa.
- **C — Input dentro de cada objeto.** Cada objeto detecta al jugador con su propio `Area3D`. Dispersa input y prompts, y dos objetos superpuestos se pisan.

### 2. Puertas y ventanas

- **A (elegida) — Hueco de navegación fijo + link dinámico + cruce scripteado.** En cada umbral se hornea un bloqueador invisible en una capa que solo ve el navmesh. Eso deja un hueco permanente. Un `NavigationLink3D` cruza el hueco y se habilita/deshabilita según el estado; el zombie lo cruza con el mismo tween de `TRAVERSE`. La hoja cerrada bloquea físicamente y bloquea la visión; la abierta se aparta. El jugador cruza puertas caminando. Sin rebakes en runtime: paths deterministas y tests estables.
- **B — Rebake de la región al abrir/cerrar.** El navmesh siempre coincide con el mundo, pero cada cambio dispara un bake asíncrono, genera hitches y vuelve flaky los tests.
- **C — Zombies que abren puertas.** Sin hueco ni link: la puerta es un obstáculo físico y el zombie la abre. Mata la fantasía de cerrar la puerta y esconderse; la puerta pasa a ser un retraso de dos segundos.

Llamadas del desarrollador: en B los zombies **no** abren puertas ni ventanas (una abertura cerrada es barrera), y el jugador **no** salta ventanas (usa puertas, escalera y soga).

### 3. Stealth

- **A (elegida) — Cono de visión + línea de visión + memoria corta.** El zombie ve si el jugador está dentro de rango, dentro de un cono horizontal y con un raycast despejado. Puertas, ventanas y cortinas cerradas bloquean el raycast. Al perderte, recuerda la última posición y va hacia ahí; después busca y, si no encuentra nada, merodea un punto de asedio cerca de la casa/patio.
- **B — Solo línea de visión (360°), persecución siempre informada.** Cerrar una cortina solo frena el ataque: el zombie sigue caminando directo a la posición exacta. El stealth se siente falso.
- **C — Percepción completa (vista + oído + memoria + investigación).** El oído es un sistema nuevo con su propio tuning; excede "línea de visión simple" y queda para V1.

### 4. Soga

- **A (elegida) — Descenso scripteado one-way.** El jugador se agarra en la ventana superior, se bloquean input y colisión, y baja por un tween hasta el patio. No se sube; para volver, escalera.
- **B — Soga escalable.** Subir/bajar con input y saltar en cualquier momento. Suma un estado de movimiento, animación y casos borde; compite con la escalera.
- **C — Fade/teleport.** Rompe el anti-goal de "traversal mágico".

## Diseño

### Capas y convenciones

| Capa | Bit | Uso |
|---|---|---|
| 1 | 1 | Jugador |
| 2 | 2 | Mundo (casa, hojas, props) |
| 3 | 4 | Zombies |
| 4 | 8 | Bloqueador de navmesh (solo bake) |
| 5 | 16 | Interactuables |
| 6 | 32 | Bloqueador de visión (cortinas) |

- El jugador conserva `collision_layer = 1`, `collision_mask = 6` (mundo + zombies). Los zombies conservan `collision_layer = 4`, `collision_mask = 3` (jugador + mundo). Ninguno colisiona con las capas 8, 16 o 32.
- El bake de navmesh usa `geometry_collision_mask = 2 | 8` (mundo + bloqueador). Los bloqueadores de navmesh son `StaticBody3D` en la capa 8, sin malla, sin colisión física para el jugador ni los zombies.
- La capa 32 es solo para el raycast de visión. Las cortinas no bloquean movimiento.
- Los links de puertas y ventanas usan la capa de navegación 1 (zombies). El link de la soga usa la capa 2 (jugador) y es one-way.
- Se agregan nombres de capas en `project.godot` para claridad (`nav_blocker`, `interactable`, `vision_blocker`). No cambia la física.

### `Interactable` y sensor

`game/interaction/interactable.gd`:

```gdscript
class_name Interactable
extends Area3D

signal state_changed

@export var prompt_key: String = ""

func get_prompt() -> String:
	return tr(prompt_key)

func can_interact(_player: Node3D) -> bool:
	return true

func interact(_player: Node3D) -> void:
	push_error("Interactable.interact() must be overridden")
```

- La base es un `Area3D` en la capa 16, `collision_mask = 0`, `monitoring = false`, `monitorable = true`. El área de interacción es una caja chica alrededor del asa/pomo, no todo el objeto. Cada asa tiene una malla visible de graybox (caja o cilindro de ~0,15 m).
- Puertas y ventanas se interactúan desde ambas caras: cada hoja lleva un asa visible de cada lado (`HandleFront` y `HandleBack`) y el `Interactable` tiene dos `CollisionShape3D` de interacción, uno por cara, que sobresalen ~0,05–0,1 m de la hoja/sash para que la propia hoja (capa 2) no ocluya el área en el raycast. Las formas de interacción son hijas directas del `Area3D` raíz (en Godot una `CollisionShape3D` solo aporta forma física a su padre directo; anidarla bajo `Pivot` la deja sin efecto) y se sincronizan cada frame de física con la transformada global de `Pivot` para acompañar el giro de la hoja; el sensor no necesita reglas especiales.
- El sensor es `InteractionSensor`, hijo del jugador. Exporta `max_distance = 2.5`, `ray_length = 6.5`, `ray_mask = 2 | 16`, `camera_path`. Cada frame de física lanza un rayo desde la cámara hacia adelante, con `collide_with_areas = true` y `collide_with_bodies = true`, excluyendo al jugador. Si el primer impacto es un `Interactable`, está a ≤2,5 m del pecho del jugador y `can_interact()` es verdadero, se convierte en el target.
- El sensor emite `target_changed(target: Interactable)` y `prompt_changed(prompt: String)`. El HUD muestra `[E] <prompt>`; el jugador usa `target` al presionar `interact`.
- El sensor reevalúa el prompt del target cada frame y emite solo cuando cambia. Así el prompt pasa de "Open door" a "Close door" sin que cada objeto conozca el HUD.
- El raycast incluye la capa 2 para que una pared bloquee la interacción. No incluye zombies ni al jugador.
- En tercera persona el rayo nace en la cámara (3 m detrás); la distancia de 2,5 m se mide desde el pecho del jugador, no desde la cámara.
- Las asas están separadas para que no se pisen: en la ventana superior, el pestillo queda a un lado, el tirador de la cortina al otro y la soga en el centro exterior. El rayo elige el impacto más cercano; no hay prioridades ocultas.

### Puertas

`game/interaction/door.gd` y `door.tscn`:

- `Door extends Interactable`. Exporta `link_path`, `width = 1.2`, `height = 2.2`, `open_angle_deg = 90.0`, `swing_duration = 0.25`, `starts_open = false`.
- Nodos: `Pivot` (Node3D en la bisagra), `Leaf` (`AnimatableBody3D` en la capa 2, con caja de `width × height × 0.1`), `HandleFront` y `HandleBack` (mallas chicas en el borde libre, una por cara) y dos `CollisionShape3D` de interacción (hijas directas del `Area3D` raíz, sincronizadas con `Pivot` en `_physics_process`), uno por cara, sobresaliendo de la hoja.
- `get_prompt()` devuelve "Close door" o "Open door" según `is_open`.
- `interact()` llama a `toggle()`. `toggle()` anima el pivote 90° en 0,25 s, cambia `_is_open`, habilita/deshabilita el link y emite `state_changed`.
- Al abrir, el link se habilita al inicio de la animación; al cerrar, se deshabilita al inicio. Un zombie que ya está cruzando termina su tween; uno que todavía no inició `TRAVERSE` es rechazado en `_on_link_reached` y recalcula su path (ver FSM del zombie).
- La hoja cerrada bloquea físicamente y bloquea la visión (capa 2). La hoja abierta se aparta del hueco.
- La puerta no conoce al `NavigationService`: referencia su `NavigationLink3D` por `NodePath` y cambia `enabled` directamente. El servicio lo descubre y lo expone por id para tests/debug.
- Estado inicial: puerta sur cerrada, puerta interior abierta.

### Ventanas

`game/interaction/house_window.gd` y `window.tscn`:

- `HouseWindow extends Interactable` (el nombre evita el conflicto con el `Window` nativo de Godot). Exporta `link_path`, `width = 1.2`, `height = 1.2`, `sill = 0.9`, `open_angle_deg = 60.0`, `swing_duration = 0.3`, `starts_open = false`.
- Nodos: `Pivot` (bisagra vertical a un lado), `Sash` (`AnimatableBody3D` en la capa 2, con caja de `width × height × 0.06`), `HandleFront` y `HandleBack` en el borde libre y dos `CollisionShape3D` de interacción (hijas directas del `Area3D` raíz, sincronizadas con `Pivot` en `_physics_process`), uno por cara, sobresaliendo del sash.
- `get_prompt()` devuelve "Close window" o "Open window".
- `interact()` alterna la hoja y el link. La hoja cerrada bloquea físicamente y bloquea la visión; la abierta gira hacia afuera y deja el hueco libre.
- `is_open` es público; la soga lo consulta. La ventana emite `state_changed`.
- Estado inicial: ventana inferior cerrada, ventana superior cerrada.

### Cortinas

`game/interaction/curtain.gd` y `curtain.tscn`:

- `Curtain extends Interactable`. Exporta `slide_distance = 0.5`, `slide_duration = 0.3`, `starts_closed = false`.
- Nodos: `LeftPanel` y `RightPanel` (mallas, sin colisión física), `VisionBlocker` (`StaticBody3D` en la capa 32, sin máscara, con caja de `width × height × 0.05` que cubre el hueco) y `Pull` (malla en el borde).
- `get_prompt()` devuelve "Close curtains" o "Open curtains".
- `interact()` desliza los paneles y habilita/deshabilita el `VisionBlocker`. La cortina no bloquea movimiento: el jugador y los zombies pueden atravesarla.
- Solo la ventana superior tiene cortinas; la inferior es la entrada de la horda y no lleva cortinas en B.
- Estado inicial: cortinas abiertas (bloqueador deshabilitado, paneles apartados).

### Soga

`game/interaction/rope.gd` y `rope.tscn`:

- `Rope extends Interactable`. Exporta `window_path`, `top_path`, `bottom_path`, `landing_path = ^"Landing"`, `duration = 1.4`.
- Nodos: `RopeMesh` (cilindro fino gris, sin colisión, desde el alféizar hasta el patio), `Top`, `Bottom` y `Landing` (`Marker3D`) y el `CollisionShape3D` de interacción sobre la soga (`0.4 × 3.8 × 0.4`, mundo `y ≈ 0.2..4.0`), fuera de la ventana.
- `get_prompt_for(player)` devuelve `"Descend rope"` si el jugador está del lado alto y `"Climb rope"` si está del lado bajo; `get_prompt()` devuelve `"Descend rope"` o vacío. `InteractionSensor` pide el prompt con `get_prompt_for(player)` (por defecto `Interactable` delega en `get_prompt()`).
- `can_interact(player)` exige que la ventana esté abierta y que el jugador no esté en un tránsito. Lado alto (`player.y >= top.y - 0.5`): permite descenso si el jugador tiene `start_rope_descent`. Lado bajo (`player.y <= top.y - 1.5`): permite ascenso si hay `Landing` y el jugador tiene `start_rope_ascent`. Entre ambos, falso.
- `interact(player)` llama a `player.start_rope_descent(top, bottom, duration)` o `player.start_rope_ascent(bottom, top, landing, duration)` según el lado.
- El área de la soga se habilita solo con la ventana abierta; si está cerrada, el rayo no la ve y el pestillo de la ventana queda como target.
- El ascenso es scripteado e inverso al descenso: 0.2 s al punto `Bottom`, subida por la soga y 0.2 s hasta `Landing` (piso alto junto a la ventana). El jugador sigue visible y vulnerable y con input/combate/interacción bloqueados durante todo el tránsito.
- El link de soga en la capa 2 existe como contrato de navegación del jugador; el tránsito real es scripteado. Los zombies no lo ven.
- Durante el descenso y el ascenso el jugador sigue visible y vulnerable (decisión del desarrollador del 2026-12-19): no es una ventana de invulnerabilidad.

### Percepción de zombie

`game/zombies/zombie_perception.gd`, nodo hijo del zombie:

- Exporta `enabled = true`, `sight_range = 14.0`, `fov_degrees = 110.0`, `vertical_tolerance = 3.5`, `eye_height = 1.6`, `target_height = 1.6`, `memory_duration = 4.0`, `search_duration = 3.0`, `check_interval = 0.2`, `vision_mask = 1 | 2 | 32`.
- Cada 0,2 s calcula visibilidad: distancia ≤14 m, dirección dentro de un cono horizontal de 110°, diferencia vertical entre ojos y cabeza ≤3,5 m, y raycast de ojos a cabeza sin obstáculos. El raycast incluye jugador (1), mundo (2) y cortinas (32); excluye al propio zombie. El primer impacto debe ser el jugador.
- Si ve: guarda `last_seen_position`, reinicia `memory_left = 4.0` y marca `has_seen = true`. Si no ve: `memory_left` baja cada frame.
- `enabled = false` reporta `can_see = true` y no actualiza memoria. Es una válvula de aislamiento para tests de navegación/combate que no prueban stealth; el juego lo deja en `true`.
- El zombie rota suavemente su cuerpo hacia la dirección de movimiento/objetivo (8 rad/s). La percepción usa `-global_transform.basis.z` como frente. Se agrega una caja chica en el frente del zombie (cabeza/mirada, sin colisión) para que el jugador pueda leer hacia dónde mira.

### FSM del zombie

Se agregan dos estados a `Zombie.State`: `SEARCH` y `SIEGE`.

Un zombie nace en `SIEGE` si nunca vio al jugador; si la percepción está activa y el jugador ya está a la vista, pasa a `CHASE` en el primer tick. Con `perception.enabled = false`, `can_see` es true y el estado efectivo es `CHASE`, preservando los tests de navegación/combate existentes. `last_seen_position` solo es válido cuando `has_seen = true`.

- **`CHASE`:** si `perception.can_see`, persigue al jugador y actualiza `last_seen_position`, `has_seen = true` y `memory_left = memory_duration`. Si no ve: con `has_seen` y `memory_left > 0` persigue `last_seen_position`; con `has_seen` y memoria expirada entra en `SEARCH`; si nunca vio al jugador (`has_seen = false`) entra en `SIEGE`. Ataca solo si `can_see` (o si la percepción está desactivada).
- **`SEARCH`:** solo existe con `has_seen = true`; camina hacia `last_seen_position` y, si llega, gira en el lugar. Dura como máximo 3 s. Si ve al jugador, vuelve a `CHASE`; si no, entra en `SIEGE`.
- **`SIEGE`:** estado inicial de un zombie que nunca vio al jugador. Merodea cerca de `siege_anchor` con puntos aleatorios alcanzables (radio 6 m, nuevo punto cada 3–5 s); si no tiene ancla, usa su posición de spawn. Si ve al jugador, vuelve a `CHASE`.
- **Links dinámicos:** `CHASE`, `SEARCH` y `SIEGE` navegan con el `NavigationAgent3D` y pueden cruzar links habilitados; `_on_link_reached` acepta esos tres estados. Antes de entrar en `TRAVERSE` consulta `NavigationService.is_link_enabled_at(entry, exit)`; si el link ya no está habilitado (por ejemplo, cerraron la puerta mientras el path estaba fresco), no cruza: descarta el path actual y fuerza el recálculo en el siguiente tick. Si no hay `NavigationService` en el árbol (tests unitarios aislados), asume que el link está habilitado. Un zombie que ya está en `TRAVERSE` termina su tween aunque el link se deshabilite; al terminar reevalúa: si ve al jugador pasa a `CHASE`, y si no, retoma el estado desde el que cruzó (`SEARCH` o `SIEGE`), o aplica la regla de memoria si venía de `CHASE`.
- **`WINDUP`:** el golpe se resuelve solo si el jugador sigue visible (o la percepción está desactivada). Cerrar una puerta o cortina durante el windup hace fallar el golpe.
- **`TRAVERSE`, `FALL`, `TRAPPED`, `STAGGER`, `RECOVER`, `DEAD`:** sin cambios de comportamiento; la percepción se sigue actualizando, pero esos estados no atacan. Al aterrizar o recuperarse se reevalúa el estado con la misma regla de percepción.

El `HordeDirector` asigna a cada zombie el `siege_anchor` más cercano de un grupo de `Marker3D` (`siege_point`) repartidos alrededor de la casa y el patio, fuera del pozo y sobre navmesh. Si no hay marcadores (tests sin casa), el ancla es el spawn. Esto mantiene la horda convergiendo aunque el jugador esté escondido con todo cerrado.

### Cambios en la casa

`house.tscn` gana estos nodos:

```
House
  GroundRegion, UpperRegion, PatioRegion
  Geometry                      (procedural, sin cambios de lógica)
  Thresholds
    DoorSouth                   (door.tscn)
    DoorInner                   (door.tscn)
    WindowLower                 (window.tscn)
    WindowUpper                 (window.tscn)
    CurtainUpper                (curtain.tscn)
    RopeUpper                   (rope.tscn)
  Links
    DoorSouthLink               (NavigationLink3D, capa 1)
    DoorInnerLink               (NavigationLink3D, capa 1)
    WindowPatioLink             (NavigationLink3D, capa 1; ya existía)
    RopeLink                    (NavigationLink3D, capa 2, one-way)
  NavBlockers
    DoorSouthBlocker            (StaticBody3D, capa 8, grupos nav_ground + nav_upper + nav_patio)
    DoorInnerBlocker            (StaticBody3D, capa 8, grupos nav_ground + nav_upper)
    WindowPatioBlocker          (StaticBody3D, capa 8, grupos nav_ground + nav_upper + nav_patio)
  WellVolume                    (sin cambios)
  SiegePoints
    SiegeSouthDoor, SiegePatioA, SiegePatioB, SiegePatioC, SiegeNorth, SiegeEast
```

- La puerta sur ocupa el hueco existente de 1,2 × 2,2 m en la pared sur, en `(-7.0, 0, 1.85)`. Abre hacia afuera.
- La puerta interior ocupa el hueco de 1,2 m en la pared x = −5, en `(-5.0, 0, -1.4)`, rotada 90°. Abre hacia el salón.
- La ventana inferior ocupa el hueco existente de 1,2 × 1,2 m en la pared este, en `(-0.15, 0, -1.4)`, rotada 90°. La hoja abre hacia el patio.
- La ventana superior se abre cortando la pared este superior. La caja actual `_box(-0.15, 4.05, -3.0, 0.3, 3.9, 10.0, both)` se reemplaza por cuatro cajas que dejan el hueco `z ∈ [-2.0, -0.8]`, `y ∈ [3.9, 5.1]`:
  - debajo: `_box(-0.15, 3.0, -3.0, 0.3, 1.8, 10.0, both)`
  - arriba: `_box(-0.15, 5.55, -3.0, 0.3, 0.9, 10.0, both)`
  - izquierda: `_box(-0.15, 4.5, -5.0, 0.3, 1.2, 6.0, both)`
  - derecha: `_box(-0.15, 4.5, 0.6, 0.3, 1.2, 2.8, both)`
- La ventana superior queda en `(-0.15, 3.0, -1.4)`, rotada 90°, con cortinas del lado interior. La soga cuelga por fuera, desplazada ~1,2 m de la pared para no chocar con la hoja de la ventana inferior; el extremo inferior cae en el patio, fuera del pozo.
- `WindowPatioLink` conserva su id `window_patio`. Los ids nuevos son `door_south`, `door_inner` y `rope` (el `NavigationService` deriva el id del nombre del nodo).
- Los bloqueadores de navmesh miden ~0,1 m de espesor, 2,2 m de alto y el ancho del hueco + 0,2 m. Están centrados en el umbral y no tienen malla. Los tres van también en `nav_upper`: como `UpperRegion` vuelve a hornear los suelos de planta baja (las cajas de suelo están en `nav_ground` + `nav_upper`), sin incluirlos en `nav_upper` esa segunda capa de navmesh a nivel de suelo esquiva el bloqueador. Verificado en headless: con los bloqueadores en `nav_upper`, el espesor de 0,1 m alcanza y no hace falta engrosarlos.
- `House._nav_mesh()` cambia `geometry_collision_mask` de `2` a `2 | 8`.
- Los links de puertas/ventanas son bidireccionales, `enabled` según el estado inicial. El link de la soga es `bidirectional = false`, `navigation_layers = 2`, `enabled = true`.

### Navegación y arranque

- El orden de `_ready()` sigue siendo: los hijos de `House` (incluidos los bloqueadores y links) → `House._ready()` (geometría) → `NavigationService._ready()` (descubre y hornea). Los bloqueadores ya están en sus grupos cuando se hornea.
- `NavigationService._sync_map()` hornea cada región y emite `navigation_ready`; `main.gd` espera y luego llama a `horde.setup(clock)`. No cambia el contrato de arranque.
- Los links se descubren por nombre; no hace falta registrar a mano. `set_link_enabled` sigue siendo la API de debug/tests.
- `NavigationService.is_link_enabled_at(entry: Vector3, exit: Vector3, tolerance := 0.75) -> bool` recorre sus links registrados y devuelve true si alguno está `enabled` y sus extremos globales (transformados por el nodo) coinciden con `entry`/`exit` en cualquier orden dentro de la tolerancia. Hace falta porque `link_reached` entrega `link_entry_position`/`link_exit_position` pero no el RID del link.
- Un umbral cerrado deja el link deshabilitado y el bloqueador horneado; un umbral abierto habilita el link. No hay rebakes por abrir/cerrar.
- La soga no necesita bloqueador: la ventana superior no es un paso de zombies.

### HUD y prompts

- `hud.tscn` agrega `PromptLabel` debajo de la mira, centrado, oculto por defecto.
- `HUD.bind_interaction(sensor)` conecta `prompt_changed`; muestra `[E] <prompt>` o lo oculta si el prompt está vacío. `show_end()` oculta el prompt.
- El hint de controles agrega "E interact".
- Los textos son inglés y pasan por `tr()`; los docs siguen en español.

### Jugador

- `player.tscn` agrega `InteractionSensor` como hijo.
- `PlayerController`:
  - `_unhandled_input`: si `interact` se presiona y no está en traversal, llama a `interaction.target.interact(self)`.
  - `_physics_process`: si `_traversing`, retorna antes del movimiento/gravedad.
  - `start_rope_descent(top, bottom, duration)`: bloquea input, pone velocidad cero, hace un tween de 0,2 s al borde de la ventana y `duration - 0.2` hasta el patio. Durante el tween mantiene el `CollisionShape3D` activo en la capa 1 y pone `collision_mask = 0` para no chocar con la pared ni la ventana inferior: el jugador sigue siendo visible al raycast de percepción y atacable si un zombie está a alcance. Al terminar, restaura `collision_mask` (6), reactiva input y emite `traversal_finished`.
  - `is_traversing()` público.
  - Durante el descenso la cámara sigue libre; solo se bloquean movimiento, ataque, empuje e interacción.
- `PlayerCombat` consulta `is_traversing()` y no ataca/empuja durante el descenso; el cooldown sigue corriendo. Los métodos públicos `try_attack()`/`try_shove()` también lo comprueban.
- El sensor se desactiva durante el descenso para no mostrar prompts en el aire.

### Tests

**Unitarios**

- `test_interactable.gd`: prompt, `can_interact`, `interact` virtual.
- `test_door.gd`: estado inicial, prompt, link habilitado/deshabilitado, ángulo de la hoja, `starts_open`.
- `test_house_window.gd`: estado inicial, prompt, link, ángulo de la hoja, señal `state_changed`.
- `test_curtain.gd`: paneles, `VisionBlocker` habilitado/deshabilitado, prompt.
- `test_rope.gd`: prompt solo con ventana abierta; llama al descenso del jugador; no interactúa si el jugador ya está bajando.
- `test_interaction_sensor.gd`: target dentro de rango, pared que bloquea, fuera de rango, interacción desde ambas caras de puerta y ventana (sin oclusión por la hoja), prompt que cambia tras abrir/cerrar.
- `test_door.gd` / `test_house_window.gd`: incluyen asas y áreas en ambas caras.
- `test_navigation_service.gd`: `is_link_enabled_at` reconoce extremos en cualquier orden y dentro de la tolerancia, y devuelve false si el link está deshabilitado.
- `test_zombie_perception.gd`: rango, cono, línea de visión, cortina, memoria, `enabled = false`; un zombie que nunca vio al jugador nace en `SIEGE` y va a su ancla sin pasar por `SEARCH`.
- `test_player_traversal.gd`: descenso mueve al jugador, mantiene la forma en la capa 1 con `collision_mask = 0` y restaura la máscara 6 y el input al terminar, bloquea ataque y emite `traversal_finished`.

**Integración**

- `test_house_interactions.gd`: nodos de `Thresholds`, links y bloqueadores; estados iniciales; abrir/cerrar puerta y ventana; cortina; soga; ids de link.
- `test_zombie_stealth.gd`: el zombie ve al jugador, cierra la cortina y lo pierde, entra en `SEARCH`; al abrir la cortina lo re-adquiere; sin visión merodea el ancla; durante el descenso de soga el jugador sigue siendo visible en la capa 1.
- `test_zombie_thresholds.gd`: con la puerta/ventana cerrada el link está deshabilitado y el interior no es alcanzable; al abrir, el zombie cruza con `TRAVERSE`; un `SEARCH`/`SIEGE` también cruza un link habilitado y retoma su estado; si la puerta se cierra mientras el zombie se acerca pero antes de iniciar `TRAVERSE`, no cruza y recalcula su path.
- `test_house_scene.gd` (adaptado): cuenta de geometría, `Links/WindowPatioLink`, bloqueadores, `Thresholds`.
- `test_zombie_navigation.gd` (adaptado): los tests de pathing desactivan la percepción; el test de ventana abre la ventana antes de esperar el cruce.
- `test_main_scene.gd` (adaptado): HUD con `PromptLabel`, arranque con navegación y horda.

**Adaptaciones obligatorias**

- `test_window_link_shortens_the_route_from_the_patio`: con el bloqueador permanente, deshabilitar el link deja el interior inalcanzable desde el patio; se conserva la aserción de no alcanzable y se ajustan las longitudes.
- `test_zombie_crosses_the_window_link_into_the_house`: abre `WindowLower` antes de esperar el cruce.
- `test_house_builds_graybox_geometry_regions_and_marks`: la pared este superior pasa de 1 a 4 cajas; la cuenta de `Geometry` sube de 36 a 39 estáticos, mientras las mallas directas siguen en 10 (los escalones; las mallas de cada caja son hijas de su `StaticBody3D`). `WindowPatioLink` se busca en `Links/`.
- Tests de navegación/combate que asumen persecución permanente: desactivan la percepción del zombie (`perception_enabled = false`) para aislar su objeto. Los tests de stealth la dejan activa.
- No se borra, silencia ni relaja ninguna aserción; las que cambian se adaptan a las reglas nuevas.

## Riesgos y mitigaciones

- **Cruce de umbral con pausa visible.** El tween de 0,4 s y el hueco del ancho de la puerta/ventana deberían leer como un paso; el playtest lo decide. Mitigación: ajustar duración y ancho del bloqueador.
- **Stealth demasiado duro o demasiado blando.** Los números son explícitos y tuneables (14 m, 110°, 4 s de memoria, 3 s de búsqueda). El playtest ajusta pocos knobs por sesión.
- **La horda se congela si nunca ve al jugador.** Los puntos de asedio y el estado `SIEGE` mantienen la convergencia; si no hay marcadores, el ancla es el spawn.
- **La soga choca con la ventana inferior.** La soga se desplaza ~1,2 m de la pared; el playtest ajusta el offset.
- **Las asas son difíciles de apuntar.** Las áreas son de ~0,3 m y el prompt aparece al apuntar; el playtest ajusta tamaños.
- **La cortina no tapa exactamente el hueco.** El `VisionBlocker` cubre el hueco completo; el test de integración lo verifica.
- **Tests existentes frágiles por conteos y paths.** Se adaptan con los valores nuevos; no se eliminan.

## Decisiones tras la revisión

El builder check independiente del 2026-12-18 dejó cinco preguntas, todas cerradas:

1. **Puertas y ventanas se interactúan desde ambas caras.** Dos asas visibles y dos áreas de interacción por hoja, una por cara, que sobresalen de la hoja/sash para no quedar ocluidas por el raycast.
2. **`SEARCH` y `SIEGE` también cruzan links habilitados.** `_on_link_reached` acepta `CHASE`, `SEARCH` y `SIEGE`; al terminar el cruce se reevalúa o se retoma el estado.
3. **Carrera de link deshabilitado.** Antes de entrar en `TRAVERSE`, el zombie consulta `NavigationService.is_link_enabled_at(entry, exit)`; si el link se cerró mientras el path estaba fresco, no cruza y recalcula. Un cruce ya iniciado termina su tween.
4. **Zombie que nunca vio al jugador.** Nace en `SIEGE` y va directo a su ancla; `SEARCH` solo existe con `has_seen = true` y `last_seen_position` válido.
5. **Soga (decisión del desarrollador, 2026-12-19).** Durante el descenso el jugador queda visible y vulnerable: mantiene el `CollisionShape3D` en la capa 1 y usa `collision_mask = 0` durante el tween. No hay ventana de invulnerabilidad gratuita.

## Lo que queda al builder

- Tamaños/colores exactos de asas, paneles y soga; estilo del `PromptLabel`.
- Posiciones exactas de los seis `siege_point` (fuera del pozo, sobre navmesh) y el criterio de asignación (más cercano al spawn).
- Curvas y duraciones exactas de los tweens dentro de los rangos dados.
- Ajuste fino de FOV, rango, memoria, búsqueda y radio de asedio si el playtest lo pide.
- Dirección exacta de apertura de cada puerta/ventana y offset final de la soga.
- Setup exacto de las escenas de test y de los stubs de jugador/zombie.
- Si el bake deja un hueco más chico o más grande de lo previsto, ajustar el tamaño del bloqueador y el largo del link.

## Aprobación

Aprobado por el desarrollador el 2026-12-19. El enfoque A de las cuatro decisiones fue aprobado el 2026-12-18. El builder check del 2026-12-18 dejó cinco preguntas: cuatro se resolvieron como decisiones de diseño y la quinta (vulnerabilidad durante la soga) fue resuelta por el desarrollador el 2026-12-19 a favor de mantener al jugador visible y vulnerable. El plan del corte B se escribe contra este documento aprobado.
