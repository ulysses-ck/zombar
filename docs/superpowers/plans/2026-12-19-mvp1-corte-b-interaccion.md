# Plan de implementación — MVP-1 corte B "Interacción, stealth y soga"

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Convertir la casa del corte A en un refugio con decisiones tácticas: puertas, ventanas, cortinas y soga interactuables con `E` y prompt, links de navegación dinámicos, stealth mínimo con cono/LOS/memoria/búsqueda/asedio, y descenso de soga one-way visible y vulnerable.

**Architecture:** Una base `Interactable` (`Area3D` capa 16) con implementaciones `Door`, `HouseWindow`, `Curtain` y `Rope`; un `InteractionSensor` en el jugador lanza un rayo desde la cámara y alimenta prompt del HUD e input `E`. La casa gana bloqueadores de navmesh en capa 8 horneados para siempre, links dinámicos habilitados por las puertas/ventanas y puntos de asedio. El zombie añade `ZombiePerception` (raycast de visión contra capas 1/2/32), estados `SEARCH` y `SIEGE`, giro de cuerpo hacia movimiento/objetivo y rechazo de links deshabilitados antes de `TRAVERSE`. `PlayerController` ejecuta el descenso de soga con tween y bloquea movimiento/combate/interacción sin desactivar su capa física.

**Tech Stack:** Godot 4.8 stable, Forward+, GDScript tipado con tabs, GUT 9.7.1, gdformat/gdlint, `Area3D` + raycast físico, `NavigationServer3D`/`NavigationAgent3D`/`NavigationLink3D`, sin addons ni dependencias nuevas.

**Spec:** [`../specs/2026-12-18-mvp1-corte-b-interaccion-design.md`](../specs/2026-12-18-mvp1-corte-b-interaccion-design.md) · Capability map: [`../../../spec/capability-map.md`](../../../spec/capability-map.md) · ADR: [`../../decisions/0002-navigation-and-traversal.md`](../../decisions/0002-navigation-and-traversal.md)

## Global Constraints

- Godot 4.8 stable, Forward+, sin addons ni dependencias nuevas; no tocar `addons/`.
- GDScript tipado (sin declaraciones sin tipo), tabs, `snake_case`, `PascalCase` para clases; texto visible con `tr()` y clave en inglés; docs/planes en español.
- Capas: 1 jugador (`layer 1`, `mask 6`), 2 mundo, 3 zombies (`layer 4`, `mask 3`), 4 `nav_blocker` (8, solo bake, `mask 0`), 5 `interactable` (16, `mask 0`, `monitoring=false`, `monitorable=true`), 6 `vision_blocker` (32, `mask 0`). Ningún cuerpo físico del jugador/zombie colisiona con 8/16/32.
- Navmesh: `cell_size 0.2`, `cell_height 0.25`, `agent_radius 0.4`, `agent_height 2.0`, `agent_max_climb 0.25`, `agent_max_slope 45°`, fuente `STATIC_COLLIDERS` por grupos, y `geometry_collision_mask = 2 | 8` (mundo + bloqueador). Los bloqueadores van en `nav_ground`/`nav_upper`/`nav_patio` según la tabla; **los tres van también en `nav_upper`** aunque el diseño original no lo dijera (verificado en headless).
- Física del jugador: durante el descenso de soga conserva `collision_layer = 1` y `CollisionShape3D` activo; solo pone `collision_mask = 0`; al terminar restaura `6`. Los zombies siguen en `layer 4`, `mask 3`.
- Percepción: rango 14 m, cono horizontal total 110°, tolerancia vertical 3.5 m, memoria 4.0 s, búsqueda 3.0 s, intervalo de chequeo 0.2 s, `vision_mask = 1 | 2 | 32`. `enabled = false` reporta `can_see = true` sin actualizar memoria; el juego lo deja en `true`. La capa 32 es solo para el raycast de visión.
- Números de combate de MVP-0/MVP-2 intactos (daño, stamina, radios, cooldowns). La soga usa `duration = 1.4` por defecto; el tween tiene 0.2 s de aproximación al borde y `maxf(duration - 0.2, 0.01)` de descenso.
- No se borra, silencia ni relaja ningún test existente; se adaptan aserciones a las reglas nuevas. GUT 9.7.1 cuenta `push_error` como fallo salvo que el test lo afirme con `assert_push_error`.
- Gate por task: `./tools/check.sh` verde y un commit convencional con el mensaje indicado. Si `gdformat --check` falla: `.venv/bin/gdformat game tests`. Commitear los `.uid` que genere Godot.
- Rama: `feat/mvp1-corte-b-interaccion`. Un task por subagente/sesión; revisión de cada task antes de seguir. No implementar nada de este plan sin aprobación del desarrollador.

## Review Focus

- **Interacción desde la cara oculta o a través de una pared:** el rayo debe golpear el área de la cara visible antes que la hoja (capa 2) y una pared debe bloquear aunque el interactuable esté a <=2.5 m. Tests en Tasks 1 y 2.
- **Cierre de umbral con path fresco:** si el link se deshabilita mientras el zombie se acerca pero antes de `TRAVERSE`, no debe cruzar y debe recalcular; si ya está en `TRAVERSE`, termina su tween. Tests en Tasks 6 y 7.
- **Golpe en `WINDUP` sin visión:** cerrar cortina/puerta/ventana durante el windup debe hacer fallar el golpe (0 daño) y pasar a `RECOVER`. Test en Task 6.
- **Soga:** durante el descenso el jugador sigue en capa 1 con `collision_mask = 0`, el zombie lo ve y puede dañarlo; el jugador no ataca/empuja ni interactúa dos veces, pero el cooldown de combate sigue corriendo. Tests en Tasks 3 y 6.
- **Aislamiento de tests y fallback sin servicio:** con `perception.enabled = false`, `can_see` es `true` desde el primer tick y no se toca la memoria; sin `NavigationService` en el árbol el zombie asume link habilitado. Tests en Tasks 5, 6 y 7.

## Cómo ejecutar este plan

- Un task por sesión de trabajo. Cada task termina con `./tools/check.sh` verde y un commit.
- TDD: escribir el test que falla, verlo fallar, implementar, verlo pasar. Para un test aislado: `./tools/test.sh -gtest=res://tests/...` (el script hace `--import` previo). La suite completa puede superar 180 s; usar un timeout amplio.
- Antes de un test de física, esperar frames de física (`await wait_physics_frames(2)`); para links de navegación recién cambiados, esperar 3 frames de física.
- Los tests que usan zombies con percepción activa deben colocar un cuerpo real en grupo `player` (capa 1) o desactivar la percepción **antes** de `add_child` con `(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false`.
- Cada task deja el juego booteable; no se empieza el siguiente con `./tools/check.sh` en rojo.

## Orden y dependencias

```
rama (Task 0)
 └─ Task 1: capas + Interactable + sensor + HUD prompt + input E
     ├─ Task 2: Door + HouseWindow (+ tests de dos caras)
     │   └─ Task 3: Curtain + Rope + traversal del jugador + gating de combate
     │       ├─ Task 4: casa (Thresholds/Links/NavBlockers/UpperWindow/SiegePoints)
     │       └─ Task 5: ZombiePerception
     │           └─ Task 6: FSM SEARCH/SIEGE + Gaze + links multi-estado
     │               └─ Task 7: is_link_enabled_at + race de link + anchors de horda
     │                   └─ Task 8: gate final + playtest
```

---

## Estructura de archivos

**Crear:**

- `game/interaction/interactable.gd` — base `Area3D` interactuable.
- `game/interaction/interaction_sensor.gd` — rayo de cámara, target y prompt.
- `game/interaction/door.gd`, `game/interaction/door.tscn` — puerta de bisagra con link.
- `game/interaction/house_window.gd`, `game/interaction/window.tscn` — ventana de bisagra con link.
- `game/interaction/curtain.gd`, `game/interaction/curtain.tscn` — paneles + bloqueador de visión.
- `game/interaction/rope.gd`, `game/interaction/rope.tscn` — interactuable de soga.
- `game/zombies/zombie_perception.gd` — percepción del zombie.
- `tests/unit/test_interactable.gd`, `tests/unit/test_interaction_sensor.gd`.
- `tests/unit/test_door.gd`, `tests/unit/test_house_window.gd`.
- `tests/unit/test_curtain.gd`, `tests/unit/test_rope.gd`, `tests/unit/test_player_traversal.gd`.
- `tests/integration/test_house_interactions.gd`.
- `tests/unit/test_zombie_perception.gd`.
- `tests/integration/test_zombie_stealth.gd`, `tests/integration/test_zombie_thresholds.gd`.
- `docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md`.

**Modificar:**

- `project.godot` — `[layer_names]`.
- `game/player/player.tscn`, `game/player/player_controller.gd`, `game/combat/player_combat.gd`.
- `game/ui/hud.gd`, `game/ui/hud.tscn`, `game/main.gd`.
- `game/levels/house.gd`, `game/levels/house.tscn`.
- `game/zombies/zombie.tscn`, `game/zombies/zombie.gd`, `game/zombies/horde_director.gd`.
- `game/navigation/navigation_service.gd`.
- `tests/unit/test_project_setup.gd`, `tests/unit/test_navigation_service.gd`.
- `tests/integration/test_main_scene.gd`, `test_house_scene.gd`, `test_zombie_navigation.gd`, `test_zombie_scene.gd`, `test_combat_scene.gd`, `test_horde_director.gd`.

---

## Geometría y valores verificados

### Thresholds (hijos de `House/Thresholds`)

| Nodo | Escena | Posición | Rot. Y | Enlaces / estado inicial |
|---|---|---|---|---|
| `DoorSouth` | `door.tscn` | `(-7, 0, 1.85)` | `0` | `link_path = ../../Links/DoorSouthLink`, `starts_open = false` |
| `DoorInner` | `door.tscn` | `(-5, 0, -1.4)` | `-PI/2` | `link_path = ../../Links/DoorInnerLink`, `starts_open = true` |
| `WindowLower` | `window.tscn` | `(-0.15, 0, -1.4)` | `+PI/2` | `link_path = ../../Links/WindowPatioLink`, `starts_open = false` |
| `WindowUpper` | `window.tscn` | `(-0.15, 3.0, -1.4)` | `+PI/2` | sin link, `starts_open = false` |
| `CurtainUpper` | `curtain.tscn` | `(-0.38, 4.5, -1.4)` | `+PI/2` | `starts_closed = false` |
| `RopeUpper` | `rope.tscn` | `(1.2, 3.0, -1.4)` | `0` | `window_path = ../WindowUpper`; `Top` local `(0,0,0)`, `Bottom` local `(0,-2.9,0)`, `duration = 1.4` |

Convención de giro: el nodo raíz está en el centro inferior del hueco; `Pivot` está en la bisagra local `(-width/2, sill, 0)`; hoja/sash se extiende en `+X` local; al abrir, `Pivot.rotation.y = -deg_to_rad(open_angle_deg)` gira hacia `+Z` local.

- `DoorSouth` rota 0 y abre hacia `+Z` (exterior).
- `DoorInner` rota `-PI/2`: `+Z` local = `-X` mundial (salón); abre al salón.
- `WindowLower` y `WindowUpper` rotan `+PI/2`: `+Z` local = `+X` mundial (patio); abren al patio.

### Links (hijos de `House/Links`)

| Nodo | Id derivado | Posición local | `start_position` | `end_position` | `bidirectional` | `navigation_layers` | `enabled` inicial |
|---|---|---|---|---|---|---|---|
| `DoorSouthLink` | `door_south` | `(-7, 0.1, 1.85)` | `(0, 0, 1)` | `(0, 0, -1)` | `true` | `1` | `false` |
| `DoorInnerLink` | `door_inner` | `(-5, 0.1, -1.4)` | `(1, 0, 0)` | `(-1, 0, 0)` | `true` | `1` | `true` |
| `WindowPatioLink` | `window_patio` | `(0, 0.1, -1.4)` | `(1, 0, 0)` | `(-1, 0, 0)` | `true` | `1` | `false` |
| `RopeLink` | `rope` | `(1.2, 3.0, -1.4)` | `(0, 0, 0)` | `(0, -2.9, 0)` | `false` | `2` | `true` |

`WindowPatioLink` se mueve de la raíz de `House` a `House/Links/WindowPatioLink`; actualizar toda referencia de test a `Links/WindowPatioLink`.

### NavBlockers (hijos de `House/NavBlockers`)

| Nodo | Posición | Tamaño de caja | Grupos |
|---|---|---|---|
| `DoorSouthBlocker` | `(-7, 1.1, 1.85)` | `(1.4, 2.2, 0.1)` | `nav_ground`, `nav_upper`, `nav_patio` |
| `DoorInnerBlocker` | `(-5, 1.1, -1.4)` | `(0.1, 2.2, 1.4)` | `nav_ground`, `nav_upper` |
| `WindowPatioBlocker` | `(-0.15, 1.1, -1.4)` | `(0.1, 2.2, 1.4)` | `nav_ground`, `nav_upper`, `nav_patio` |

Los tres: `StaticBody3D`, `collision_layer = 8`, `collision_mask = 0`, sin malla, con un `CollisionShape3D`/`BoxShape3D`.

### SiegePoints (hijos de `House/SiegePoints`)

Todos `Marker3D` en grupo `siege_point`, `y = 0`:

| Nodo | Posición |
|---|---|
| `SiegeSouthDoor` | `(-7, 0, 3.6)` |
| `SiegePatioA` | `(3, 0, -6)` |
| `SiegePatioB` | `(12, 0, 5)` |
| `SiegePatioC` | `(3.5, 0, -2.5)` |
| `SiegeNorth` | `(-7, 0, -9.5)` |
| `SiegeEast` | `(13, 0, -2.5)` |

`SiegePatioC` usa `x = 3.5` (verificado sobre navmesh y alcanzable; `(2.5, 0, -2.5)` queda a 0.67 m del navmesh).

### Pared este superior y conteos

En `house.gd`, reemplazar `_box(Vector3(-0.15, 4.05, -3.0), Vector3(0.3, 3.9, 10.0), both)` por exactamente cuatro cajas `both` (dejan el hueco `z ∈ [-2.0, -0.8]`, `y ∈ [3.9, 5.1]`):

- `_box(Vector3(-0.15, 3.0, -3.0), Vector3(0.3, 1.8, 10.0), both)`
- `_box(Vector3(-0.15, 5.55, -3.0), Vector3(0.3, 0.9, 10.0), both)`
- `_box(Vector3(-0.15, 4.5, -5.0), Vector3(0.3, 1.2, 6.0), both)`
- `_box(Vector3(-0.15, 4.5, 0.6), Vector3(0.3, 1.2, 2.8), both)`

Resultado verificado: `Geometry` tiene **39 `StaticBody3D`** y **10 `MeshInstance3D` directos** (los 10 escalones). `House._nav_mesh()` usa `mesh.geometry_collision_mask = 2 | 8`.

### Paths verificados (proto headless, con bloqueadores y `mask 2 | 8`)

- Ventana inferior cerrada: path de 2.6 m que termina en `x ≈ 0.4` (inalcanzable, distancia plana al destino ≈ 2.4 m). Abierta: 5.0 m, alcanzable.
- Puerta sur cerrada: 1.6 m, termina en `z ≈ 2.4` (inalcanzable). Abierta: 4.0 m, alcanzable.
- Puerta interior cerrada: este→oeste 2.4 m termina en `x ≈ -4.4` (inalcanzable); oeste→este 20.9 m termina en `y ≈ 3.5` (inalcanzable). Abierta: 5.0 m.
- Planta baja→planta alta: 21.58 m; salida del pozo: 4.34 m; patio 0→5 con `RebakePiece`: 4.6 m; todas las rutas de spawn válidas.

### Decisiones de implementación verificadas (desviaciones al diseño)

1. **Formas de interacción hijas directas del `Area3D` raíz.** En Godot una `CollisionShape3D` solo aporta forma a su padre directo; anidarla bajo `Pivot` la deja sin física. `InteractionFront`/`InteractionBack` cuelgan del nodo raíz y se sincronizan en `_physics_process` con `pivot.transform * Transform3D(Basis(), offset)`. (El diseño ya está corregido en este punto.)
2. **Bloqueadores en `nav_upper`.** `UpperRegion` rehornea los suelos de planta baja; sin incluir los bloqueadores en `nav_upper`, la capa superior esquiva el bloqueador. Por eso los tres bloqueadores incluyen `nav_upper`.
3. **Bloqueadores en `nav_patio` para puerta sur y ventana inferior.** El patio comparte los umbrales con el navmesh exterior; los bloqueadores deben bloquear también desde el patio.
4. **`ZombiePerception.can_see` es propiedad calculada.** `enabled = false` debe devolver `true` desde el primer tick, aunque el nodo hijo todavía no haya ejecutado `_physics_process`; por eso se guarda `_can_see` y el getter devuelve `true` si `not enabled`.
5. **Ancla de asedio perezosa.** `HordeDirector._spawn_zombie` hace `add_child(zombie)` antes de `zombie.global_position = ...`; si no se llamó `set_siege_anchor`, el zombie toma su posición actual como ancla en el primer tick de física, no en `_ready`.
6. **`Rope` usa duck typing controlado** (`has_method` + `call`) para `is_traversing()` y `start_rope_descent()`, de modo que los tests unitarios puedan usar un jugador stub sin cargar la escena completa; en juego llama al `PlayerController` real.
7. **Medida del sensor:** la distancia `max_distance = 2.5` se mide desde el pecho del jugador (`global_position + Vector3.UP * 1.1`) al punto de impacto del rayo; el target solo existe si `can_interact()` es true.

---

## Task 0 — Rama y línea base

**Archivos:** ninguno.

**Interfaces:**

- Consume: `main` en `6205aee`.
- Produce: rama `feat/mvp1-corte-b-interaccion`.

- [ ] **Paso 1 — crear la rama desde `main`**

```bash
git switch main
git switch -c feat/mvp1-corte-b-interaccion
```

- [ ] **Paso 2 — correr la línea base**

```bash
./tools/check.sh
```

Esperado: 19 scripts de test, 89 tests, 89 pasando, 0 fallos. La suite completa puede tardar más de 180 s; usar timeout amplio. Si algo falla, detenerse y arreglarlo antes de tocar código.

- [ ] **Paso 3 — confirmar el punto de partida**

```bash
git log --oneline -1
```

Esperado: `6205aee docs: approve MVP-1 slice B design`. Sin commit en este task.

---

## Task 1 — Capas, `Interactable`, `InteractionSensor`, prompt del HUD e input `E`

**Archivos:**

- Crear: `game/interaction/interactable.gd`
- Crear: `game/interaction/interaction_sensor.gd`
- Crear: `tests/unit/test_interactable.gd`
- Crear: `tests/unit/test_interaction_sensor.gd`
- Modificar: `project.godot`
- Modificar: `game/player/player.tscn`, `game/player/player_controller.gd`
- Modificar: `game/ui/hud.tscn`, `game/ui/hud.gd`, `game/main.gd`
- Modificar: `tests/unit/test_project_setup.gd`, `tests/integration/test_main_scene.gd`

**Interfaces:**

- Consume: `PlayerScene`, `HUD`, `MainScene`, acción `interact` ya existente en `project.godot` (tecla física E).
- Produce:
  - `class_name Interactable extends Area3D`, señal `state_changed`, `@export var prompt_key: String`, `get_prompt() -> String`, `can_interact(player: Node3D) -> bool`, `interact(player: Node3D) -> void` (base `push_error("Interactable.interact() must be overridden")`).
  - `class_name InteractionSensor extends Node3D`, señales `target_changed(target: Interactable)` y `prompt_changed(prompt: String)`; exports `max_distance = 2.5`, `ray_length = 6.5`, `ray_mask = 2 | 16`, `camera_path = ^"../CameraRig/PitchPivot/SpringArm3D/Camera3D"`, `enabled = true` (setter); vars públicas `target: Interactable`, `prompt: String`; variable `const CHEST_HEIGHT := 1.1`.
  - `HUD.bind_interaction(sensor: InteractionSensor) -> void`, nodo `HUD/Root/PromptLabel` (Label oculto por defecto).
  - `Player/InteractionSensor` en `player.tscn`; `_unhandled_input` del jugador llama `interaction.target.interact(self)` al pulsar `interact`.
  - `main.gd` llama `hud.bind_interaction(player.get_node("InteractionSensor"))`.
  - `ProjectSettings` `layer_names/3d_physics/layer_{1..6}` = `player`, `world`, `zombies`, `nav_blocker`, `interactable`, `vision_blocker`.

- [ ] **Paso 1 — escribir los tests que fallan**

Crear `tests/unit/test_interactable.gd`:

```gdscript
extends GutTest

func test_base_defaults_prompt_and_can_interact() -> void:
	var interactable := Interactable.new()
	assert_eq(interactable.collision_layer, 16)
	assert_eq(interactable.collision_mask, 0)
	assert_false(interactable.monitoring)
	assert_true(interactable.monitorable)
	assert_true(interactable.can_interact(null))
	interactable.prompt_key = "Open door"
	assert_eq(interactable.get_prompt(), "Open door")
	interactable.free()


func test_base_interact_requires_override() -> void:
	var interactable := Interactable.new()
	assert_push_error("must be overridden")
	interactable.interact(null)
	interactable.free()
```

Crear `tests/unit/test_interaction_sensor.gd` con este setup y tests:

```gdscript
extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")

class TestInteractable extends Interactable:
	var prompt := "Use"
	var usable := true
	var interact_count := 0
	var last_player: Node3D

	func get_prompt() -> String:
		return tr(prompt)

	func can_interact(_player: Node3D) -> bool:
		return usable

	func interact(player: Node3D) -> void:
		interact_count += 1
		last_player = player

var _root: Node3D
var _player: CharacterBody3D
var _camera: Camera3D
var _sensor: InteractionSensor

func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.collision_layer = 1
	_player.collision_mask = 0
	_root.add_child(_player)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = Vector3(0, 1.2, 0)
	_player.add_child(_camera)
	_sensor = InteractionSensor.new()
	_sensor.camera_path = ^"../Camera"
	_player.add_child(_sensor)

func _make_target(at: Vector3, prompt := "Use") -> TestInteractable:
	var area := TestInteractable.new()
	area.prompt = prompt
	area.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	shape.shape = box
	area.add_child(shape)
	_root.add_child(area)
	return area

func _make_wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)

func _interact_key() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	return event
```

Tests:

- `test_acquires_target_in_range_and_emits_signals`: `watch_signals(_sensor)`; `var target := _make_target(Vector3(0, 1.2, -2.0))`; `await wait_physics_frames(2)`; `assert_eq(_sensor.target, target)`; `assert_eq(_sensor.prompt, "Use")`; `assert_signal_emitted_with_parameters(_sensor, "target_changed", [target])`; `assert_signal_emitted_with_parameters(_sensor, "prompt_changed", ["Use"])`.
- `test_wall_blocks_target`: `_make_wall(Vector3(0, 1.2, -1.0), Vector3(1.0, 1.0, 0.2))`; `_make_target(Vector3(0, 1.2, -2.0))`; `await wait_physics_frames(2)`; `assert_null(_sensor.target)`; `assert_eq(_sensor.prompt, "")`.
- `test_out_of_range_target_is_ignored`: `_make_target(Vector3(0, 1.2, -4.0))`; `await wait_physics_frames(2)`; `assert_null(_sensor.target)`; `assert_eq(_sensor.prompt, "")`. (Ray length 6.5 alcanza, pero el pecho está a >2.5 m del impacto.)
- `test_target_requires_can_interact_true`: `var target := _make_target(Vector3(0, 1.2, -2.0))`; `target.usable = false`; `await wait_physics_frames(2)`; `assert_null(_sensor.target)`; `target.usable = true`; `await wait_physics_frames(2)`; `assert_eq(_sensor.target, target)`.
- `test_prompt_changes_only_when_text_differs`: crear target, `await wait_physics_frames(2)`; `watch_signals(_sensor)`; `target.prompt = "Close"`; `await wait_physics_frames(2)`; `assert_eq(_sensor.prompt, "Close")`; `assert_signal_emit_count(_sensor, "prompt_changed", 1)`; `assert_signal_emit_count(_sensor, "target_changed", 0)`.
- `test_disabled_sensor_clears_target_and_prompt`: crear target, `await wait_physics_frames(2)`; `assert_eq(_sensor.target, target)`; `watch_signals(_sensor)`; `_sensor.enabled = false`; `assert_null(_sensor.target)`; `assert_eq(_sensor.prompt, "")`; `assert_signal_emitted_with_parameters(_sensor, "target_changed", [null])`; `await wait_physics_frames(2)`; `assert_signal_emit_count(_sensor, "prompt_changed", 1)`; `_sensor.enabled = true`; `await wait_physics_frames(2)`; `assert_eq(_sensor.target, target)`.
- `test_interact_action_calls_target_interact`: crear un `StaticBody3D` piso capa 2 en `(0, -0.5, 0)` tamaño `(20, 1, 20)`; instanciar `PlayerScene` en `(0, 0, 0)` bajo `_root`; crear target en `_root` en `(0, 1.6, -2.0)`; `await wait_physics_frames(3)`; `var player := ...`; `var sensor := player.get_node("InteractionSensor") as InteractionSensor`; `assert_eq(sensor.target, target)`; `player._unhandled_input(_interact_key())`; `assert_eq(target.interact_count, 1)`; `assert_eq(target.last_player, player)`.

En `tests/unit/test_project_setup.gd` agregar:

```gdscript
func test_interact_action_uses_e() -> void:
	assert_true(InputMap.has_action("interact"))
	var events := InputMap.action_get_events("interact")
	assert_eq(events.size(), 1)
	var key := events[0] as InputEventKey
	assert_not_null(key)
	assert_eq(key.physical_keycode, KEY_E)


func test_layer_names_describe_gameplay_layers() -> void:
	var expected: Array[String] = [
		"player", "world", "zombies", "nav_blocker", "interactable", "vision_blocker"
	]
	for i in 6:
		assert_eq(
			ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % (i + 1)),
			expected[i]
		)
```

En `tests/integration/test_main_scene.gd` agregar:

```gdscript
func test_main_wires_interaction_prompt_to_hud() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	var sensor := main.get_node("Player/InteractionSensor") as InteractionSensor
	var label := main.get_node("HUD/Root/PromptLabel") as Label
	assert_false(label.visible)
	sensor.prompt_changed.emit("Open door")
	assert_true(label.visible)
	assert_eq(label.text, "[E] Open door")
	sensor.prompt_changed.emit("")
	assert_false(label.visible)
```

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_interactable.gd
./tools/test.sh -gtest=res://tests/unit/test_interaction_sensor.gd
./tools/test.sh -gtest=res://tests/unit/test_project_setup.gd
```

Esperado: fallos por `Interactable`/`InteractionSensor` inexistentes o capas sin nombre.

- [ ] **Paso 3 — implementar capas, base, sensor y jugador**

En `project.godot` agregar la sección:

```ini
[layer_names]

3d_physics/layer_1="player"
3d_physics/layer_2="world"
3d_physics/layer_3="zombies"
3d_physics/layer_4="nav_blocker"
3d_physics/layer_5="interactable"
3d_physics/layer_6="vision_blocker"
```

Crear `game/interaction/interactable.gd`:

```gdscript
class_name Interactable
extends Area3D

signal state_changed

@export var prompt_key: String = ""


func _init() -> void:
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt() -> String:
	return tr(prompt_key)


func can_interact(_player: Node3D) -> bool:
	return true


func interact(_player: Node3D) -> void:
	push_error("Interactable.interact() must be overridden")
```

Crear `game/interaction/interaction_sensor.gd` con la interfaz de arriba y este comportamiento:

- `_ready()` resuelve `_player := get_parent() as Node3D` y `_camera := get_node_or_null(camera_path) as Camera3D`.
- `_physics_process`: si `not enabled`, `_apply_target(null)` y retornar; si no, `_update_target()`.
- `_find_target()`: rayo `PhysicsRayQueryParameters3D.create(from, to, ray_mask, exclude)` desde `_camera.global_position` hacia `-_camera.global_transform.basis.z * ray_length`, con `collide_with_areas = true`, `collide_with_bodies = true`; excluye el RID de `_player` si es `CollisionObject3D`; usa `get_world_3d().direct_space_state.intersect_ray(query)`.
- Es target solo si el primer impacto es `Interactable`, `chest.distance_to(hit.position) <= max_distance` (chest = `_player.global_position + Vector3.UP * CHEST_HEIGHT`) y `interactable.can_interact(_player)` es true.
- `_apply_target(new_target)`: si cambia, asigna `target`, emite `target_changed(target)`; si el nuevo es null y `prompt != ""`, limpia `prompt` y emite `prompt_changed("")`.
- `_update_target()`: calcula target, llama `_apply_target`, calcula `found_prompt = target.get_prompt() if target != null else ""`, y emite `prompt_changed` solo si cambió respecto a `prompt`.
- Setter de `enabled`: si cambia a false, llama `_apply_target(null)` inmediatamente (dispara `prompt_changed("")` si hacía falta).

En `game/player/player.tscn`: agregar `ext_resource` id `"5"` para `res://game/interaction/interaction_sensor.gd`, subir `load_steps` a `11` y añadir:

```
[node name="InteractionSensor" type="Node3D" parent="."]
script = ExtResource("5")
```

En `game/player/player_controller.gd`: añadir `@onready var interaction: InteractionSensor = $InteractionSensor` y en `_unhandled_input`, después de la rama de `pause`:

```gdscript
	if event.is_action_pressed("interact") and interaction.target != null:
		interaction.target.interact(self)
```

- [ ] **Paso 4 — implementar prompt del HUD y wiring de `main.gd`**

En `game/ui/hud.tscn`, bajo `Root`, agregar `PromptLabel` (Label) centrado debajo de la mira: `anchors_preset = 8`, `anchor_left/top/right/bottom = 0.5`, `offset_left = -180`, `offset_top = 18`, `offset_right = 180`, `offset_bottom = 46`, `grow_horizontal = 2`, `grow_vertical = 2`, `mouse_filter = 2`, `horizontal_alignment = 1`, `visible = false`.

En `game/ui/hud.gd`:

- `@onready var prompt_label: Label = $Root/PromptLabel`.
- `_ready`: `prompt_label.visible = false`; actualizar hint de controles a `"WASD move · Shift sprint · Left click attack · Right click shove · C camera · E interact"` (dentro de `tr()`).
- `func bind_interaction(sensor: InteractionSensor) -> void`: conecta `sensor.prompt_changed` a `_on_prompt_changed`.
- `_on_prompt_changed(prompt: String)`: si `prompt.is_empty()` oculta `prompt_label` (y limpia texto); si no, `prompt_label.text = "[E] %s" % prompt` y `visible = true`.
- `show_end`: `prompt_label.visible = false`.

En `game/main.gd`, dentro de `_ready` antes del `await navigation.wait_until_ready()`:

```gdscript
	var sensor := player.get_node("InteractionSensor") as InteractionSensor
	hud.bind_interaction(sensor)
```

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_interactable.gd
./tools/test.sh -gtest=res://tests/unit/test_interaction_sensor.gd
./tools/test.sh -gtest=res://tests/unit/test_project_setup.gd
./tools/test.sh -gtest=res://tests/integration/test_main_scene.gd
```

Esperado: 0 fallos en los cuatro archivos.

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add project.godot game/interaction/interactable.gd game/interaction/interaction_sensor.gd game/interaction/interactable.gd.uid game/interaction/interaction_sensor.gd.uid game/player/player.tscn game/player/player_controller.gd game/ui/hud.tscn game/ui/hud.gd game/main.gd tests/unit/test_interactable.gd tests/unit/test_interaction_sensor.gd tests/unit/test_project_setup.gd tests/integration/test_main_scene.gd
git commit -m "feat: add interactable base, interaction sensor and HUD prompt"
```

---

## Task 2 — `Door` y `HouseWindow` con interacción desde ambas caras

**Archivos:**

- Crear: `game/interaction/door.gd`, `game/interaction/door.tscn`
- Crear: `game/interaction/house_window.gd`, `game/interaction/window.tscn`
- Crear: `tests/unit/test_door.gd`, `tests/unit/test_house_window.gd`
- Modificar: `tests/unit/test_interaction_sensor.gd` (agregar 4 tests al final)

**Interfaces:**

- Consume: `Interactable`, `InteractionSensor`, `NavigationLink3D`.
- Produce:
  - `class_name Door extends Interactable`; exports `link_path: NodePath = ^""`, `width: float = 1.2`, `height: float = 2.2`, `open_angle_deg: float = 90.0`, `swing_duration: float = 0.25`, `starts_open: bool = false`; var `is_open: bool = false`; nodos `Pivot`, `Pivot/Leaf` (`AnimatableBody3D` capa 2), `Pivot/HandleFront`, `Pivot/HandleBack`, `InteractionFront`, `InteractionBack` (hijas directas del `Area3D` raíz); métodos `get_prompt() -> String`, `interact(player: Node3D) -> void`, `toggle() -> void`.
  - `class_name HouseWindow extends Interactable`; exports `link_path: NodePath = ^""`, `width: float = 1.2`, `height: float = 1.2`, `sill: float = 0.9`, `open_angle_deg: float = 60.0`, `swing_duration: float = 0.3`, `starts_open: bool = false`; var `is_open: bool = false`; nodos `Pivot`, `Pivot/Sash` (`AnimatableBody3D` capa 2), `Pivot/HandleFront`, `Pivot/HandleBack`, `InteractionFront`, `InteractionBack`; métodos `get_prompt()`, `interact(player)`, `toggle()`.
  - Ambos resuelven el link en `_ready()` solo si `not link_path.is_empty()`; al abrir/cerrar habilitan/deshabilitan `link.enabled = is_open` **al inicio** del toggle y emiten `state_changed`.

- [ ] **Paso 1 — escribir los tests que fallan**

Crear `tests/unit/test_door.gd`:

- Setup: `before_each` crea `_root: Node3D` autofree con hijos `Thresholds` y `Links`; `_spawn_door(starts_open := false) -> Door` crea `NavigationLink3D` llamado `DoorSouthLink` bajo `Links`, instancia `door.tscn` con `link_path = ^"../../Links/DoorSouthLink"` y `starts_open`, lo agrega bajo `Thresholds` y lo devuelve.
- `test_initial_state_prompt_link_and_pivot`: puerta cerrada: `is_open` false, `get_prompt() == "Open door"`, `_link.enabled` false, `pivot.rotation.y` ≈ 0, `Pivot/Leaf` es `AnimatableBody3D` con `collision_layer == 2` y `collision_mask == 0`.
- `test_starts_open_enables_link_and_rotates_pivot`: `starts_open = true` antes de `add_child`: `is_open` true, `get_prompt() == "Close door"`, link enabled true, `pivot.rotation.y` ≈ `-deg_to_rad(90.0)` (±0.001).
- `test_toggle_animates_link_prompt_signal_and_shapes`: cerrada; `door.swing_duration = 0.05`; `watch_signals(door)`; `door.interact(null)`; inmediato: `is_open` true, link enabled true, `get_prompt() == "Close door"`, `state_changed` emitida 1 vez; tras `await wait_seconds(0.12)` y `await wait_physics_frames(1)`: `pivot.rotation.y` ≈ `-deg_to_rad(90.0)` (±0.02); `InteractionFront` (local a la raíz, sincronizada) tiene `position.z > 0.9` (acompañó el giro: offset local `(1.05, 1.1, 0.19)` rotado -90° queda en `x ≈ -0.79, z ≈ 1.05`); `door.interact(null)` de nuevo: inmediato link false, prompt `"Open door"`, señal 2; tras esperar, `pivot.rotation.y` ≈ 0 y `InteractionFront.position.z ≈ 0.19`.
- `test_handles_and_shapes_protrude_from_both_faces`: `HandleFront`/`HandleBack` existen como `MeshInstance3D`, con `position.z > 0.05` y `< -0.05` (offsets `±0.10` en `Pivot`); `InteractionFront`/`InteractionBack` son hijas directas de `door` (`get_parent() == door`), con `BoxShape3D` de tamaño `(0.32, 0.32, 0.28)` y centros en `z = ±0.19` (protrusión más allá de la hoja de espesor 0.1, cara en `±0.05`); el `BoxShape3D` de la hoja mide `(1.2, 2.2, 0.1)`.

Crear `tests/unit/test_house_window.gd` con el mismo patrón (`WindowLink` o nombre `WindowPatioLink` bajo `Links`; `window.tscn`), 4 tests:

- `test_initial_state_prompt_link_and_pivot`: cerrada: `is_open` false, prompt `"Open window"`, link false, `pivot.rotation.y` ≈ 0, `Pivot/Sash` `AnimatableBody3D` capa 2 `mask 0`, `Pivot.position ≈ Vector3(-0.6, 0.9, 0)`.
- `test_starts_open_enables_link_and_rotates_pivot`: `starts_open = true`: prompt `"Close window"`, link true, `pivot.rotation.y` ≈ `-deg_to_rad(60.0)` (±0.001).
- `test_toggle_animates_link_prompt_signal_and_shapes`: `swing_duration = 0.05`; `interact(null)`: inmediato link true, prompt `"Close window"`, `state_changed` 1; tras esperar + `wait_physics_frames(1)`: `pivot.rotation.y` ≈ `-deg_to_rad(60.0)` (±0.02), `InteractionFront.position.z > 0.8` (el área gira con el sash); cerrar: link false, prompt `"Open window"`, señal 2, rotación ≈ 0 y shape vuelve a `z ≈ 0.15`.
- `test_handles_and_shapes_protrude_from_both_faces`: `HandleFront`/`HandleBack` existen con `position.z = ±0.08`; `InteractionFront/Back` hijas directas de `window`, `BoxShape3D` `(0.32, 0.32, 0.24)` con centros `z = ±0.15` (sash de espesor 0.06, caras en `±0.03`); caja del sash `(1.2, 1.2, 0.06)` y offset local `Pivot/Sash.position ≈ (0.6, 0.6, 0)`.

Al final de `tests/unit/test_interaction_sensor.gd` agregar 4 tests con un helper que apunte el rig existente a una cara:

```gdscript
func _aim_at(face_position: Vector3, outward: Vector3) -> void:
	var out := outward.normalized()
	_player.global_position = face_position + out - Vector3(0, CHEST_HEIGHT, 0)
	_camera.global_position = face_position + out * 0.8
	_camera.look_at(face_position, Vector3.UP)
```

- `test_door_is_interactable_from_both_faces`: instanciar `door.tscn` con `swing_duration = 0.01` bajo `_root`; para cada cara (`InteractionFront` con `outward = pivot.global_transform.basis.z`, `InteractionBack` con `-basis.z`): `_aim_at(shape.global_position, outward)`, `await wait_physics_frames(2)`, `assert_eq(_sensor.target, door)`. La hoja en capa 2 no debe ocluir el área en capa 16.
- `test_window_is_interactable_from_both_faces`: igual con `window.tscn`; ambas caras adquieren `sensor.target == window`.
- `test_door_prompt_changes_after_toggling`: apuntar a la cara frontal cerrada → `await wait_physics_frames(2)` → `assert_eq(_sensor.prompt, "Open door")`; `door.interact(null)`; `await wait_seconds(0.05)` + `await wait_physics_frames(2)`; re-apuntar a `InteractionFront` abierta con outward actual del pivote → `assert_eq(_sensor.target, door)` y `assert_eq(_sensor.prompt, "Close door")`; cerrar, re-apuntar y confirmar `"Open door"`.
- `test_window_prompt_changes_after_toggling`: mismo flujo con `"Open window"` / `"Close window"`.

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_door.gd
./tools/test.sh -gtest=res://tests/unit/test_house_window.gd
```

- [ ] **Paso 3 — crear escenas y scripts**

`door.tscn` (raíz `Door`, `Area3D`, `script = door.gd`, `collision_layer = 16`, `collision_mask = 0`, `monitoring = false`, `monitorable = true`):

- `Pivot` (`Node3D`), `position = Vector3(-0.6, 0, 0)`.
- `Pivot/Leaf` (`AnimatableBody3D`), `position = Vector3(0.6, 1.1, 0)`, `collision_layer = 2`, `collision_mask = 0`; hijos `CollisionShape3D` con `BoxShape3D` `(1.2, 2.2, 0.1)` y `MeshInstance3D` con `BoxMesh` `(1.2, 2.2, 0.1)` y material marrón graybox (`albedo_color` ~`Color(0.45, 0.3, 0.2)`, `roughness = 0.9`).
- `Pivot/HandleFront` y `Pivot/HandleBack` (`MeshInstance3D`), `BoxMesh` `(0.18, 0.06, 0.10)`, posiciones `(1.05, 1.1, 0.10)` y `(1.05, 1.1, -0.10)`, material oscuro.
- `InteractionFront` y `InteractionBack` (`CollisionShape3D`, hijas directas de `Door`), `BoxShape3D` `(0.32, 0.32, 0.28)`, transforms iniciales correspondientes a `Pivot * offset` con offsets `(1.05, 1.1, 0.19)` y `(1.05, 1.1, -0.19)`.

`window.tscn` (raíz `HouseWindow`, `Area3D`, `script = house_window.gd`, capa 16, mask 0, monitoring false, monitorable true):

- `Pivot` (`Node3D`), `position = Vector3(-0.6, 0.9, 0)`.
- `Pivot/Sash` (`AnimatableBody3D`), `position = Vector3(0.6, 0.6, 0)`, `collision_layer = 2`, `collision_mask = 0`; hijos `CollisionShape3D` con `BoxShape3D` `(1.2, 1.2, 0.06)` y `MeshInstance3D` con `BoxMesh` `(1.2, 1.2, 0.06)` (material azulado grisáceo graybox, p. ej. `Color(0.4, 0.55, 0.65)`).
- `Pivot/HandleFront` y `Pivot/HandleBack` (`MeshInstance3D`), `BoxMesh` `(0.18, 0.06, 0.08)`, posiciones `(1.05, 0.6, 0.08)` y `(1.05, 0.6, -0.08)`.
- `InteractionFront` y `InteractionBack` (`CollisionShape3D`, hijas directas de `HouseWindow`), `BoxShape3D` `(0.32, 0.32, 0.24)`, offsets desde `Pivot`: `(1.05, 0.6, 0.15)` y `(1.05, 0.6, -0.15)`.

`door.gd`:

```gdscript
class_name Door
extends Interactable

@export var link_path: NodePath = ^""
@export var width: float = 1.2
@export var height: float = 2.2
@export var open_angle_deg: float = 90.0
@export var swing_duration: float = 0.25
@export var starts_open: bool = false

var is_open: bool = false

var _link: NavigationLink3D
var _swing_tween: Tween

@onready var pivot: Node3D = $Pivot
@onready var _shape_front: CollisionShape3D = $InteractionFront
@onready var _shape_back: CollisionShape3D = $InteractionBack
```

- `_ready()`: si `not link_path.is_empty()`, `_link = get_node_or_null(link_path) as NavigationLink3D`; `is_open = starts_open`; `pivot.rotation.y = _target_angle()`; `_apply_link_state()`; `_sync_interaction_shapes()`.
- `_physics_process(_delta)`: `_sync_interaction_shapes()`.
- `get_prompt()`: `tr("Close door")` si `is_open`, si no `tr("Open door")`.
- `interact(_player)`: `toggle()`.
- `toggle()`: invierte `is_open`, `_apply_link_state()`, `_animate_swing()`, emite `state_changed`.
- `_target_angle() -> float`: `-deg_to_rad(open_angle_deg)` si abierta, `0.0` si cerrada.
- `_apply_link_state()`: si `_link != null`, `_link.enabled = is_open`.
- `_animate_swing()`: mata el tween previo si es válido; si `swing_duration <= 0.0` fija la rotación directa; si no, crea tween `TRANS_SINE`/`EASE_IN_OUT` de `pivot:rotation:y` a `_target_angle()` en `swing_duration`.
- `_sync_interaction_shapes()`: `_shape_front.transform = pivot.transform * Transform3D(Basis(), Vector3(width - 0.15, height * 0.5, 0.19))` y `_shape_back.transform = pivot.transform * Transform3D(Basis(), Vector3(width - 0.15, height * 0.5, -0.19))`.

`house_window.gd` replica la estructura con `class_name HouseWindow`, exports `link_path`, `width = 1.2`, `height = 1.2`, `sill = 0.9`, `open_angle_deg = 60.0`, `swing_duration = 0.3`, `starts_open = false`; `@onready var pivot: Node3D = $Pivot`; prompts `"Close window"` / `"Open window"`; `sash` es `$Pivot/Sash`; `_sync_interaction_shapes()` usa offsets `(width - 0.15, height * 0.5, ±0.15)`; `_target_angle()` usa `-deg_to_rad(open_angle_deg)`; resto idéntico a `Door` (link, tween, señal).

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_door.gd
./tools/test.sh -gtest=res://tests/unit/test_house_window.gd
./tools/test.sh -gtest=res://tests/unit/test_interaction_sensor.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/interaction/door.gd game/interaction/door.tscn game/interaction/house_window.gd game/interaction/window.tscn game/interaction/door.gd.uid game/interaction/house_window.gd.uid tests/unit/test_door.gd tests/unit/test_house_window.gd tests/unit/test_interaction_sensor.gd
git commit -m "feat: add interactive doors and windows with two-sided handles"
```

---

## Task 3 — `Curtain`, `Rope`, descenso de soga del jugador y gating de combate

**Archivos:**

- Crear: `game/interaction/curtain.gd`, `game/interaction/curtain.tscn`
- Crear: `game/interaction/rope.gd`, `game/interaction/rope.tscn`
- Modificar: `game/player/player_controller.gd`
- Modificar: `game/combat/player_combat.gd`
- Crear: `tests/unit/test_curtain.gd`, `tests/unit/test_rope.gd`, `tests/unit/test_player_traversal.gd`

**Interfaces:**

- Consume: `Interactable`, `HouseWindow`, `PlayerController`, `PlayerCombat`, `PlayerScene`, `InteractionSensor`.
- Produce:
  - `class_name Curtain extends Interactable`: exports `slide_distance = 0.5`, `slide_duration = 0.3`, `starts_closed = false`; `var is_closed: bool = false`; nodos `LeftPanel`, `RightPanel`, `VisionBlocker`, `Pull`, `Interaction`; métodos `get_prompt() -> String`, `interact(player: Node3D) -> void`, `toggle() -> void`.
  - `class_name Rope extends Interactable`: exports `window_path: NodePath = ^""`, `top_path: NodePath = ^"Top"`, `bottom_path: NodePath = ^"Bottom"`, `duration = 1.4`; nodos `RopeMesh`, `Top`, `Bottom`, `Interaction`; métodos `get_prompt() -> String`, `can_interact(player: Node3D) -> bool`, `interact(player: Node3D) -> void`.
  - `PlayerController`: señal `traversal_finished`; `is_traversing() -> bool`; `start_rope_descent(top: Vector3, bottom: Vector3, duration: float) -> void`; constante `ROPE_APPROACH_DURATION := 0.2`.
  - `PlayerCombat.try_attack()` y `try_shove()` devuelven `false` mientras el jugador está en traversal, sin gastar stamina ni tocar cooldown; `_cooldown_left` sigue decrementando en `_physics_process`.

- [ ] **Paso 1 — escribir los tests que fallan**

Crear `tests/unit/test_curtain.gd`:

- Setup: `_spawn_curtain(starts_closed := false) -> Curtain` instancia `curtain.tscn`, asigna `starts_closed` antes de `add_child_autofree`, devuelve el nodo.
- `test_initial_open_state_panels_prompt_and_blocker`: por defecto `is_closed` false; `LeftPanel` y `RightPanel` son `MeshInstance3D` en `x ≈ -0.8` y `x ≈ +0.8`; `VisionBlocker` es `StaticBody3D` con `collision_layer == 0`, `collision_mask == 0`; `get_prompt() == "Close curtains"`; `Pull` es `MeshInstance3D`; `Interaction` es `CollisionShape3D` hija directa de la raíz.
- `test_starts_closed_blocks_vision_and_covers_gap`: `starts_closed = true`: `is_closed` true; `VisionBlocker.collision_layer == 32`; su `CollisionShape3D` tiene `BoxShape3D` de tamaño `(1.2, 1.2, 0.05)`; paneles en `x ≈ -0.3` y `+0.3`; prompt `"Open curtains"`.
- `test_interact_toggles_blocker_panels_prompt_and_signal`: `slide_duration = 0.05`; `watch_signals(curtain)`; `curtain.interact(null)`: inmediato `is_closed` true, bloqueador 32, prompt `"Open curtains"`, `state_changed` 1; tras `await wait_seconds(0.12)` y `await wait_physics_frames(1)`: paneles en `-0.3 / +0.3` (±0.02); segundo `interact(null)`: inmediato bloqueador 0, prompt `"Close curtains"`, señal 2; tras esperar: paneles `-0.8 / +0.8` (±0.02).
- `test_curtain_never_collides_with_movement`: la raíz y todos los `CollisionObject3D` hijos tienen capa distinta de 1/2/4/8; el único cuerpo físico es `VisionBlocker` (capa 32, máscara 0).

Crear `tests/unit/test_rope.gd`:

```gdscript
extends GutTest

const WindowScene := preload("res://game/interaction/window.tscn")
const RopeScene := preload("res://game/interaction/rope.tscn")


class StubPlayer extends Node3D:
	var traversing := false
	var calls: Array = []

	func is_traversing() -> bool:
		return traversing

	func start_rope_descent(top: Vector3, bottom: Vector3, duration: float) -> void:
		calls.append([top, bottom, duration])
		traversing = true

var _root: Node3D
var _window: HouseWindow
var _rope: Rope
var _player: StubPlayer

func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_window = WindowScene.instantiate()
	_window.name = "Window"
	_root.add_child(_window)
	_rope = RopeScene.instantiate()
	_rope.name = "Rope"
	_rope.position = Vector3(1.2, 3.0, -1.4)
	_rope.window_path = ^"../Window"
	_root.add_child(_rope)
	_player = StubPlayer.new()
	add_child_autofree(_player)
```

- `test_closed_window_disables_area_and_prompt`: `_rope.collision_layer == 0`; `get_prompt() == ""`; `can_interact(_player)` false; `interact(_player)` no agrega llamadas.
- `test_open_window_enables_area_and_interact_descends`: `_window.interact(null)`; inmediato: `_rope.collision_layer == 16`, `get_prompt() == "Descend rope"`, `can_interact(_player)` true; `_rope.interact(_player)`: `calls.size() == 1`, `calls[0][0] ≈ Vector3(1.2, 3.0, -1.4)`, `calls[0][1] ≈ Vector3(1.2, 0.1, -1.4)`, `calls[0][2] == 1.4`.
- `test_cannot_interact_while_already_traversing`: ventana abierta; `_player.traversing = true`; `can_interact(_player)` false; `interact(_player)` no agrega llamadas; al poner `false` vuelve a ser true.
- `test_closing_window_disables_area_again`: abrir y luego `_window.interact(null)`; `_rope.collision_layer == 0`, `get_prompt() == ""`, `can_interact(_player)` false.

Crear `tests/unit/test_player_traversal.gd`:

- Setup: `_root` autofree con piso `StaticBody3D` capa 2 en `(0, -0.5, 0)` tamaño `(30, 1, 30)`; helper `_spawn_player()` instancia `player.tscn` en `(0,0.05,0)` bajo `_root`, devuelve `PlayerController`.
- `test_descent_moves_player_restores_mask_and_emits_signal`: `player.start_rope_descent(Vector3(0, 1.0, 0), Vector3(2.0, 0.05, 0), 0.5)`; inmediato: `is_traversing()` true, `collision_layer == 1`, `collision_mask == 0`, `(player.get_node("InteractionSensor") as InteractionSensor).enabled == false`; `watch_signals(player)`; esperar `await wait_for_signal(player.traversal_finished, 5.0)`; luego: `is_traversing()` false, `collision_mask == 6`, `collision_layer == 1`, sensor `enabled == true`, `global_position.distance_to(Vector3(2.0, 0.05, 0)) < 0.2`; señal `traversal_finished` emitida 1 vez.
- `test_input_is_blocked_during_descent_and_restored_after`: descenso vertical `top = Vector3(0, 1.0, 0)`, `bottom = Vector3(0, 0.05, 0)`, duración 0.5; `Input.action_press("move_forward")`; `await wait_physics_frames(6)`; durante traversal el input no desplaza al jugador en horizontal (`absf(player.global_position.x) < 0.05` y `absf(player.global_position.z) < 0.05`); liberar acción (`Input.action_release("move_forward")`); esperar `traversal_finished`; volver a presionar `move_forward` 6 frames de física y soltar; assert que avanzó en la dirección de la cámara (yaw 0 → `-Z`): `player.global_position.z < -0.2`. El piso evita que caiga.
- `test_combat_rejected_during_traversal_but_cooldown_ticks`: `combat.hitstop_enabled = false`; `assert_true(combat.try_attack())`; stamina actual `var stamina_after_attack := stats.stamina`; iniciar descenso con duración 1.0; `assert_false(combat.try_attack())`; `assert_false(combat.try_shove())`; assert stamina sin cambios; `await wait_seconds(0.55)`; assert todavía `player.is_traversing()` y `combat._cooldown_left == 0.0` (±0.01); `assert_false(combat.try_shove())`; stamina sin cambios; esperar `traversal_finished`.
- `test_interact_action_ignored_during_traversal`: crear un `Interactable` contador (clase interna `CountingInteractable extends Interactable` con `count := 0`, `func interact(_player): count += 1`), asignarlo manualmente a `(player.get_node("InteractionSensor") as InteractionSensor).target = target` tras iniciar descenso; enviar `InputEventKey` física `KEY_E` con `pressed = true` a `player._unhandled_input(event)`; assert `target.count == 0`. (El sensor está deshabilitado; el guard de `interact` en `_unhandled_input` también debe impedirlo.)
- `test_second_start_while_traversing_is_ignored`: llamar `start_rope_descent` dos veces con destinos distintos; esperar `traversal_finished`; assert posición final cerca del primer destino y señal emitida una sola vez.

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_curtain.gd
./tools/test.sh -gtest=res://tests/unit/test_rope.gd
./tools/test.sh -gtest=res://tests/unit/test_player_traversal.gd
```

- [ ] **Paso 3 — implementar `Curtain` y `Rope`**

`curtain.gd`:

```gdscript
class_name Curtain
extends Interactable

@export var slide_distance: float = 0.5
@export var slide_duration: float = 0.3
@export var starts_closed: bool = false

var is_closed: bool = false

var _slide_tween: Tween

@onready var left_panel: MeshInstance3D = $LeftPanel
@onready var right_panel: MeshInstance3D = $RightPanel
@onready var vision_blocker: StaticBody3D = $VisionBlocker
@onready var pull: MeshInstance3D = $Pull
```

- `_ready()`: `is_closed = starts_closed`; `_apply_blocker()`; `_set_panels(not is_closed)` (sin tween).
- `get_prompt()`: `tr("Open curtains")` si `is_closed`, si no `tr("Close curtains")`.
- `interact(_player)`: `toggle()`.
- `toggle()`: invierte `is_closed`; `_apply_blocker()`; `_animate_panels()`; `state_changed.emit()`.
- `_apply_blocker()`: `vision_blocker.collision_layer = 32 if is_closed else 0`.
- `_set_panels(open: bool)`: `left_panel.position.x = -0.3 - (slide_distance if open else 0.0)`; `right_panel.position.x = 0.3 + (slide_distance if open else 0.0)`; `y`/`z` quedan en 0.
- `_animate_panels()`: mata `_slide_tween` si es válido; si `slide_duration <= 0.0`: `_set_panels(not is_closed)` y retorna; si no, crea tween con `TRANS_SINE`/`EASE_IN_OUT`, `set_parallel(true)`, anima `left_panel:position:x` y `right_panel:position:x` a los valores objetivo en `slide_duration`.

`curtain.tscn` (raíz `Curtain`, `Area3D`, script `curtain.gd`, capa 16, máscara 0, `monitoring = false`, `monitorable = true`):

- `LeftPanel` y `RightPanel` (`MeshInstance3D`): `BoxMesh` `(0.6, 1.2, 0.04)`, posiciones `(-0.3, 0, 0)` y `(0.3, 0, 0)`, material opaco graybox (`albedo_color ≈ Color(0.5, 0.45, 0.4)`, `roughness = 0.95`), sin colisión.
- `VisionBlocker` (`StaticBody3D`): `collision_layer = 32`, `collision_mask = 0`; hijo `CollisionShape3D` con `BoxShape3D` `(1.2, 1.2, 0.05)`.
- `Pull` (`MeshInstance3D`): `BoxMesh` `(0.12, 0.12, 0.08)`, posición `(-0.45, 0.1, -0.07)`, material oscuro.
- `Interaction` (`CollisionShape3D`, hija directa): `BoxShape3D` `(0.28, 0.28, 0.26)`, posición `(-0.45, 0.1, -0.12)`.

`rope.gd`:

```gdscript
class_name Rope
extends Interactable

@export var window_path: NodePath = ^""
@export var top_path: NodePath = ^"Top"
@export var bottom_path: NodePath = ^"Bottom"
@export var duration: float = 1.4

var _window: HouseWindow
var _top: Node3D
var _bottom: Node3D
```

- `_ready()`: resuelve `_window = get_node_or_null(window_path) as HouseWindow`, `_top = get_node_or_null(top_path) as Node3D`, `_bottom = get_node_or_null(bottom_path) as Node3D`; si `_window != null`, conecta `_window.state_changed.connect(_on_window_state_changed)`; llama `_sync_enabled()`.
- `_on_window_state_changed()`: `_sync_enabled()`.
- `_is_window_open() -> bool`: `_window != null and _window.is_open`.
- `_sync_enabled()`: `collision_layer = 16 if _is_window_open() else 0`.
- `get_prompt() -> String`: `tr("Descend rope")` si `_is_window_open()`, si no `""`.
- `can_interact(player: Node3D) -> bool`: false si no `_is_window_open()` o `player == null`; false si `player.has_method("is_traversing") and bool(player.call("is_traversing"))`; devuelve `player.has_method("start_rope_descent")`.
- `interact(player: Node3D) -> void`: si no `can_interact(player)` o `_top == null` o `_bottom == null`, retorna; `player.call("start_rope_descent", _top.global_position, _bottom.global_position, duration)`.

`rope.tscn` (raíz `Rope`, `Area3D`, script `rope.gd`, capa 16, máscara 0, `monitoring = false`, `monitorable = true`):

- `RopeMesh` (`MeshInstance3D`): `CylinderMesh` radio 0.03, altura 2.9, posición `(0, -1.45, 0)`, material gris oscuro, sin colisión.
- `Top` (`Marker3D`) en `(0, 0, 0)`.
- `Bottom` (`Marker3D`) en `(0, -2.9, 0)`.
- `Interaction` (`CollisionShape3D`, hija directa): `BoxShape3D` `(0.3, 0.4, 0.3)`, posición `(0, 0.9, 0)` (queda a la altura del alféizar, fuera de la ventana y separada del pestillo y del tirador de cortina).

- [ ] **Paso 4 — implementar traversal del jugador y gating de combate**

En `game/player/player_controller.gd`:

- Agregar `signal traversal_finished`, `const ROPE_APPROACH_DURATION := 0.2`, `const BASE_COLLISION_MASK := 6`, `var _traversing := false`, `var _traverse_tween: Tween`, `@onready var interaction: InteractionSensor = $InteractionSensor`.
- Agregar `func is_traversing() -> bool: return _traversing`.
- En `_unhandled_input`, en la rama de `interact`: `if event.is_action_pressed("interact") and not _traversing and interaction.target != null: interaction.target.interact(self)`. No retornar antes de las demás ramas: cámara y mouse siguen funcionando durante el descenso.
- En `_physics_process(delta)`: primera línea `if _traversing: return`.
- Implementar `start_rope_descent(top: Vector3, bottom: Vector3, duration: float) -> void`:
  - si `_traversing`: retorna.
  - `_traversing = true`; `interaction.enabled = false`; `velocity = Vector3.ZERO`; `collision_mask = 0` (mantiene `collision_layer = 1` y el `CollisionShape3D` activo).
  - mata `_traverse_tween` previo si existe; crea tween; `tween_property(self, "global_position", top, ROPE_APPROACH_DURATION)`; `tween_property(self, "global_position", bottom, maxf(duration - ROPE_APPROACH_DURATION, 0.01))`; `tween_callback(_finish_rope_descent)`.
- `_finish_rope_descent()`: `_traverse_tween = null`; `_traversing = false`; `collision_mask = BASE_COLLISION_MASK`; `interaction.enabled = true`; `velocity = Vector3.ZERO`; `traversal_finished.emit()`.

En `game/combat/player_combat.gd`:

- En `try_attack()` y `try_shove()`, como primera comprobación: `if _is_player_traversing(): return false` (antes del chequeo de cooldown y de stamina, para no consumir nada).
- `func _is_player_traversing() -> bool`: `var player := get_parent() as PlayerController; return player != null and player.is_traversing()`.
- No tocar el decremento de `_cooldown_left` en `_physics_process`.

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_curtain.gd
./tools/test.sh -gtest=res://tests/unit/test_rope.gd
./tools/test.sh -gtest=res://tests/unit/test_player_traversal.gd
```

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/interaction/curtain.gd game/interaction/curtain.tscn game/interaction/rope.gd game/interaction/rope.tscn game/interaction/curtain.gd.uid game/interaction/rope.gd.uid game/player/player_controller.gd game/combat/player_combat.gd tests/unit/test_curtain.gd tests/unit/test_rope.gd tests/unit/test_player_traversal.gd
git commit -m "feat: add curtains, rope and scripted player descent"
```

---

## Task 4 — Casa: umbrales, links dinámicos, bloqueadores, ventana superior y puntos de asedio

**Archivos:**

- Modificar: `game/levels/house.gd`, `game/levels/house.tscn`
- Crear: `tests/integration/test_house_interactions.gd`
- Modificar: `tests/integration/test_house_scene.gd`, `tests/integration/test_zombie_navigation.gd` (solo `_spawn_house_world`)

**Interfaces:**

- Consume: `Door`/`door.tscn`, `HouseWindow`/`window.tscn`, `Curtain`/`curtain.tscn`, `Rope`/`rope.tscn`, `NavigationService`, `House`.
- Produce:
  - `House/Thresholds/{DoorSouth,DoorInner,WindowLower,WindowUpper,CurtainUpper,RopeUpper}`.
  - `House/Links/{DoorSouthLink,DoorInnerLink,WindowPatioLink,RopeLink}` con ids derivados `door_south`, `door_inner`, `window_patio`, `rope` (ya no existe `WindowPatioLink` en la raíz de `House`).
  - `House/NavBlockers/{DoorSouthBlocker,DoorInnerBlocker,WindowPatioBlocker}` en capa 8, con los grupos de la tabla.
  - `House/SiegePoints/Siege*` (`Marker3D`, grupo `siege_point`).
  - `House._nav_mesh()` con `geometry_collision_mask = 2 | 8`.

- [ ] **Paso 1 — escribir los tests que fallan**

Adaptar `tests/integration/test_house_scene.gd`:

- En `test_house_builds_graybox_geometry_regions_and_marks`: buscar `Links/WindowPatioLink`; `assert_eq(statics, 39)`; `assert_eq(meshes, 10)`.
- Reemplazar el cuerpo de `test_window_link_shortens_the_route_from_the_patio` por:

```gdscript
func test_window_link_shortens_the_route_from_the_patio() -> void:
	await _spawn_world()
	var from := Vector3(3.0, 0.1, -1.4)
	var to := Vector3(-2.0, 0.1, -1.4)
	var blocked := _service.find_path(from, to)
	assert_gt(blocked.size(), 1)
	assert_almost_eq(_path_length(blocked), 2.6, 0.5)
	assert_false(_service.is_reachable(from, to))
	assert_gt(_flat_distance(blocked[blocked.size() - 1], to), 1.5)
	var window := _house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)
	assert_true((_house.get_node("Links/WindowPatioLink") as NavigationLink3D).enabled)
	var opened := _service.find_path(from, to)
	assert_gt(opened.size(), 3)
	assert_almost_eq(_path_length(opened), 5.0, 0.6)
	assert_true(_service.is_reachable(from, to))
	window.interact(null)
	await wait_physics_frames(3)
	assert_false(_service.is_reachable(from, to))
	assert_almost_eq(_path_length(_service.find_path(from, to)), 2.6, 0.5)
```

Adaptar `tests/integration/test_zombie_navigation.gd`: en `_spawn_house_world()`, después de `await wait_for_signal(_service.navigation_ready, 25.0)` agregar:

```gdscript
	var window := house.get_node("Thresholds/WindowLower") as HouseWindow
	window.interact(null)
	await wait_physics_frames(3)
```

Crear `tests/integration/test_house_interactions.gd` (mismo setup `_spawn_world(with_service := true)` que `test_house_scene.gd`):

- `test_thresholds_are_wired_with_positions_and_initial_states`:
  - `Thresholds` tiene los seis hijos con clase correcta (`Door`, `Door`, `HouseWindow`, `HouseWindow`, `Curtain`, `Rope`).
  - Posiciones globales: `DoorSouth (-7,0,1.85)`, `DoorInner (-5,0,-1.4)`, `WindowLower (-0.15,0,-1.4)`, `WindowUpper (-0.15,3.0,-1.4)`, `CurtainUpper (-0.38,4.5,-1.4)`, `RopeUpper (1.2,3.0,-1.4)` (tolerancia 0.01). Rotaciones Y: `0`, `-PI/2`, `+PI/2`, `+PI/2`, `+PI/2`, `0`.
  - Estados: `DoorSouth.is_open` false, `DoorInner.is_open` true, `WindowLower.is_open` false, `WindowUpper.is_open` false, `CurtainUpper.is_closed` false; `RopeUpper.collision_layer == 0` y `get_prompt() == ""` (ventana superior cerrada).
  - Links: `DoorSouthLink.enabled == false`; `DoorInnerLink.enabled == true`; `WindowPatioLink.enabled == false`; `RopeLink.enabled == true`, `bidirectional == false`, `navigation_layers == 2`. Los cuatro existen bajo `Links` y `get_node_or_null("WindowPatioLink")` en la raíz es null.
- `test_navigation_service_discovers_new_link_ids`: tras `await wait_for_signal(_service.navigation_ready, 20.0)`, para cada par `(&"door_south", "DoorSouthLink", false)`, `(&"door_inner", "DoorInnerLink", true)`, `(&"window_patio", "WindowPatioLink", false)`, `(&"rope", "RopeLink", true)`: llamar `_service.set_link_enabled(id, not enabled)` y assert que el nodo cambió; restaurar el valor original con otra llamada.
- `test_blockers_are_bake_only_and_grouped`: para cada blocker: `StaticBody3D`, `collision_layer == 8`, `collision_mask == 0`, sin hijos `MeshInstance3D`, un `CollisionShape3D` con `BoxShape3D` del tamaño y posición de la tabla de geometría; grupos exactos: `DoorSouthBlocker` en `nav_ground/nav_upper/nav_patio`; `DoorInnerBlocker` en `nav_ground/nav_upper`; `WindowPatioBlocker` en `nav_ground/nav_upper/nav_patio`.
- `test_siege_points_are_six_reachable_markers`: `SiegePoints` tiene 6 hijos `Marker3D` en grupo `siege_point`, con las posiciones de la tabla (`SiegePatioC` en `(3.5,0,-2.5)`); desde `Vector3(-7,0.1,3.6)` cada marker es alcanzable con `_service.is_reachable(from, marker.global_position)`.
- `test_opening_door_south_enables_crossing`: con `DoorSouth` cerrada, `_service.is_reachable(Vector3(-7,0.1,3.6), Vector3(-7,0.1,-2.0))` es false; `door_south.interact(null)`; `await wait_physics_frames(3)`; link enabled y `is_reachable` true; cerrar con otro `interact(null)` + 3 frames y vuelve a false.
- `test_upper_thresholds_drive_curtain_and_rope`: abrir `WindowUpper` (`interact(null)`); `assert_eq(rope.collision_layer, 16)` y `get_prompt() == "Descend rope"`; cerrarla: `collision_layer == 0` y prompt vacío. `CurtainUpper.interact(null)`: `VisionBlocker.collision_layer == 32`; otro interact: 0.
- `test_rope_resolves_window_upper`: `assert_eq(rope.window_path, ^"../WindowUpper")` y `rope.can_interact` con un stub de jugador (`start_rope_descent`/`is_traversing`) es true solo con `WindowUpper` abierta.

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
```

- [ ] **Paso 3 — modificar `house.gd`**

- `_nav_mesh`: `mesh.geometry_collision_mask = WALL_LAYER | NAV_BLOCKER_LAYER` con `const NAV_BLOCKER_LAYER := 8` (equivale a `2 | 8`).
- Reemplazar la caja única `_box(Vector3(-0.15, 4.05, -3.0), Vector3(0.3, 3.9, 10.0), both)` por estas cuatro cajas `both` en este orden:
  1. `_box(Vector3(-0.15, 3.0, -3.0), Vector3(0.3, 1.8, 10.0), both)`
  2. `_box(Vector3(-0.15, 5.55, -3.0), Vector3(0.3, 0.9, 10.0), both)`
  3. `_box(Vector3(-0.15, 4.5, -5.0), Vector3(0.3, 1.2, 6.0), both)`
  4. `_box(Vector3(-0.15, 4.5, 0.6), Vector3(0.3, 1.2, 2.8), both)`

Resultado: `Geometry` queda con 39 `StaticBody3D` y 10 `MeshInstance3D` directos (los escalones).

- [ ] **Paso 4 — ampliar `house.tscn`**

Agregar ext_resources para `door.tscn`, `window.tscn`, `curtain.tscn`, `rope.tscn` y subresources `BoxShape3D` de los tres bloqueadores. Bajo la raíz `House`, conservar `Geometry`, regiones, `WellVolume` y agregar:

```
Thresholds
  DoorSouth (door.tscn) position (-7, 0, 1.85); link_path = NodePath("../../Links/DoorSouthLink")
  DoorInner (door.tscn) position (-5, 0, -1.4), rotation.y = -PI/2; link_path = ../../Links/DoorInnerLink; starts_open = true
  WindowLower (window.tscn) position (-0.15, 0, -1.4), rotation.y = PI/2; link_path = ../../Links/WindowPatioLink
  WindowUpper (window.tscn) position (-0.15, 3.0, -1.4), rotation.y = PI/2
  CurtainUpper (curtain.tscn) position (-0.38, 4.5, -1.4), rotation.y = PI/2
  RopeUpper (rope.tscn) position (1.2, 3.0, -1.4); window_path = NodePath("../WindowUpper")
Links
  DoorSouthLink (NavigationLink3D) position (-7, 0.1, 1.85), start_position (0, 0, 1), end_position (0, 0, -1), bidirectional = true, enabled = false
  DoorInnerLink position (-5, 0.1, -1.4), start (1, 0, 0), end (-1, 0, 0), bidirectional = true, enabled = true
  WindowPatioLink (movido desde la raíz) position (0, 0.1, -1.4), start (1, 0, 0), end (-1, 0, 0), bidirectional = true, enabled = false
  RopeLink position (1.2, 3.0, -1.4), start (0, 0, 0), end (0, -2.9, 0), bidirectional = false, navigation_layers = 2, enabled = true
NavBlockers
  DoorSouthBlocker (StaticBody3D, layer 8, mask 0, groups nav_ground/nav_upper/nav_patio) pos (-7, 1.1, 1.85), caja (1.4, 2.2, 0.1)
  DoorInnerBlocker (layer 8, mask 0, groups nav_ground/nav_upper) pos (-5, 1.1, -1.4), caja (0.1, 2.2, 1.4)
  WindowPatioBlocker (layer 8, mask 0, groups nav_ground/nav_upper/nav_patio) pos (-0.15, 1.1, -1.4), caja (0.1, 2.2, 1.4)
SiegePoints
  SiegeSouthDoor (Marker3D, grupo siege_point) (-7, 0, 3.6)
  SiegePatioA (3, 0, -6)
  SiegePatioB (12, 0, 5)
  SiegePatioC (3.5, 0, -2.5)
  SiegeNorth (-7, 0, -9.5)
  SiegeEast (13, 0, -2.5)
```

Cada bloqueador lleva un `CollisionShape3D` hijo con el `BoxShape3D` indicado y ningún `MeshInstance3D`. Los `Marker3D` de `SiegePoints` usan `groups=["siege_point"]` en la cabecera del nodo.

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/levels/house.gd game/levels/house.tscn tests/integration/test_house_scene.gd tests/integration/test_house_interactions.gd tests/integration/test_zombie_navigation.gd
git add game/levels/house.gd.uid tests/integration/test_house_interactions.gd.uid 2>/dev/null || true
git commit -m "feat: wire house thresholds, nav blockers and siege points"
```

---

## Task 5 — `ZombiePerception`

**Archivos:**

- Crear: `game/zombies/zombie_perception.gd`
- Crear: `tests/unit/test_zombie_perception.gd`
- Modificar: `game/zombies/zombie.tscn` (agregar nodo hijo `ZombiePerception`)

**Interfaces:**

- Consume: `Player` en grupo `player` (capa 1), mundo en capa 2 y cortinas en capa 32; el zombie padre como `Node3D` en capa 4.
- Produce: `class_name ZombiePerception extends Node` con:
  - Exports: `enabled = true`, `sight_range = 14.0`, `fov_degrees = 110.0`, `vertical_tolerance = 3.5`, `eye_height = 1.6`, `target_height = 1.6`, `memory_duration = 4.0`, `search_duration = 3.0`, `check_interval = 0.2`, `vision_mask = 1 | 2 | 32`.
  - Variables públicas: `has_seen: bool = false`, `last_seen_position: Vector3 = Vector3.ZERO`, `memory_left: float = 0.0`, propiedad calculada `can_see: bool` (getter devuelve `true` si `not enabled`; si no, el último resultado `_can_see`).
  - Método `check_now() -> bool`: evalúa visibilidad de inmediato, actualiza memoria/última posición si ve y devuelve el resultado; con `enabled = false` devuelve `true` sin tocar memoria.

- [ ] **Paso 1 — escribir el test que falla**

Crear `tests/unit/test_zombie_perception.gd` con este setup:

```gdscript
extends GutTest

var _root: Node3D
var _owner: Node3D
var _perception: ZombiePerception

func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_owner = Node3D.new()
	_owner.position = Vector3.ZERO
	_root.add_child(_owner)
	_perception = ZombiePerception.new()
	_owner.add_child(_perception)

func _make_target(at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	body.add_to_group("player")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.8, 0.6)
	shape.shape = box
	shape.position = Vector3(0, 0.9, 0)
	body.add_child(shape)
	_root.add_child(body)
	return body

func _make_wall(at: Vector3, size: Vector3, layer := 2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)
	return body

func _direction_at_degrees(angle_deg: float, distance: float) -> Vector3:
	var radians := deg_to_rad(angle_deg)
	return Vector3(-sin(radians), 0.0, -cos(radians)) * distance
```

Tests (esperar `await wait_physics_frames(2)` tras agregar o mover cuerpos antes de cada `check_now()`):

- `test_default_exports_match_contract`: `assert_true(perception.enabled)`, `sight_range == 14.0`, `fov_degrees == 110.0`, `vertical_tolerance == 3.5`, `eye_height == 1.6`, `target_height == 1.6`, `memory_duration == 4.0`, `search_duration == 3.0`, `check_interval == 0.2`, `vision_mask == (1 | 2 | 32)`.
- `test_sees_target_in_front_with_clear_line`: target en `(0, 0, -5)`; `await wait_physics_frames(2)`; `assert_true(_perception.check_now())`; `assert_true(_perception.can_see)`; `assert_true(_perception.has_seen)`; `assert_lt(_perception.last_seen_position.distance_to(Vector3(0, 0, -5)), 0.001)`; `assert_almost_eq(_perception.memory_left, 4.0, 0.001)`.
- `test_target_beyond_range_is_not_seen`: target en `(0, 0, -15)`; tras 2 frames `assert_false(_perception.check_now())`, `can_see` false, `has_seen` false.
- `test_target_outside_cone_is_not_seen`: target en `_direction_at_degrees(60.0, 6.0)`; `check_now()` false; mover a `_direction_at_degrees(50.0, 6.0)`; `await wait_physics_frames(2)`; `check_now()` true.
- `test_vertical_tolerance_rejects_far_height`: target en `(0, 4.0, -5)` → `check_now()` false; mover a `(0, 1.5, -5)` → `await wait_physics_frames(2)` → `check_now()` true.
- `test_wall_blocks_line_of_sight`: pared capa 2 en `(0, 1.5, -2.5)` tamaño `(2, 3, 0.2)`, target en `(0, 0, -5)` → false; `wall.collision_layer = 0`; `await wait_physics_frames(2)` → `check_now()` true.
- `test_curtain_layer_blocks_vision`: pared capa 32 (máscara 0) en la misma posición → false; quitar capa (`collision_layer = 0`) + 2 frames → true.
- `test_memory_decays_and_expires_without_sight`: `_perception.check_interval = 0.05`, `_perception.memory_duration = 0.3`; target en `(0,0,-5)`; `await wait_physics_frames(2)`; `assert_true(_perception.check_now())`; mover target a `(0,0,-20)`; `await wait_seconds(0.1)`; `assert_false(_perception.can_see)`; `assert_true(_perception.has_seen)`; `assert_lt(_perception.memory_left, 0.3)`; `assert_gt(_perception.memory_left, 0.0)`; `assert_lt(_perception.last_seen_position.distance_to(Vector3(0, 0, -5)), 0.001)`; `await wait_seconds(0.4)`; `assert_eq(_perception.memory_left, 0.0)`; `assert_true(_perception.has_seen)`.
- `test_disabled_reports_can_see_true_without_touching_memory`: target en `(0,0,-20)`; `await wait_physics_frames(2)`; `assert_false(_perception.check_now())`; `_perception.enabled = false`; `assert_true(_perception.can_see)`; `assert_true(_perception.check_now())`; `await wait_physics_frames(10)`; `assert_true(_perception.can_see)`, `assert_false(_perception.has_seen)`, `assert_eq(_perception.memory_left, 0.0)`, `assert_eq(_perception.last_seen_position, Vector3.ZERO)`. Segundo tramo en el mismo test: mover target a `(0,0,-5)`, `enabled = true`, `await wait_physics_frames(2)`, `check_now()` true; mover target a `(0,0,-20)`, `enabled = false`; `await wait_seconds(0.2)`; `assert_eq(_perception.memory_left, 4.0)`, `assert_true(_perception.can_see)`, `last_seen_position` sigue en `(0,0,-5)`.
- `test_periodic_check_sees_without_manual_call`: target en `(0,0,-5)`; `await wait_seconds(0.3)`; `assert_true(_perception.can_see)`; `assert_true(_perception.has_seen)`.

- [ ] **Paso 2 — ver el test fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_zombie_perception.gd
```

- [ ] **Paso 3 — implementar `zombie_perception.gd`**

```gdscript
class_name ZombiePerception
extends Node

@export var enabled: bool = true
@export var sight_range: float = 14.0
@export var fov_degrees: float = 110.0
@export var vertical_tolerance: float = 3.5
@export var eye_height: float = 1.6
@export var target_height: float = 1.6
@export var memory_duration: float = 4.0
@export var search_duration: float = 3.0
@export var check_interval: float = 0.2
@export var vision_mask: int = 1 | 2 | 32

var has_seen: bool = false
var last_seen_position: Vector3 = Vector3.ZERO
var memory_left: float = 0.0
var can_see: bool:
	get:
		if not enabled:
			return true
		return _can_see

var _can_see: bool = false
var _timer: float = 0.0
var _owner: Node3D
```

- `_ready()`: `_owner = get_parent() as Node3D`.
- `_physics_process(delta)`: si `not enabled`, retornar sin tocar memoria. `_timer -= delta`; si `_timer <= 0.0`: `_timer = check_interval`; `_evaluate()`. Luego si `_can_see`: `memory_left = memory_duration`; si no: `memory_left = maxf(memory_left - delta, 0.0)`.
- `check_now() -> bool`: si `not enabled`, retornar `true`; `_timer = check_interval`; `_evaluate()`; retornar `_can_see`.
- `_evaluate()`: resolver target con `get_tree().get_first_node_in_group("player") as Node3D`; si `_owner == null` o target null: `_can_see = false` y retornar. `_can_see = _compute_visibility(target)`; si true: `last_seen_position = target.global_position`, `has_seen = true`, `memory_left = memory_duration`.
- `_compute_visibility(target) -> bool`:
  - `eyes := _owner.global_position + Vector3.UP * eye_height`; `head := target.global_position + Vector3.UP * target_height`; `flat := Vector3(head.x - eyes.x, 0.0, head.z - eyes.z)`.
  - Si `absf(head.y - eyes.y) > vertical_tolerance` o `flat.length() > sight_range`: false.
  - Frente horizontal: `forward := -_owner.global_transform.basis.z`; `forward.y = 0.0`; si `forward.length_squared() < 0.0001`: false; normalizar; si `flat.length() > 0.001` y `forward.angle_to(flat.normalized()) > deg_to_rad(fov_degrees * 0.5)`: false.
  - Raycast: `query := PhysicsRayQueryParameters3D.create(eyes, head, vision_mask)`; `query.collide_with_areas = false`; `query.collide_with_bodies = true`; si `_owner is CollisionObject3D`: `query.exclude = [(_owner as CollisionObject3D).get_rid()]`; `hit := _owner.get_world_3d().direct_space_state.intersect_ray(query)`; retornar `not hit.is_empty() and hit.get("collider") == target`.

- [ ] **Paso 4 — agregar el nodo a `zombie.tscn`**

Agregar `ext_resource` para `res://game/zombies/zombie_perception.gd` con id `"2"`, subir `load_steps` a `6`, y el nodo:

```
[node name="ZombiePerception" type="Node" parent="."]
script = ExtResource("2")
```

No se cambia aún ningún comportamiento del zombie; los tests existentes deben seguir verdes porque todavía no consultan la percepción.

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_zombie_perception.gd
```

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie_perception.gd game/zombies/zombie_perception.gd.uid game/zombies/zombie.tscn tests/unit/test_zombie_perception.gd
git commit -m "feat: add zombie perception component"
```

---

## Task 6 — FSM `SEARCH`/`SIEGE`, integración de percepción, giro de mirada y cruce multi-estado

**Archivos:**

- Modificar: `game/zombies/zombie.gd`, `game/zombies/zombie.tscn`
- Crear: `tests/integration/test_zombie_stealth.gd`
- Modificar: `tests/integration/test_zombie_navigation.gd`, `tests/integration/test_zombie_scene.gd`, `tests/integration/test_combat_scene.gd`

**Interfaces:**

- Consume: `ZombiePerception`, `PlayerController.is_traversing()`, `Curtain`, `HouseWindow`, `NavigationLink3D`.
- Produce:
  - `Zombie.State` agrega `SEARCH` y `SIEGE` al final del enum.
  - Exports nuevos: `turn_speed = 8.0`, `siege_radius = 6.0`, `siege_wait_min = 3.0`, `siege_wait_max = 5.0`.
  - `Zombie.state` inicial `State.SIEGE`; en el primer tick de física consulta la percepción una vez (`check_now()` si está habilitada) antes de `_tick_state`, de modo que un jugador visible produce `CHASE` en ese primer tick.
  - `set_siege_anchor(point: Vector3) -> void` y `get_siege_anchor() -> Vector3`. Si no se llamó al setter, el ancla se resuelve perezosamente en el primer tick de física con `global_position` (porque `HordeDirector` asigna la posición después de `add_child`). `set_siege_anchor` invalida el punto de asedio actual y fuerza nuevo path.
  - Nodo `Gaze` (`MeshInstance3D`, caja pequeña delante de la cabeza, sin colisión).

Comportamiento exacto del FSM:

- `_is_player_visible() -> bool`: `true` si no hay percepción o `perception.enabled == false`; si no, `perception.can_see`.
- `_is_player_visible_now() -> bool`: igual pero con `perception.check_now()` cuando está habilitada.
- `CHASE`: si no ve y `has_seen` con `memory_left > 0`, navega hacia `last_seen_position` (sin atacar); si no ve y memoria expirada con `has_seen`, entra en `SEARCH`; si nunca vio (`has_seen == false`), entra en `SIEGE`. Si ve, persigue al jugador y solo entra en `WINDUP` si `_is_target_in_reach()` y visible.
- `SEARCH`: solo con `has_seen == true`; `_state_time = perception.search_duration` (fallback 3.0); navega hacia `last_seen_position`; si llega (distancia plana ≤ 0.6), se detiene y gira en el lugar; al agotarse `_state_time` entra en `SIEGE`; si ve al jugador, `CHASE`.
- `SIEGE`: si ve al jugador, `CHASE`; si no, elige un punto alcanzable aleatorio dentro de radio `siege_radius` alrededor del ancla (hasta 8 intentos con `NavigationServer3D.map_get_closest_point` y `map_get_path`; fallback: el ancla), navega hacia él y renueva punto cada `randf_range(siege_wait_min, siege_wait_max)`.
- `WINDUP`: al terminar `_state_time`, solo aplica daño si `_is_player_visible_now()`, `_is_target_in_reach()` y `_target_stats != null`; siempre pasa a `RECOVER` con `_state_time = attack_cooldown` y `_set_warning(false)`.
- `RECOVER` y `STAGGER`: al terminar, reevalúan con `_enter_state_from_perception()`: si no hay percepción o está deshabilitada → `CHASE`; si ve → `CHASE`; si `has_seen` y `memory_left > 0` → `CHASE`; si `has_seen` → `SEARCH`; si no → `SIEGE`.
- `FALL`, `TRAPPED` y salida del pozo: al aterrizar/salir usan `_enter_state_from_perception()` en vez de `_enter_chase()` directo.
- `_on_link_reached`: acepta `CHASE`, `SEARCH` y `SIEGE`; guarda `_traverse_origin_state = state` antes de pasar a `TRAVERSE`.
- `_finish_traverse`: con percepción deshabilitada → `CHASE`; si ve → `CHASE`; si el origen era `SEARCH` → `_enter_search()`; si era `SIEGE` → `_enter_siege()`; si era `CHASE` aplica la regla de memoria (`CHASE` si `has_seen and memory_left > 0`, `SEARCH` si `has_seen`, si no `SIEGE`).
- Giro: cada tick de física, si hay movimiento horizontal (`_safe_velocity` con agente o `velocity` con steering directo) gira el cuerpo hacia esa dirección a `turn_speed` rad/s; si está quieto en `WINDUP` o en `CHASE` visible, gira hacia el jugador; en `SEARCH` detenido gira a `turn_speed` rad/s. Usar `rotate_toward(rotation.y, atan2(-dir.x, -dir.z), turn_speed * delta)` para que el frente `-basis.z` apunte a `dir`. En `TRAVERSE`/`DEAD` no se gira.

- [ ] **Paso 1 — escribir tests y adaptar los existentes**

Adaptaciones obligatorias (antes de `add_child`, para aislar la percepción):

```gdscript
# En test_zombie_navigation.gd (_spawn_zombie), test_combat_scene.gd (_spawn_still_zombie)
# y test_zombie_scene.gd (_spawn_zombie), antes de add_child:
(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
```

En `test_zombie_scene.gd` agregar:

```gdscript
func test_zombie_turns_toward_player_with_gaze_mesh() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 5.0))
	zombie.rotation.y = PI
	await wait_seconds(0.6)
	var gaze := zombie.get_node_or_null("Gaze") as MeshInstance3D
	assert_not_null(gaze)
	if gaze != null:
		assert_lt(gaze.position.z, -0.2)
		assert_eq(gaze.get_child_count(), 0)
	var forward := -zombie.global_transform.basis.z
	assert_gt(forward.dot(Vector3(0.0, 0.0, -1.0)), 0.95)
	assert_gt(zombie.global_position.distance_to(player.global_position), 0.7)
```

Crear `tests/integration/test_zombie_stealth.gd` con helpers:

- `_root: Node3D` autofree en `before_each`; `_add_floor()` cuerpo estático capa 2 en `(0,-0.5,0)` tamaño `(30,1,30)`.
- `_spawn_player(at: Vector3) -> PlayerController`: instancia `player.tscn`, position, `add_child_autofree`.
- `_spawn_zombie(at: Vector3, yaw := 0.0, speed := 4.2) -> Zombie`: instancia `zombie.tscn`, asigna `position`, `rotation.y = yaw`, `speed`, añade con `add_child_autofree` y devuelve el nodo; para los tests que necesitan configurar percepción o `siege_anchor` **antes** de `add_child`, instanciar el zombie manualmente o usar un helper que reciba los valores (`memory_duration`, `search_duration`, `check_interval`, `siege_anchor`) y los aplique antes de añadirlo al árbol.
- `_add_curtain(at: Vector3) -> Curtain`: instancia `curtain.tscn` (abierta por defecto), position, agrega a `_root`.
- `_wait_for_state(zombie: Zombie, state: Zombie.State, max_frames := 240) -> bool`: bucle de `await wait_physics_frames(1)` que devuelve true al alcanzar el estado.

Tests:

- `test_zombie_born_in_siege_enters_chase_on_first_tick`: piso; jugador en `(0,0.05,-4)`; zombie en `(0,0.05,0)` mirando a `-Z`; tras `add_child_autofree` inmediato `assert_eq(zombie.state, Zombie.State.SIEGE)`; `await wait_physics_frames(1)`; `assert_eq(zombie.state, Zombie.State.CHASE)`.
- `test_blind_zombie_sieges_around_anchor_without_search`: construir piso + `NavigationRegion3D` (grupo `nav_test`, `geometry_collision_mask = 2`, misma configuración de navmesh que `test_zombie_navigation`) + `NavigationService` y esperar `navigation_ready`. Sin nodo `player` en el árbol. Instanciar zombie en `(-5,0.05,0)`, `zombie.set_siege_anchor(Vector3(5,0,0))` antes de `add_child_autofree`; assert inicial `SIEGE`, `get_siege_anchor()` ≈ `(5,0,0)`; durante 300 frames de física registrar si el estado fue `SEARCH` o `CHASE`; assert que nunca ocurrió, que el estado final es `SIEGE`, que `global_position.distance_to(Vector3(-5,0,0)) > 1.5` y que la distancia plana al ancla es `<= 7.0` (radio 6 + tolerancia de llegada 0.6 y snap); `(zombie.get_node("ZombiePerception") as ZombiePerception).has_seen == false`.
- `test_closing_curtain_loses_player_enters_search_and_reopen_reacquires`: piso; `var player := _spawn_player(Vector3(0,0.05,-4))`; `curtain := _add_curtain(Vector3(0,1.5,-2))`; zombie en `(0,0.05,0)` con `speed = 0.0`, `memory_duration = 0.3`, `search_duration = 1.0`, `check_interval = 0.05`; `var perception := zombie.get_node("ZombiePerception") as ZombiePerception`; esperar hasta `state == CHASE` y `perception.has_seen`; `curtain.interact(null)`; esperar `_wait_for_state(zombie, Zombie.State.SEARCH, 180)`; assert true y `assert_false(perception.can_see)`; `curtain.interact(null)`; esperar `_wait_for_state(zombie, Zombie.State.CHASE, 120)`; assert true.
- `test_windup_fails_if_curtain_closes_line_of_sight`: piso; `var player := _spawn_player(Vector3(0,0.05,0))`; `var stats := player.get_node("SurvivalStats") as SurvivalStats`; `curtain := _add_curtain(Vector3(0,1.5,-0.6))`; zombie en `(0,0.05,-1.2)` con `rotation.y = PI`, `speed = 0.0`, `windup_duration = 0.3`, `attack_cooldown = 1.0`; `var perception := zombie.get_node("ZombiePerception") as ZombiePerception`; esperar `_wait_for_state(zombie, Zombie.State.WINDUP, 60)`; `curtain.interact(null)`; esperar `_wait_for_state(zombie, Zombie.State.RECOVER, 120)`; assert true; `assert_eq(stats.health, stats.max_health)`; `assert_false(perception.check_now())`.
- `test_player_rope_descent_is_visible_and_vulnerable`: piso; `var player := _spawn_player(Vector3(2,1.0,0))`; `var stats := player.get_node("SurvivalStats") as SurvivalStats`; zombie en `(2,0.05,1.2)` con `rotation.y = 0.0`, `speed = 0.0`, `windup_duration = 0.05`, `attack_cooldown = 0.05`, percepción activa; `var perception := zombie.get_node("ZombiePerception") as ZombiePerception`; llamar `player.start_rope_descent(Vector3(2,1.0,0), Vector3(2,0.1,0), 0.7)`; en un bucle de hasta 180 frames mientras `player.is_traversing()`: assert `player.collision_layer == 1`, `player.collision_mask == 0`; marcar `saw_visible` si `perception.can_see` y `saw_damage` si `stats.health < stats.max_health`; al final assert `not player.is_traversing()`, `saw_visible`, `saw_damage` y `stats.health < stats.max_health`.

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_stealth.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_scene.gd
```

- [ ] **Paso 3 — implementar el FSM en `zombie.gd`**

Variables y `_ready`:

- `enum State { CHASE, WINDUP, RECOVER, STAGGER, FALL, TRAPPED, TRAVERSE, DEAD, SEARCH, SIEGE }`; `var state: State = State.SIEGE`.
- Exports nuevos `turn_speed = 8.0`, `siege_radius = 6.0`, `siege_wait_min = 3.0`, `siege_wait_max = 5.0`.
- Variables privadas: `_perception: ZombiePerception`, `_siege_anchor := Vector3.ZERO`, `_has_siege_anchor := false`, `_siege_target := Vector3.ZERO`, `_siege_has_target := false`, `_siege_wait_timer := 0.0`, `_search_turning := false`, `_traverse_origin_state: State = State.CHASE`, `_first_tick_done := false`.
- En `_ready`: `_perception = get_node_or_null("ZombiePerception") as ZombiePerception`; el resto igual.

`_physics_process(delta)`:

```gdscript
	if state == State.DEAD:
		return
	if state == State.TRAVERSE:
		return
	if not _has_siege_anchor:
		_siege_anchor = global_position
		_has_siege_anchor = true
	if not _first_tick_done:
		_first_tick_done = true
		if _perception != null and _perception.enabled:
			_perception.check_now()
	_tick_state(delta)
	# gravedad, velocidad de agente y move_and_slide como hasta ahora
	# StepClimber igual, pero en CHASE/SEARCH/SIEGE cuando use agente y choque pared
	_update_facing(delta)
	_update_fall()
```

- `set_siege_anchor(point: Vector3)`: `_siege_anchor = point`; `_has_siege_anchor = true`; `_siege_has_target = false`; `_siege_wait_timer = 0.0`; `_path_update_timer = 0.0`.
- `get_siege_anchor() -> Vector3`: `return _siege_anchor`.
- `_tick_state`: agregar casos `State.SEARCH: _tick_search(delta)` y `State.SIEGE: _tick_siege(delta)`; `_tick_recover` y `_tick_stagger` al expirar llaman `_enter_state_from_perception()`; `_tick_windup` usa `_is_player_visible_now()` antes de dañar y siempre pasa a `RECOVER`.
- `_is_player_visible()` / `_is_player_visible_now()` según Interfaces.
- Extraer de `_chase` la navegación a `_navigate_toward(destination: Vector3, delta: float) -> void` (misma lógica de path/steering directo, separación y `_has_path` actual, usando `destination` en lugar de `_target.global_position`). En la rama de path vacío con `_has_path == false`, calcular la dirección con `_steering_direction_to(destination)`: misma fórmula que `_steering_direction()` pero con `var to_destination := destination - global_position` en vez de `_target`, para que `SEARCH`/`SIEGE` sin `_target` no fallen. `_chase` queda:
  - si `_target == null`: `_stop_agent()` y return.
  - si `_is_player_visible()`: si `_is_target_in_reach()` → `_enter_windup()` y return; si no, `_navigate_toward(_target.global_position, delta)`.
  - si no ve: si `_perception != null and _perception.has_seen and _perception.memory_left > 0.0` → `_navigate_toward(_perception.last_seen_position, delta)`; elif `_perception != null and _perception.has_seen` → `_enter_search()`; else → `_enter_siege()`.
- `_enter_chase()`: conservar comportamiento actual (`target_desired_distance = 1.0`, timer 0, `_stop_agent()`), agregar `_search_turning = false`.
- `_enter_search()`: si `_perception == null or not _perception.has_seen` → `_enter_siege()` y return; si no: `state = State.SEARCH`; `_state_time = _perception.search_duration`; `_search_turning = false`; `_path_update_timer = 0.0`; `_has_path = false`; `_stop_agent()`; `_agent.target_desired_distance = 0.6`.
- `_tick_search(delta)`: si `_is_player_visible()` → `_enter_chase()` y return; `_state_time -= delta`; si `_state_time <= 0.0` → `_enter_siege()` y return; si distancia plana a `_perception.last_seen_position <= 0.6`: `_search_turning = true`; `_stop_agent()`; si no: `_search_turning = false`; `_navigate_toward(_perception.last_seen_position, delta)`.
- `_enter_siege()`: `state = State.SIEGE`; `_search_turning = false`; `_path_update_timer = 0.0`; `_has_path = false`; `_siege_has_target = false`; `_siege_wait_timer = 0.0`; `_stop_agent()`; `_agent.target_desired_distance = 0.6`.
- `_tick_siege(delta)`: si `_target != null and _is_player_visible()` → `_enter_chase()` y return. Si `not _siege_has_target`: `_siege_wait_timer = 0.0`. Luego `_siege_wait_timer -= delta`; si `_siege_wait_timer <= 0.0`: `_choose_siege_target()` y `_siege_wait_timer = randf_range(siege_wait_min, siege_wait_max)`. Si `_siege_has_target`: si distancia plana a `_siege_target <= 0.6`: `_stop_agent()`; si no: `_navigate_toward(_siege_target, delta)`.
- `_choose_siege_target()`: si `_agent.get_navigation_map().is_valid()`: hasta 8 intentos con ángulo `randf() * TAU`, radio `randf_range(0.5, siege_radius)`, candidato `_siege_anchor + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)`, `snapped := NavigationServer3D.map_get_closest_point(map, candidate)`; aceptar si distancia plana `snapped`↔`candidate <= 0.75` y `NavigationServer3D.map_get_path(map, global_position, snapped, true, 1)` no está vacío; en éxito `_siege_target = snapped`, `_siege_has_target = true`, `_path_update_timer = 0.0` y return. Fallback: `_siege_target = _siege_anchor`, `_siege_has_target = true`, `_path_update_timer = 0.0`.
- `_enter_state_from_perception()`, `_on_link_reached` con estados `[CHASE, SEARCH, SIEGE]` y `_finish_traverse` según Interfaces (usando `_traverse_origin_state`); `_update_fall`, `_trapped`, `_on_well_body_exited` usan `_enter_state_from_perception()` al volver a estado activo.
- `_update_facing(delta)`:
  - si `state == State.SEARCH and _search_turning`: `rotation.y = wrapf(rotation.y + turn_speed * delta, -PI, PI)` y return.
  - dirección de movimiento: `_safe_velocity` si `_use_agent_velocity`, si no `velocity` (solo XZ); si longitud² > 0.04: `_face_direction(motion, delta)`.
  - si no se mueve y `_target != null` y (`state == State.WINDUP` o (`state == State.CHASE` y `_is_player_visible()`)): `_face_direction(_target.global_position - global_position, delta)`.
- `_face_direction(direction: Vector3, delta: float)`: proyectar a XZ; si longitud² < 0.0001 return; `var target_yaw := atan2(-direction.x, -direction.z)`; `rotation.y = rotate_toward(rotation.y, target_yaw, turn_speed * delta)`.

- [ ] **Paso 4 — actualizar `zombie.tscn`**

Agregar `ext_resource` para `zombie_perception.gd` (si no quedó ya del Task 5) y `sub_resource` `BoxMesh` + `StandardMaterial3D` para la mirada; subir `load_steps` en consecuencia. Agregar bajo `Zombie`:

```
[node name="Gaze" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.5, -0.42)
mesh = SubResource("BoxMesh_gaze")
material_override = SubResource("StandardMaterial3D_gaze")
```

con `BoxMesh_gaze.size = Vector3(0.28, 0.1, 0.22)` y material amarillo visible (`albedo_color = Color(0.9, 0.8, 0.2, 1)`, `roughness = 0.8`). `Gaze` no lleva `CollisionShape3D`.

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_stealth.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_scene.gd
./tools/test.sh -gtest=res://tests/integration/test_combat_scene.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie.gd game/zombies/zombie.tscn tests/integration/test_zombie_stealth.gd tests/integration/test_zombie_scene.gd tests/integration/test_combat_scene.gd tests/integration/test_zombie_navigation.gd
git add tests/integration/test_zombie_stealth.gd.uid 2>/dev/null || true
git commit -m "feat: add zombie stealth, search and siege states"
```

---

## Task 7 — `is_link_enabled_at`, rechazo de links obsoletos y anclas de asedio de la horda

**Archivos:**

- Modificar: `game/navigation/navigation_service.gd`
- Modificar: `game/zombies/zombie.gd`
- Modificar: `game/zombies/horde_director.gd`
- Modificar: `tests/unit/test_navigation_service.gd`
- Modificar: `tests/integration/test_horde_director.gd`, `tests/integration/test_main_scene.gd`
- Crear: `tests/integration/test_zombie_thresholds.gd`

**Interfaces:**

- Consume: `Zombie.State.{CHASE,SEARCH,SIEGE,TRAVERSE}`, `Zombie.set_siege_anchor()`, `House` (`Thresholds`, `Links`, `SiegePoints`), `Door`, `HouseWindow`, `PlayerScene`.
- Produce:
  - `NavigationService.is_link_enabled_at(entry: Vector3, exit: Vector3, tolerance: float = 0.75) -> bool`: recorre `_links.values()`; ignora links nulos, deshabilitados o fuera del árbol; calcula `start := link.to_global(link.start_position)` y `end := link.to_global(link.end_position)`; devuelve `true` si existe un link habilitado con `entry` cerca de `start` y `exit` cerca de `end`, o con los extremos invertidos, ambos dentro de `tolerance` en distancia 3D.
  - `Zombie._is_link_enabled(entry: Vector3, exit: Vector3) -> bool`: busca `get_tree().get_first_node_in_group(NavigationService.GROUP) as NavigationService`; si no hay servicio devuelve `true`; si hay, delega en `is_link_enabled_at(entry, exit)`.
  - `Zombie._on_link_reached(details)`: además de aceptar `CHASE`/`SEARCH`/`SIEGE`, antes de guardar `_traverse_origin_state` consulta `_is_link_enabled(entry, exit)`. Si es `false`: pone `_use_agent_velocity = false`, `_agent.velocity = Vector3.ZERO`, `_safe_velocity = Vector3.ZERO`, `_agent.target_position = global_position`, `velocity.x = 0.0`, `velocity.z = 0.0`, `_has_path = false`, `_path_update_timer = 0.0` y retorna sin cambiar de estado ni tocar la forma/posición. El siguiente tick de `_navigate_toward` vuelve a fijar `_agent.target_position` al destino real y recalcula.
  - `HordeDirector._nearest_siege_anchor(from: Vector3) -> Vector3`: recorre `get_tree().get_nodes_in_group("siege_point")`, elige el `Node3D` con menor distancia horizontal (`Vector2(dx, dz).length()`) a `from`, devuelve su `global_position`; si no hay marcadores devuelve `from`. `_spawn_zombie()` calcula `var spawn_position := point.global_position + Vector3.UP * spawn_height`, llama `zombie.set_siege_anchor(_nearest_siege_anchor(point.global_position))` antes de `add_child(zombie)` y luego asigna `zombie.global_position = spawn_position`.

- [ ] **Paso 1 — escribir y adaptar los tests**

Agregar a `tests/unit/test_navigation_service.gd`:

- `test_is_link_enabled_at_requires_enabled_link_and_matching_endpoints`: montar `_make_root()` + `_add_wall_and_link(root)` + servicio; esperar `navigation_ready`; con `start := Vector3(-1.2, 0.1, 0.0)` y `end := Vector3(1.2, 0.1, 0.0)`: link inicialmente deshabilitado → `assert_false(service.is_link_enabled_at(start, end))`; `service.set_link_enabled(&"window_patio", true)` → true para `(start, end)` y `(end, start)`; true con `start + Vector3(0.2, 0.1, -0.2)` y `end + Vector3(-0.2, 0.0, 0.2)` (tolerancia por defecto); false con `entry = start + Vector3(1.0, 0.0, 0.0)` y `exit = end`; false con `Vector3.ZERO`/`Vector3(5, 0, 5)`; volver a deshabilitar → false.
- `test_is_link_enabled_at_uses_link_global_transform`: crear `parent := Node3D.new()` en `Vector3(5.0, 0.0, -3.0)` hijo de `root`; agregar `NavigationLink3D` llamado `RopeLink` con `start_position = Vector3(-1.0, 0.1, 0.0)`, `end_position = Vector3(1.0, 0.1, 0.0)`, `enabled = true`; crear servicio bajo `root` y esperar `navigation_ready`; assert true para `(Vector3(4.0, 0.1, -3.0), Vector3(6.0, 0.1, -3.0))` y `(Vector3(6.0, 0.1, -3.0), Vector3(4.0, 0.1, -3.0))`; false para los extremos locales `(-1, 0.1, 0)`/`(1, 0.1, 0)`.

Adaptar `tests/integration/test_horde_director.gd`:

- En `test_spawns_three_then_three_then_two_then_two`, tras `director.setup(clock)`: además de `assert_eq(..., 3)`, recorrer los zombies en grupo y comprobar que sus anclas son los spawns `(0, 0, 0)`, `(2, 0, 0)` y `(4, 0, 0)` de los primeros tres markers (comparar `x` ordenado y `assert_almost_eq`; `y`/`z` en `0` ±0.001). Esto cubre el fallback sin `siege_point`.
- Agregar `test_nearest_siege_point_is_assigned_as_anchor`: crear `root` autofree; crear `director: HordeDirector = HordeDirector.new()` y agregarle seis spawn markers `(0,0,0)`, `(10,0,0)`, `(20,0,0)`, `(30,0,0)`, `(40,0,0)`, `(50,0,0)` **antes** de añadirlo al árbol (para que `_ready()` los recoja); agregar a `root` seis `Marker3D` en grupo `siege_point` en `(2,0,0)`, `(8,0,0)`, `(18,0,0)`, `(33,0,0)`, `(37,0,0)`, `(52,0,0)`; añadir `director` a `root`; `clock.start_hour = 18.0`, `clock.reset()`, `director.setup(clock)`; assert 3 zombies y que sus `get_siege_anchor()` son, en orden de spawn, `(2,0,0)`, `(8,0,0)`, `(18,0,0)` (distancia < 0.01).

Adaptar `tests/integration/test_main_scene.gd`:

- En `test_main_boots_with_house_hud_and_first_wave` agregar `assert_not_null(main.get_node_or_null("HUD/Root/PromptLabel"))`; conservar `test_main_wires_interaction_prompt_to_hud`.
- Agregar `test_first_wave_anchors_at_nearest_siege_points`: instanciar Main, esperar `navigation.navigation_ready` (30 s) y `await wait_physics_frames(2)`; obtener `House`, recorrer `House/SiegePoints` y juntar los `Marker3D` en grupo `siege_point` (deben ser 6); obtener los `Marker3D` hijos de `HordeDirector` (6 spawns); para cada zombie del grupo `zombies` (3): calcular con `_nearest_point(from, points)` (distancia horizontal, helper local en el test) el spawn más cercano a `zombie.global_position`, luego el `siege_point` más cercano a ese spawn, y assert que `zombie.get_siege_anchor().distance_to(expected) < 0.01`.
- `test_no_zombies_spawn_before_navigation_is_ready` y `test_every_spawn_marker_has_a_path_to_the_player` siguen sin cambios.

Crear `tests/integration/test_zombie_thresholds.gd`:

```gdscript
extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const ZombieScene := preload("res://game/zombies/zombie.tscn")
const PlayerScene := preload("res://game/player/player.tscn")

var _root: Node3D
var _house: House
var _service: NavigationService

func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)

func _spawn_house_world() -> void:
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)

func _spawn_target(position: Vector3) -> Node3D:
	var target := Node3D.new()
	target.position = position
	target.add_to_group("player")
	_root.add_child(target)
	return target

func _spawn_zombie(position: Vector3, perception_enabled := false) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	if not perception_enabled:
		(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = false
	_root.add_child(zombie)
	return zombie

func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	_root.add_child(player)
	return player

func _wait_for_state(zombie: Zombie, state: Zombie.State, max_frames := 240) -> bool:
	for frame in max_frames:
		await wait_physics_frames(1)
		if zombie.state == state:
			return true
	return false
```

Tests (todos con `await` de frames de física; en los de cruce, romper el bucle cuando `state == CHASE`/`SIEGE` tras ver `TRAVERSE` o al detectar la condición):

- `test_closed_door_blocks_and_opening_allows_traverse`: `_spawn_house_world()`; `from := Vector3(-7.0, 0.1, 3.6)`, `to := Vector3(-7.0, 0.1, -2.0)`; `assert_false(_service.is_reachable(from, to))`; `door := _house.get_node("Thresholds/DoorSouth") as Door`; `door.interact(null)`; `await wait_physics_frames(3)`; assert link `Links/DoorSouthLink.enabled` true y `_service.is_reachable(from, to)` true; `_spawn_target(Vector3(-7.0, 0.1, -3.5))`; `zombie := _spawn_zombie(Vector3(-7.0, 0.05, 4.5))`; en hasta 600 frames marcar `saw_traverse` cuando `state == TRAVERSE` y parar al ver `saw_traverse and state == CHASE and zombie.global_position.z < 1.0`; assert `saw_traverse` y `zombie.global_position.z < 1.0`.
- `test_closed_window_blocks_and_opening_allows_traverse`: `_spawn_house_world()`; `from := Vector3(3.0, 0.1, -1.4)`, `to := Vector3(-2.0, 0.1, -1.4)`; `assert_false(_service.is_reachable(from, to))`; `window := _house.get_node("Thresholds/WindowLower") as HouseWindow`; `window.interact(null)`; `await wait_physics_frames(3)`; assert link `Links/WindowPatioLink.enabled` true e `is_reachable` true; `_spawn_target(Vector3(-2.0, 0.1, -1.4))`; `zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))`; bucle hasta 600 frames con `saw_traverse` y `saw_traverse and state == CHASE and zombie.global_position.x < -0.5`; assert ambos.
- `test_search_zombie_crosses_enabled_link_and_resumes_search`: `_spawn_house_world()`; abrir `DoorSouth` (`interact(null)`) y `await wait_physics_frames(3)`; `player := _spawn_player(Vector3(-7.0, 0.1, -1.0))`; instanciar zombie manualmente antes de `add_child`: `zombie.position = Vector3(-7.0, 0.05, 4.6)`, `zombie.speed = 2.0`, `perception := zombie.get_node("ZombiePerception") as ZombiePerception`, `perception.memory_duration = 0.2`, `perception.search_duration = 5.0`, `perception.check_interval = 0.05`, `_root.add_child(zombie)`; esperar hasta 60 frames a `perception.has_seen and zombie.state == Zombie.State.CHASE`; ocultar jugador con `player.global_position = Vector3(-7.0, 0.1, -25.0)`; `var entered_search: bool = await _wait_for_state(zombie, Zombie.State.SEARCH, 180)`; `assert_true(entered_search)`; bucle 600 frames: marcar `saw_traverse` si `state == TRAVERSE`, y parar con `resumed = true` si `saw_traverse and state == SEARCH`; assert `saw_traverse`, `resumed`, `zombie.global_position.z < 1.0`.
- `test_siege_zombie_crosses_enabled_link_and_resumes_siege`: `_spawn_house_world()`; abrir `DoorSouth` y esperar 3 frames; sin jugador en el árbol, instanciar zombie con `position = Vector3(-7.0, 0.05, 4.2)`, `siege_radius = 0.6`, `set_siege_anchor(Vector3(-7.0, 0.0, -1.0))`, `_root.add_child(zombie)`; assert inicial `state == SIEGE` y `get_siege_anchor().distance_to(Vector3(-7.0, 0.0, -1.0)) < 0.01`; bucle 600 frames: marcar `saw_traverse` y `saw_search` (`state == SEARCH`), parar con `resumed_siege = true` si `saw_traverse and state == SIEGE`; assert `saw_traverse`, `resumed_siege`, `not saw_search`, `not (zombie.get_node("ZombiePerception") as ZombiePerception).has_seen`, `zombie.global_position.z < 1.0`.
- `test_stale_link_reached_is_rejected_and_repaths`: `_spawn_house_world()`; abrir `DoorSouth` y esperar 3 frames; `_spawn_target(Vector3(-7.0, 0.1, -3.5))`; `zombie := _spawn_zombie(Vector3(-7.0, 0.05, 4.5))`; `await wait_physics_frames(2)`; `assert_eq(zombie.state, Zombie.State.CHASE)`; cerrar `DoorSouth` (`interact(null)`) y `await wait_physics_frames(3)`; `link := _house.get_node("Links/DoorSouthLink") as NavigationLink3D`; `assert_false(link.enabled)`; `entry := link.to_global(link.start_position)`, `exit := link.to_global(link.end_position)`; llamar `zombie._on_link_reached({"link_entry_position": entry, "link_exit_position": exit})`; assert inmediato `state == CHASE`, `_traverse_tween == null`, `_has_path == false`, `_path_update_timer == 0.0` (±0.001), `(zombie.get_node("CollisionShape3D") as CollisionShape3D).disabled == false`; `await wait_physics_frames(2)`; assert `zombie._agent.target_position.distance_to(Vector3(-7.0, 0.1, -3.5)) < 0.6`; en 180 frames assert que nunca hay `TRAVERSE` y `zombie.global_position.z > 1.5`.
- `test_closing_window_while_zombie_approaches_does_not_cross`: `_spawn_house_world()`; abrir `WindowLower` y esperar 3 frames; `_spawn_target(Vector3(-2.0, 0.1, -1.4))`; `zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))`; esperar hasta 240 frames a que `zombie.global_position.x < 2.4`; assert `zombie.state == CHASE`; `window.interact(null)`; assert `(_house.get_node("Links/WindowPatioLink") as NavigationLink3D).enabled == false`; en 240 frames marcar `saw_traverse` si `state == TRAVERSE`; assert `not saw_traverse` y `zombie.global_position.x > 0.3`.

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_navigation_service.gd
./tools/test.sh -gtest=res://tests/integration/test_horde_director.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_thresholds.gd
```

- [ ] **Paso 3 — implementar `NavigationService`, rechazo en `Zombie` y anclas en `HordeDirector`**

En `game/navigation/navigation_service.gd`, después de `set_link_cost`, agregar:

```gdscript
func is_link_enabled_at(entry: Vector3, exit: Vector3, tolerance: float = 0.75) -> bool:
	for node in _links.values():
		var link := node as NavigationLink3D
		if link == null or not link.enabled or not link.is_inside_tree():
			continue
		var start := link.to_global(link.start_position)
		var end := link.to_global(link.end_position)
		var direct := (
			entry.distance_to(start) <= tolerance and exit.distance_to(end) <= tolerance
		)
		var reverse := (
			entry.distance_to(end) <= tolerance and exit.distance_to(start) <= tolerance
		)
		if direct or reverse:
			return true
	return false
```

En `game/zombies/zombie.gd`:

- Agregar antes de `_on_link_reached`:

```gdscript
func _is_link_enabled(entry: Vector3, exit: Vector3) -> bool:
	var service := get_tree().get_first_node_in_group(NavigationService.GROUP) as NavigationService
	if service == null:
		return true
	return service.is_link_enabled_at(entry, exit)
```

- En `_on_link_reached(details)`, después de obtener `entry` y `exit` y antes de `_traverse_origin_state = state`, insertar:

```gdscript
	if not _is_link_enabled(entry, exit):
		_use_agent_velocity = false
		_agent.velocity = Vector3.ZERO
		_safe_velocity = Vector3.ZERO
		_agent.target_position = global_position
		velocity.x = 0.0
		velocity.z = 0.0
		_has_path = false
		_path_update_timer = 0.0
		return
```

En `game/zombies/horde_director.gd`:

- Agregar:

```gdscript
func _nearest_siege_anchor(from: Vector3) -> Vector3:
	var best := from
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("siege_point"):
		var marker := node as Node3D
		if marker == null:
			continue
		var offset := Vector2(
			marker.global_position.x - from.x, marker.global_position.z - from.z
		)
		var distance := offset.length()
		if distance < best_distance:
			best_distance = distance
			best = marker.global_position
	return best
```

- Reemplazar el final de `_spawn_zombie()` desde `var zombie` por:

```gdscript
	var spawn_position := point.global_position + Vector3.UP * spawn_height
	var zombie: Zombie = zombie_scene.instantiate()
	zombie.set_siege_anchor(_nearest_siege_anchor(point.global_position))
	add_child(zombie)
	zombie.global_position = spawn_position
```

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_navigation_service.gd
./tools/test.sh -gtest=res://tests/integration/test_horde_director.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_thresholds.gd
./tools/test.sh -gtest=res://tests/integration/test_main_scene.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/navigation/navigation_service.gd game/zombies/zombie.gd game/zombies/horde_director.gd tests/unit/test_navigation_service.gd tests/integration/test_horde_director.gd tests/integration/test_main_scene.gd tests/integration/test_zombie_thresholds.gd
git add tests/integration/test_zombie_thresholds.gd.uid 2>/dev/null || true
git commit -m "feat: guard threshold links and anchor horde sieges"
```

---

## Task 8 — Gate del corte B y playtest

**Archivos:**

- Crear: `docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md`

**Interfaces:**

- Consume: todo el corte B. No produce código nuevo.

- [ ] **Paso 1 — crear la plantilla del playtest**

Crear `docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md` (se llena después de jugar):

```markdown
# Playtest — MVP-1 corte B "Interacción, stealth y soga" (2026-12-19)

- **Build:** <commit>
- **Tester:** <name>
- **Godot:** 4.8 stable, Forward+
- **Duración:** <minutos>
- **Resultado:** <muerte / amanecer>

## Qué se probó

- Puerta sur, puerta interior, ventana inferior, ventana superior, cortina superior y soga.
- Interacción con E desde ambas caras y prompt del HUD.
- Links dinámicos de puertas/ventanas y cruce TRAVERSE de la horda.
- Percepción (cono, línea de visión, memoria), SEARCH y SIEGE de la horda.
- Descenso por soga visible y vulnerable.
- Navegación, pozo, patio, escalera y combate de los cortes previos.

## Checklist

- [ ] El prompt aparece al mirar un asa desde ambas caras y desaparece al no apuntar.
- [ ] E abre/cierra puerta sur y puerta interior; la hoja y el link cambian a la vez.
- [ ] La puerta cerrada bloquea zombies y visión; la abierta deja pasar a la horda con un paso legible (~0,4 s).
- [ ] La ventana inferior funciona igual desde dentro y desde el patio.
- [ ] La ventana superior y la cortina se operan desde el interior; la soga se ve y solo se usa con la ventana abierta.
- [ ] La cortina cerrada corta la visión del zombie; al abrirla vuelve a detectar al jugador.
- [ ] Un zombie que pierde al jugador va a la última posición, busca y luego merodea cerca de la casa/patio; no se congela ni se queda en el spawn.
- [ ] Si una puerta/ventana se cierra mientras un zombie se acerca, no cruza y recalcula su ruta.
- [ ] Durante el descenso por soga no se ataca/empuja/interactúa, pero el zombie puede ver y golpear al jugador.
- [ ] La horda no atraviesa paredes cerradas ni umbrales sin link.
- [ ] Navegación, pozo, patio, escalera y combate de cortes previos siguen funcionando.
- [ ] 10 zombies a 60 FPS (o al menos 30).
- [ ] Sin audio: se anota si el feedback visual (prompt, Gaze, puertas, cortina) alcanza.

## Resultado

- **Funcionó:**
- **Confundió:**
- **Rompió:**
- **Se corta / se cambia:**
- **Nota de feel (1–5):**
- **Decisión:** <iterar feel/números / pasar al corte C>
```

- [ ] **Paso 2 — jugar el corte B**

```bash
./.tools/godot/godot --path .
```

Jugar al menos una partida completa: abrir/cerrar puertas y ventanas desde ambas caras, cerrar la cortina con un zombie persiguiendo, esconderse el tiempo suficiente para ver `SEARCH` y `SIEGE`, y bajar por la soga con un zombie cerca. Anotar solo lo observado; no rebalancear números durante la primera partida.

- [ ] **Paso 3 — verificación final**

```bash
./tools/check.sh
git status --short
```

Criterio de salida del corte B:

- `./tools/check.sh` verde con todos los tests nuevos y adaptados (sin tests omitidos ni relajados).
- El juego arranca desde `main.tscn`, el HUD muestra prompts y la primera oleada aparece solo tras `navigation_ready`.
- Puertas/ventanas cerradas bloquean rutas y visión; abiertas habilitan el link y permiten `TRAVERSE`; la soga es one-way y visible/vulnerable.
- El playtest está lleno y commiteado.

```bash
git add docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md
git commit -m "docs: record the slice B interaction playtest"
```

Si el playtest pide cambios de feel o de números, se abren tasks nuevos en este plan y no se toca el corte C hasta cerrarlos.

---

## Self-review del plan

### Cobertura de la especificación

- [x] Interacción con `E`, prompt del HUD y áreas desde ambas caras: Tasks 1, 2 y 3.
- [x] Puerta sur, puerta interior, ventana inferior, ventana superior, cortina y soga con estados iniciales y links: Tasks 2, 3 y 4.
- [x] Bloqueadores de navmesh en capa 8, grupos correctos (incluido `nav_upper`), `geometry_collision_mask = 2 | 8` y geometría 39/10: Task 4.
- [x] Seis `SiegePoints` alcanzables y asignación del ancla más cercana al spawn con fallback: Tasks 4 y 7.
- [x] `ZombiePerception` (rango, cono, vertical, LOS con capas 1/2/32, memoria, `enabled = false`, `check_interval`): Task 5.
- [x] FSM con `SEARCH`/`SIEGE`, nacimiento en `SIEGE`, primer tick con `check_now()`, `WINDUP` sin daño si se pierde visión, `Gaze` y giro a 8 rad/s: Task 6.
- [x] `TRAVERSE` en `CHASE`/`SEARCH`/`SIEGE`, retoma del estado de origen y rechazo de link deshabilitado con `is_link_enabled_at`/repath: Tasks 6 y 7.
- [x] Soga del jugador con tween 0.2 s + descenso, capa 1 conservada, `collision_mask = 0`, bloqueo de input/combate/interacción y cooldown corriendo: Tasks 3 y 6.
- [x] Adaptaciones de tests existentes sin borrar ni silenciar aserciones: Tasks 4, 5, 6 y 7.
- [x] Gate por task, gate final y playtest: todas las tasks y Task 8.

### Escaneo de placeholders y consistencia

- [x] Sin `TODO`, `TBD`, “implementar después” ni pasos sin archivo/interfaz concreto.
- [x] Nombres y firmas consistentes: `Interactable`, `InteractionSensor`, `Door`, `HouseWindow`, `Curtain`, `Rope`, `PlayerController.is_traversing()`, `start_rope_descent()`, `ZombiePerception`, `Zombie.State.{SEARCH,SIEGE}`, `set_siege_anchor()`, `get_siege_anchor()`, `NavigationService.is_link_enabled_at()`, `HUD.bind_interaction()`.
- [x] Valores de geometría, links, bloqueadores y `SiegePoints` coinciden con la spec aprobada y los paths verificados.
- [x] Cada task termina con tests, `./tools/check.sh` y un commit; no se implementa antes de la aprobación del desarrollador.

### Revisión de los tests del Review Focus

- Interacción desde la cara oculta o a través de pared: `test_interaction_sensor.gd` y `test_door.gd`/`test_house_window.gd` (Tasks 1–2).
- Cierre de umbral antes de `TRAVERSE` y cruce ya iniciado: `test_zombie_thresholds.gd` y tests de `TRAVERSE`/daño/muerte en `test_zombie_navigation.gd` (Tasks 6–7).
- `WINDUP` sin visión: `test_windup_fails_if_curtain_closes_line_of_sight` (Task 6).
- Soga visible/vulnerable y gating de combate: `test_player_traversal.gd` y `test_player_rope_descent_is_visible_and_vulnerable` (Tasks 3 y 6).
- Aislamiento sin percepción y sin `NavigationService`: adaptaciones con `enabled = false`, `test_blind_zombie_sieges_around_anchor_without_search` y `_is_link_enabled` con fallback (Tasks 6 y 7).



## Task 9 — Soga ascendible scripteada (addendum post-playtest)

> Cambio pedido por el desarrollador el 2026-12-26 tras el playtest del corte B: además de bajar, la soga permite subir desde el patio con `E`, con las mismas garantías que el descenso y sin trepado libre. Actualiza la sección Soga del spec.

**Archivos:**

- Modificar: `game/interaction/interactable.gd`, `game/interaction/interaction_sensor.gd`, `game/interaction/rope.gd`, `game/interaction/rope.tscn`, `game/player/player_controller.gd`
- Tests: `tests/unit/test_rope.gd`, `tests/unit/test_player_traversal.gd`, `tests/integration/test_house_interactions.gd`, `tests/integration/test_rope_access.gd`

**Interfaces:**

- `Interactable.get_prompt_for(player: Node3D) -> String` devuelve `get_prompt()` por defecto; `InteractionSensor` arma el prompt con `target.get_prompt_for(_player)`.
- `Rope`: export `landing_path: NodePath = ^"Landing"`; nodo `Landing` (`Marker3D`) local `(-2.1, 0, 0)` → mundo `(-0.9, 3.0, -1.4)`. Caja de interacción `(0.4, 3.8, 0.4)` local `(0, -0.9, 0)` → mundo `y 0.2..4.0`. `RopeMesh` ya llega a `y = 3.9`.
- `Rope.get_prompt_for(player)`: ventana cerrada → `""`; jugador lado bajo (`y <= top.y - 1.5`) → `"Climb rope"`; resto → `"Descend rope"`. `get_prompt()` sigue devolviendo `"Descend rope"` o `""`.
- `Rope.can_interact(player)`: ventana abierta, no traversando; lado alto (`y >= top.y - 0.5`) requiere `start_rope_descent`; lado bajo (`y <= top.y - 1.5`) requiere `Landing` y `start_rope_ascent`; entre ambos, `false`.
- `Rope.interact(player)`: lado alto → `player.call("start_rope_descent", top, bottom, duration)`; lado bajo → `player.call("start_rope_ascent", bottom, top, landing, duration)`.
- `PlayerController.start_rope_ascent(bottom, top, landing, duration)`: mismo bloqueo que el descenso (`collision_layer = 1`, `collision_mask = 0`, `InteractionSensor.enabled = false`, input/combate bloqueados por `_traversing`); tween `bottom` (0.2 s) → `top` (`maxf(duration - 0.2, 0.01)`) → `landing` (0.2 s); al terminar restaura `collision_mask = 6`, `interaction.enabled = true` y emite `traversal_finished`. Compartir `_begin_traversal()` y `_finish_traversal()` con el descenso.

- [ ] **Paso 1 — tests rojos**

`tests/unit/test_rope.gd`: `StubPlayer` suma `start_rope_ascent(bottom, top, landing, duration)` que registra en `ascents` y marca `traversing`. Reemplazar `test_patio_player_cannot_use_rope_when_window_is_open` por `test_patio_player_climbs_when_window_is_open`: con ventana abierta y jugador en `(1.2, 0.1, -1.4)`, `can_interact` true, `get_prompt_for` `"Climb rope"`, `interact` registra un ascenso con `bottom (1.2, 0.1, -1.4)`, `top (1.2, 3.0, -1.4)`, `landing (-0.9, 3.0, -1.4)`, `duration 1.4`, y `traversing` true. Agregar `test_player_between_floors_cannot_use_rope`: con ventana abierta y jugador en `(1.2, 2.0, -1.4)`, `can_interact` false. Mantener los tests de ventana cerrada, descenso y traversando.

`tests/integration/test_house_interactions.gd`: `StubPlayer` suma `start_rope_ascent(...)`; `test_thresholds_are_wired_with_positions_and_initial_states` asserta `Landing` en `(-0.9, 3.0, -1.4)`; `test_rope_resolves_window_upper` con ventana abierta y stub en `(1.2, 0.1, -1.4)` asserta `can_interact` true y `get_prompt_for(stub) == "Climb rope"`; luego stub en `(1.2, 3.0, -1.4)` → `can_interact` true y prompt `"Descend rope"`, conservando los asserts de traversando y ventana cerrada.

`tests/integration/test_rope_access.gd`: reemplazar `test_patio_cannot_use_rope_even_with_window_open` por `test_patio_player_aims_at_rope_and_climbs_with_interact`: jugador en `(1.2, 0.05, -2.2)`, ventana abierta, mirar `(1.2, 1.5, -1.4)`, esperar 3 frames de física; sensor.target == `_rope`, prompt `"Climb rope"`; enviar `E`, `is_traversing()` true; esperar `traversal_finished` (5 s) y assertar posición a menos de 0.25 m de `(-0.9, 3.0, -1.4)`.

`tests/unit/test_player_traversal.gd`: `test_ascent_moves_player_to_landing_restores_mask_and_emits_signal`: `start_rope_ascent((0, 0.5, 0), (0, 3.0, 0), (-1.0, 3.0, 0), 0.4)` deja `is_traversing()`, `collision_layer == 1`, `collision_mask == 0`, sensor deshabilitado y `combat.try_attack()`/`try_shove()` falsos; al terminar `traversal_finished` una vez, posición a menos de 0.2 m de `(-1.0, 3.0, 0)`, `collision_mask == 6`, `collision_layer == 1`, sensor habilitado.

Correr los archivos afectados y ver los tests nuevos fallar por API faltante.

- [ ] **Paso 2 — implementar** los cambios mínimos de Interfaces y ver los mismos tests pasar.

- [ ] **Paso 3 — verificación final**

```bash
./.venv/bin/gdformat game tests
./tools/check.sh
git status --short
```

Gate verde y commit:

```bash
git add game/interaction/interactable.gd game/interaction/interaction_sensor.gd game/interaction/rope.gd game/interaction/rope.tscn game/player/player_controller.gd tests/unit/test_rope.gd tests/unit/test_player_traversal.gd tests/integration/test_house_interactions.gd tests/integration/test_rope_access.gd
git commit -m "feat: allow scripted rope ascent from the patio"
```
