# Plan de implementación — MVP-0 "La horda"

- **Estado:** listo para ejecutar
- **Fecha:** 2026-12-13
- **Diseño aprobado:** [`../specs/2026-12-13-mvp0-la-horda-design.md`](../specs/2026-12-13-mvp0-la-horda-design.md)
- **Spec:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Rama:** `feat/mvp0-la-horda`
- **Gate:** no se pasa a MVP-1 hasta jugar la noche completa y llenar el playtest.

## Cómo ejecutar este plan

- Un task por sesión de trabajo. Cada task termina con `./tools/check.sh` verde y un commit.
- TDD: escribir el test que falla, verlo fallar, implementar, verlo pasar. Los tasks de
  refactor y de escena se apoyan en los tests existentes o en tests nuevos indicados.
- No borrar, silenciar ni marcar tests como pendientes para llegar a verde.
- GDScript tipado, tabs, `snake_case`, `PascalCase` para clases. Nada de lógica de gameplay
  en `_process` si puede ir en `_physics_process`.
- Todo texto visible usa `tr()` con la frase inglesa como clave; así el fallback sin CSV ya
  se lee bien. Los `.csv` llegan post-MVP.
- Si `gdformat --check` falla: `.venv/bin/gdformat game tests`, y repetir `./tools/check.sh`.
- No tocar `addons/`, no agregar dependencias, no cambiar la versión de Godot.
- Commits convencionales; el mensaje indicado en cada task es el que se usa.
- Si un test de escena queda flaky, primero se arregla la espera (`wait_physics_frames`),
  nunca se relaja el assert.

## Orden y dependencias

```
rama
 └─ inputs + arena + máscaras
     └─ StepClimber
         └─ SurvivalStats
             └─ sprint del jugador
                 └─ MeleeArc
                     └─ Zombie (chase/ataque/muerte)
                         └─ PlayerCombat + bate
                                 └─ WavePlan
                                     └─ HordeDirector
                                         └─ GameSession
                                             └─ DayNightLighting
                                                 └─ HUD
                                                     └─ Main + fin de partida
                                                         └─ playtest
```

Cada task deja el juego booteable. Los tests de integración de combate llegan recién cuando
existen el zombie y el combate; hasta entonces se prueba lógica pura y escenas aisladas.

---

## Task 0 — Rama y línea base

**Archivos:** ninguno.

1. Crear la rama:
   ```bash
   git switch -c feat/mvp0-la-horda
   ```
2. Correr la línea base:
   ```bash
   ./tools/check.sh
   ```
3. Esperado: 27 tests, 54 asserts, 0 fallos, sin errores de parseo.
4. Si algo falla, detenerse y arreglarlo antes de tocar gameplay.

**Commit:** no hay commit en este task.

---

## Task 1 — Inputs, arena sin `CrateHigh` y máscaras

**Archivos:**

- `project.godot`
- `game/levels/graybox_room.tscn`
- `game/player/player.tscn`
- `tests/unit/test_project_setup.gd` (nuevo)

**Paso 1 — test que falla**

Crear `tests/unit/test_project_setup.gd`:

```gdscript
extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const RoomScene := preload("res://game/levels/graybox_room.tscn")


func test_combat_and_restart_actions_exist() -> void:
	assert_true(InputMap.has_action("attack"))
	assert_true(InputMap.has_action("shove"))
	assert_true(InputMap.has_action("restart"))


func test_camera_toggle_uses_c() -> void:
	var events := InputMap.action_get_events("toggle_camera")
	assert_eq(events.size(), 1)
	var key := events[0] as InputEventKey
	assert_not_null(key)
	assert_eq(key.physical_keycode, KEY_C)


func test_player_collides_with_world_and_zombies() -> void:
	var player: PlayerController = PlayerScene.instantiate()
	assert_eq(player.collision_layer, 1)
	assert_eq(player.collision_mask, 6)
	player.free()


func test_room_has_no_high_crate() -> void:
	var room: Node3D = RoomScene.instantiate()
	assert_null(room.get_node_or_null("CrateHigh"))
	room.free()
```

Correr `./tools/test.sh -gtest=res://tests/unit/test_project_setup.gd` y verlo fallar.

**Paso 2 — acciones en `project.godot`**

Agregar al final de `[input]`, después de `pause`, estos tres bloques. Los mouse buttons usan
`"device": -1`; `button_index` 1 es izquierdo y 2 es derecho. `restart` es la tecla R física
(código 82).

```ini
attack={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,
"resource_local_to_scene": false,
"resource_name": "",
"device": -1,
"window_id": 0,
"alt_pressed": false,
"shift_pressed": false,
"ctrl_pressed": false,
"meta_pressed": false,
"button_mask": 0,
"position": Vector2(0, 0),
"global_position": Vector2(0, 0),
"factor": 1.0,
"button_index": 1,
"canceled": false,
"pressed": false,
"double_click": false,
"script": null
)]
}
shove={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,
"resource_local_to_scene": false,
"resource_name": "",
"device": -1,
"window_id": 0,
"alt_pressed": false,
"shift_pressed": false,
"ctrl_pressed": false,
"meta_pressed": false,
"button_mask": 0,
"position": Vector2(0, 0),
"global_position": Vector2(0, 0),
"factor": 1.0,
"button_index": 2,
"canceled": false,
"pressed": false,
"double_click": false,
"script": null
)]
}
restart={
"deadzone": 0.2,
"events": [Object(InputEventKey,
"resource_local_to_scene": false,
"resource_name": "",
"device": 0,
"window_id": 0,
"alt_pressed": false,
"shift_pressed": false,
"ctrl_pressed": false,
"meta_pressed": false,
"pressed": false,
"keycode": 0,
"physical_keycode": 82,
"key_label": 0,
"unicode": 0,
"location": 0,
"echo": false,
"script": null
)]
}
```

**Paso 3 — cámara y arena**

En `project.godot`, cambiar la tecla de `toggle_camera` de V (`physical_keycode` 86) a C
(`physical_keycode` 67). El diseño aprobado y la pista de controles usan C; V era el atajo
provisional del graybox.

En `game/levels/graybox_room.tscn`, borrar el bloque completo del nodo `CrateHigh` (la caja
de 1 m sobre `CrateLow`, a 2 m de altura). `CrateLow` se queda como cobertura.

**Paso 4 — máscara del jugador**

En `game/player/player.tscn`, cambiar:

```ini
collision_mask = 2
```

por:

```ini
collision_mask = 6
```

Capa 1 = jugador, capa 2 = mundo, capa 4 = zombies. El jugador debe colisionar con 2 + 4.

**Paso 5 — verificar y commitear**

```bash
./tools/check.sh
git add project.godot game/levels/graybox_room.tscn game/player/player.tscn tests/unit/test_project_setup.gd
git add tests/unit/test_project_setup.gd.uid 2>/dev/null || true
git commit -m "feat: prepare arena and input for horde combat"
```

---

## Task 2 — `StepClimber` compartido

**Archivos:**

- `game/core/step_climber.gd` (nuevo)
- `game/player/player_controller.gd`
- `tests/unit/test_step_climber.gd` (nuevo)

**Paso 1 — test que falla**

`tests/unit/test_step_climber.gd`:

```gdscript
extends GutTest


func test_zero_motion_does_not_move_body() -> void:
	var body: CharacterBody3D = autofree(CharacterBody3D.new())
	var start := body.global_position
	assert_false(StepClimber.try_step_up(body, Vector3.ZERO, 0.25, 0.4))
	assert_eq(body.global_position, start)
```

**Paso 2 — implementar el helper**

`game/core/step_climber.gd`:

```gdscript
class_name StepClimber
extends RefCounted


static func try_step_up(
	body: CharacterBody3D, motion: Vector3, step_height: float, step_forward: float
) -> bool:
	if motion.length_squared() < 0.0001:
		return false
	var start := body.global_transform
	var direction := Vector3(motion.x, 0.0, motion.z).normalized()
	var forward := direction * (motion.length() + step_forward)
	body.global_position.y += step_height
	if body.move_and_collide(forward, true) != null:
		body.global_transform = start
		return false
	body.global_position += forward
	var from := body.global_position + Vector3.UP * 0.05
	var to := body.global_position - Vector3.UP * (step_height + 0.05)
	var query := PhysicsRayQueryParameters3D.create(from, to, body.collision_mask)
	query.exclude = [body.get_rid()]
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		body.global_transform = start
		return false
	body.global_position = hit.position
	return true
```

**Paso 3 — usar el helper en el jugador**

En `player_controller.gd`, borrar `_try_step_up()` completa y reemplazar la llamada:

```gdscript
	if is_on_floor() and is_on_wall():
		StepClimber.try_step_up(self, direction * speed * delta, step_height, step_forward)
```

**Paso 4 — verificar**

Los tests existentes de escalón bajo y escalón alto son la regresión del refactor:

```bash
./tools/test.sh -gtest=res://tests/integration/test_player_scene.gd
./tools/check.sh
```

**Commit:**

```bash
git add game/core/step_climber.gd game/player/player_controller.gd tests/unit/test_step_climber.gd
git add game/core/step_climber.gd.uid tests/unit/test_step_climber.gd.uid 2>/dev/null || true
git commit -m "refactor: share step-up between character bodies"
```

---

## Task 3 — `SurvivalStats`

**Archivos:**

- `game/survival/survival_stats.gd` (nuevo)
- `tests/unit/test_survival_stats.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/unit/test_survival_stats.gd`:

```gdscript
extends GutTest


func _stats() -> SurvivalStats:
	var stats: SurvivalStats = autofree(SurvivalStats.new())
	stats.reset()
	return stats


func test_reset_restores_full_health_and_stamina() -> void:
	var stats := _stats()
	stats.damage(30.0)
	stats.spend_stamina(40.0)
	stats.reset()
	assert_eq(stats.health, 100.0)
	assert_eq(stats.stamina, 100.0)
	assert_false(stats.is_dead())


func test_damage_reduces_health_and_emits() -> void:
	var stats := _stats()
	var health_events: Array[Vector2] = []
	var damage_events: Array[float] = []
	stats.health_changed.connect(
		func(health: float, maximum: float) -> void:
			health_events.append(Vector2(health, maximum))
	)
	stats.damaged.connect(func(amount: float) -> void: damage_events.append(amount))
	stats.damage(25.0)
	assert_eq(stats.health, 75.0)
	assert_eq(health_events.size(), 1)
	assert_eq(health_events[0], Vector2(75.0, 100.0))
	assert_eq(damage_events.size(), 1)
	assert_eq(damage_events[0], 25.0)


func test_health_does_not_regenerate() -> void:
	var stats := _stats()
	stats.damage(10.0)
	stats.tick(10.0)
	assert_eq(stats.health, 90.0)


func test_death_emits_once_and_ignores_further_damage() -> void:
	var stats := _stats()
	var deaths: Array[int] = [0]
	stats.died.connect(func() -> void: deaths[0] += 1)
	stats.damage(100.0)
	stats.damage(50.0)
	assert_true(stats.is_dead())
	assert_eq(stats.health, 0.0)
	assert_eq(deaths[0], 1)


func test_spend_stamina_succeeds_with_enough_stamina() -> void:
	var stats := _stats()
	assert_true(stats.spend_stamina(16.0))
	assert_eq(stats.stamina, 84.0)


func test_spend_stamina_is_rejected_without_enough_stamina() -> void:
	var stats := _stats()
	assert_false(stats.spend_stamina(101.0))
	assert_eq(stats.stamina, 100.0)


func test_stamina_waits_for_delay_then_regenerates() -> void:
	var stats := _stats()
	stats.spend_stamina(50.0)
	stats.tick(0.79)
	assert_eq(stats.stamina, 50.0)
	stats.tick(0.01)
	assert_eq(stats.stamina, 50.0)
	stats.tick(1.0)
	assert_almost_eq(stats.stamina, 70.0, 0.001)


func test_sprint_drain_clamps_at_zero_and_delays_regeneration() -> void:
	var stats := _stats()
	stats.drain_stamina(12.0)
	assert_eq(stats.stamina, 88.0)
	stats.drain_stamina(200.0)
	assert_eq(stats.stamina, 0.0)
	stats.tick(0.8)
	assert_eq(stats.stamina, 0.0)
	stats.tick(0.5)
	assert_almost_eq(stats.stamina, 10.0, 0.001)
```

Correr y verlos fallar por clase inexistente.

**Paso 2 — implementar**

`game/survival/survival_stats.gd`:

```gdscript
class_name SurvivalStats
extends Node

signal health_changed(health: float, max_health: float)
signal stamina_changed(stamina: float, max_stamina: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regeneration: float = 20.0
@export var stamina_regeneration_delay: float = 0.8
@export var sprint_drain: float = 12.0

var health: float = 100.0
var stamina: float = 100.0
var _regeneration_delay_left: float = 0.0
var _dead: bool = false


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	tick(delta)


func reset() -> void:
	_dead = false
	health = max_health
	stamina = max_stamina
	_regeneration_delay_left = 0.0
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)


func damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	damaged.emit(amount)
	if health <= 0.0:
		_dead = true
		died.emit()


func spend_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if _dead or stamina < amount:
		return false
	stamina -= amount
	_regeneration_delay_left = stamina_regeneration_delay
	stamina_changed.emit(stamina, max_stamina)
	return true


func drain_stamina(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	stamina = maxf(stamina - amount, 0.0)
	_regeneration_delay_left = stamina_regeneration_delay
	stamina_changed.emit(stamina, max_stamina)


func tick(delta: float) -> void:
	if _dead or delta <= 0.0:
		return
	if _regeneration_delay_left > 0.0:
		_regeneration_delay_left = maxf(_regeneration_delay_left - delta, 0.0)
		return
	if stamina < max_stamina:
		stamina = minf(stamina + stamina_regeneration * delta, max_stamina)
		stamina_changed.emit(stamina, max_stamina)


func is_dead() -> bool:
	return _dead
```

**Paso 3 — verificar**

```bash
./tools/check.sh
```

**Commit:**

```bash
git add game/survival/survival_stats.gd tests/unit/test_survival_stats.gd
git add game/survival/survival_stats.gd.uid tests/unit/test_survival_stats.gd.uid 2>/dev/null || true
git commit -m "feat: add player health and stamina stats"
```

## Task 4 — Stats en el jugador y drenaje de sprint

**Archivos:**

- `game/player/player.tscn`
- `game/player/player_controller.gd`
- `tests/integration/test_player_scene.gd`

**Paso 1 — test que falla**

En `tests/integration/test_player_scene.gd`:

1. Agregar `Input.action_release("run")` en `before_each()` y `after_each()`.
2. Agregar este test:

```gdscript
func test_sprint_drains_stamina() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 0.0))
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	assert_eq(stats.stamina, stats.max_stamina)
	Input.action_press("move_forward")
	Input.action_press("run")
	await wait_physics_frames(30)
	Input.action_release("run")
	Input.action_release("move_forward")
	assert_lt(stats.stamina, stats.max_stamina)
```

**Paso 2 — escena del jugador**

En `game/player/player.tscn`:

1. Subir `load_steps` en uno.
2. Agregar la referencia al script nuevo (sin `uid`, Godot lo completa al importar):

   ```ini
   [ext_resource type="Script" path="res://game/survival/survival_stats.gd" id="3"]
   ```

3. El nodo raíz queda con el grupo y la máscara ya preparada:

   ```ini
   [node name="Player" type="CharacterBody3D" groups=["player"]]
   collision_layer = 1
   collision_mask = 6
   ```

4. Agregar el nodo antes de `CameraRig`:

   ```ini
   [node name="SurvivalStats" type="Node" parent="."]
   script = ExtResource("3")
   ```

**Paso 3 — sprint en el controlador**

En `player_controller.gd` agregar la referencia:

```gdscript
@onready var stats: SurvivalStats = $SurvivalStats
```

y reemplazar el bloque de velocidad de `_physics_process()` por:

```gdscript
	var wants_sprint := (
		Input.is_action_pressed("run")
		and direction.length_squared() > 0.0
		and is_on_floor()
	)
	var sprinting := wants_sprint and stats.stamina > 0.0
	if sprinting:
		stats.drain_stamina(stats.sprint_drain * delta)
	var speed := run_speed if sprinting else walk_speed
```

El orden importa: `direction` ya está calculada y `is_on_floor()` refleja el frame anterior.
Correr sin moverse o en el aire no drena; al llegar a 0 el jugador vuelve a caminar.

**Paso 4 — verificar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_player_scene.gd
./tools/check.sh
```

**Commit:**

```bash
git add game/player/player.tscn game/player/player_controller.gd tests/integration/test_player_scene.gd
git commit -m "feat: drain stamina while sprinting"
```

---

## Task 5 — `MeleeArc`

**Archivos:**

- `game/combat/melee_arc.gd` (nuevo)
- `tests/unit/test_melee_arc.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/unit/test_melee_arc.gd`:

```gdscript
extends GutTest


func _target(position: Vector3) -> Node3D:
	var node: Node3D = autofree(Node3D.new())
	node.position = position
	return node


func _select(candidates: Array, max_targets: int = 3) -> Array[Node3D]:
	return MeleeArc.select_targets(
		Vector3.ZERO, Vector3.FORWARD, 2.4, 65.0, max_targets, candidates
	)


func _assert_selected(selected: Array, expected: Array) -> void:
	assert_eq(selected.size(), expected.size())
	for index in expected.size():
		assert_eq(selected[index], expected[index])


func test_target_in_front_is_selected() -> void:
	var front := _target(Vector3(0.0, 0.0, -2.0))
	_assert_selected(_select([front]), [front])


func test_target_behind_is_excluded() -> void:
	var back := _target(Vector3(0.0, 0.0, 2.0))
	_assert_selected(_select([back]), [])


func test_target_outside_radius_is_excluded() -> void:
	var far := _target(Vector3(0.0, 0.0, -2.5))
	_assert_selected(_select([far]), [])


func test_targets_are_limited_and_sorted_by_distance() -> void:
	var nearest := _target(Vector3(0.0, 0.0, -0.5))
	var middle := _target(Vector3(0.0, 0.0, -1.0))
	var far := _target(Vector3(0.0, 0.0, -2.0))
	var farthest := _target(Vector3(0.0, 0.0, -2.3))
	_assert_selected(_select([farthest, far, middle, nearest]), [nearest, middle, far])


func test_angle_boundary_includes_inside_and_excludes_outside() -> void:
	var inside := _target(
		Vector3(sin(deg_to_rad(64.0)) * 2.0, 0.0, -cos(deg_to_rad(64.0)) * 2.0)
	)
	var outside := _target(
		Vector3(sin(deg_to_rad(66.0)) * 2.0, 0.0, -cos(deg_to_rad(66.0)) * 2.0)
	)
	_assert_selected(_select([inside]), [inside])
	_assert_selected(_select([outside]), [])


func test_vertical_tolerance_includes_low_platform_and_excludes_tower() -> void:
	var platform := _target(Vector3(0.0, 0.8, -1.5))
	var tower := _target(Vector3(0.0, 2.0, -1.5))
	_assert_selected(_select([platform]), [platform])
	_assert_selected(_select([tower]), [])
```

Correr y verlo fallar por clase inexistente.

**Paso 2 — implementar**

`game/combat/melee_arc.gd`:

```gdscript
class_name MeleeArc
extends RefCounted


static func select_targets(
	origin: Vector3,
	forward: Vector3,
	radius: float,
	half_angle_deg: float,
	max_targets: int,
	candidates: Array,
	vertical_tolerance: float = 1.2
) -> Array[Node3D]:
	var selected: Array[Node3D] = []
	if max_targets <= 0 or radius <= 0.0:
		return selected
	var flat_forward := Vector3(forward.x, 0.0, forward.z)
	if flat_forward.length_squared() < 0.000001:
		return selected
	flat_forward = flat_forward.normalized()
	var min_dot := cos(deg_to_rad(half_angle_deg))
	for candidate in candidates:
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var node: Node3D = candidate
		var offset := node.global_position - origin
		if absf(offset.y) > vertical_tolerance:
			continue
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		var distance := flat_offset.length()
		if distance > radius:
			continue
		if distance > 0.0 and flat_forward.dot(flat_offset / distance) < min_dot:
			continue
		selected.append(node)
	selected.sort_custom(
		func(a: Node3D, b: Node3D) -> bool:
			var da := Vector2(
				a.global_position.x - origin.x, a.global_position.z - origin.z
			).length_squared()
			var db := Vector2(
				b.global_position.x - origin.x, b.global_position.z - origin.z
			).length_squared()
			return da < db
	)
	if selected.size() > max_targets:
		selected.resize(max_targets)
	return selected
```

**Paso 3 — verificar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_melee_arc.gd
./tools/check.sh
```

**Commit:**

```bash
git add game/combat/melee_arc.gd tests/unit/test_melee_arc.gd
git add game/combat/melee_arc.gd.uid tests/unit/test_melee_arc.gd.uid 2>/dev/null || true
git commit -m "feat: add pure melee arc target selection"
```

---

## Task 6 — Zombie: escena, persecución, ataque y muerte

**Archivos:**

- `game/zombies/zombie.gd` (nuevo)
- `game/zombies/zombie.tscn` (nuevo)
- `tests/integration/test_zombie_scene.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/integration/test_zombie_scene.gd`:

```gdscript
extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const ZombieScene := preload("res://game/zombies/zombie.tscn")


func _add_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 1.0, 30.0)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0.0, -0.5, 0.0)
	add_child_autofree(body)


func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	add_child_autofree(player)
	return player


func _spawn_zombie(position: Vector3, speed: float = 4.2) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	zombie.speed = speed
	add_child_autofree(zombie)
	return zombie


func test_zombie_chases_the_player() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 5.0))
	await wait_physics_frames(90)
	var distance := Vector2(
		zombie.global_position.x - player.global_position.x,
		zombie.global_position.z - player.global_position.z
	).length()
	assert_lt(distance, 3.0)


func test_zombie_attack_damages_the_player() -> void:
	_add_floor()
	var player := _spawn_player(Vector3.ZERO)
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, -1.2))
	zombie.windup_duration = 0.1
	zombie.attack_cooldown = 0.1
	await wait_seconds(0.6)
	assert_lt(stats.health, stats.max_health)


func test_death_removes_from_group_and_disables_collision() -> void:
	_add_floor()
	_spawn_player(Vector3.ZERO)
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 3.0))
	assert_true(zombie.is_in_group("zombies"))
	zombie.take_damage(100.0, Vector3.ZERO, 0.0)
	assert_eq(zombie.state, Zombie.State.DEAD)
	assert_false(zombie.is_in_group("zombies"))
	await wait_physics_frames(1)
	assert_true(zombie.get_node("CollisionShape3D").disabled)
	await wait_seconds(1.0)
	assert_false(is_instance_valid(zombie))
```

**Paso 2 — escena**

`game/zombies/zombie.tscn` (la cápsula se centra a 0,9 m; el origen queda a los pies):

```ini
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://game/zombies/zombie.gd" id="1"]

[sub_resource type="CapsuleShape3D" id="CapsuleShape3D_1"]
radius = 0.35
height = 1.8

[sub_resource type="CapsuleMesh" id="CapsuleMesh_1"]
radius = 0.35
height = 1.8

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_1"]
albedo_color = Color(0.3, 0.5, 0.22, 1)
roughness = 0.9

[node name="Zombie" type="CharacterBody3D" groups=["zombies"]]
collision_layer = 4
collision_mask = 3
floor_max_angle = 0.802851
floor_snap_length = 0.3
script = ExtResource("1")

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.9, 0)
shape = SubResource("CapsuleShape3D_1")

[node name="BodyMesh" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.9, 0)
mesh = SubResource("CapsuleMesh_1")
material_override = SubResource("StandardMaterial3D_1")
```

**Paso 3 — implementar**

`game/zombies/zombie.gd`:

```gdscript
class_name Zombie
extends CharacterBody3D

enum State { CHASE, WINDUP, RECOVER, STAGGER, DEAD }

@export var max_health: float = 100.0
@export var speed: float = 4.2
@export var speed_variance: float = 0.08
@export var attack_range: float = 1.5
@export var attack_damage: float = 12.0
@export var windup_duration: float = 0.5
@export var attack_cooldown: float = 1.2
@export var separation_radius: float = 1.0
@export var separation_weight: float = 1.5
@export var gravity: float = 9.8
@export var step_height: float = 0.25
@export var step_forward: float = 0.4
@export var knockback_deceleration: float = 18.0
@export var flash_duration: float = 0.08
@export var sink_duration: float = 0.8
@export var vertical_tolerance: float = 1.2

var state: State = State.CHASE
var health: float = 100.0
var _state_time: float = 0.0
var _target: Node3D
var _target_stats: SurvivalStats
var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _base_color: Color
var _warning_color := Color(0.75, 0.2, 0.15)
var _flash_tween: Tween
var _move_speed: float


func _ready() -> void:
	health = max_health
	_move_speed = speed * (1.0 + randf_range(-speed_variance, speed_variance))
	_mesh = $BodyMesh
	_material = _mesh.material_override.duplicate() as StandardMaterial3D
	_mesh.material_override = _material
	_base_color = _material.albedo_color
	_target = get_tree().get_first_node_in_group("player") as Node3D
	if _target != null:
		_target_stats = _target.get_node_or_null("SurvivalStats") as SurvivalStats


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_state(delta)
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	move_and_slide()
	if state == State.CHASE and is_on_floor() and is_on_wall():
		var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
		StepClimber.try_step_up(self, motion, step_height, step_forward)


func _tick_state(delta: float) -> void:
	match state:
		State.CHASE:
			_chase()
		State.WINDUP:
			_tick_windup(delta)
		State.RECOVER:
			_tick_recover(delta)
		State.STAGGER:
			_tick_stagger(delta)


func _chase() -> void:
	if _target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	if _is_target_in_reach():
		_enter_windup()
		return
	var direction := _steering_direction()
	velocity.x = direction.x * _move_speed
	velocity.z = direction.z * _move_speed


func _is_target_in_reach() -> bool:
	if _target == null:
		return false
	var offset := _target.global_position - global_position
	if absf(offset.y) > vertical_tolerance:
		return false
	return Vector2(offset.x, offset.z).length() <= attack_range


func _steering_direction() -> Vector3:
	var to_target := _target.global_position - global_position
	var direction := Vector3(to_target.x, 0.0, to_target.z).normalized()
	var separation := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("zombies"):
		if node == self or not (node is Node3D):
			continue
		var other := node as Node3D
		var offset := global_position - other.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		var distance := flat.length()
		if distance > 0.001 and distance < separation_radius:
			separation += flat / distance * (1.0 - distance / separation_radius)
	direction += separation * separation_weight
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _enter_windup() -> void:
	state = State.WINDUP
	_state_time = windup_duration
	velocity.x = 0.0
	velocity.z = 0.0
	_set_warning(true)


func _tick_windup(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time > 0.0:
		return
	if _is_target_in_reach() and _target_stats != null:
		_target_stats.damage(attack_damage)
	_set_warning(false)
	state = State.RECOVER
	_state_time = attack_cooldown


func _tick_recover(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_time -= delta
	if _state_time <= 0.0:
		state = State.CHASE


func _tick_stagger(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, knockback_deceleration * delta)
	velocity.z = move_toward(velocity.z, 0.0, knockback_deceleration * delta)
	_state_time -= delta
	if _state_time <= 0.0:
		state = State.CHASE


func take_damage(amount: float, knockback_velocity: Vector3, stagger_duration: float) -> void:
	if state == State.DEAD or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_set_warning(false)
		_flash()
		_die()
		return
	state = State.STAGGER
	_state_time = maxf(stagger_duration, 0.0)
	velocity = Vector3(knockback_velocity.x, 0.0, knockback_velocity.z)
	_set_warning(false)
	_flash()


func _die() -> void:
	state = State.DEAD
	remove_from_group("zombies")
	collision_layer = 0
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 1.2, sink_duration)
	tween.tween_callback(queue_free)


func _flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_material.albedo_color = Color.WHITE
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, flash_duration)


func _set_warning(enabled: bool) -> void:
	if _material == null:
		return
	_material.albedo_color = _warning_color if enabled else _base_color
```

Notas de implementación:

- El daño se aplica al terminar el windup y solo si el jugador sigue en rango y dentro de la
  tolerancia vertical de 1,2 m.
- La separación es O(n²) sobre el grupo `zombies`; con 10 cuerpos es trivial.
- Al morir sale del grupo en el acto, desactiva colisiones y se hunde antes de `queue_free()`.
- `speed_variance` se aplica una sola vez en `_ready()`; el test no depende de ella.

**Paso 4 — verificar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_scene.gd
./tools/check.sh
```

**Commit:**

```bash
git add game/zombies/zombie.gd game/zombies/zombie.tscn tests/integration/test_zombie_scene.gd
git add game/zombies/zombie.gd.uid tests/integration/test_zombie_scene.gd.uid 2>/dev/null || true
git commit -m "feat: add chasing and attacking zombie"
```

## Task 7 — `PlayerCombat`, bate y empuje

**Archivos:**

- `game/combat/player_combat.gd` (nuevo)
- `game/player/player.tscn`
- `tests/integration/test_combat_scene.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/integration/test_combat_scene.gd`:

```gdscript
extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")
const ZombieScene := preload("res://game/zombies/zombie.tscn")


func _add_floor() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 1.0, 30.0)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0.0, -0.5, 0.0)
	add_child_autofree(body)


func _spawn_player() -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(player)
	return player


func _spawn_still_zombie(position: Vector3) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	zombie.speed = 0.0
	add_child_autofree(zombie)
	return zombie


func test_bat_hits_front_zombie_and_spends_stamina() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var front := _spawn_still_zombie(Vector3(0.0, 0.0, -2.0))
	var back := _spawn_still_zombie(Vector3(0.0, 0.0, 2.0))
	assert_true(combat.try_attack())
	await wait_seconds(0.2)
	assert_eq(front.health, 60.0)
	assert_eq(back.health, 100.0)
	assert_almost_eq(stats.stamina, 84.0, 0.01)


func test_shove_costs_more_stamina_and_staggers() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var front := _spawn_still_zombie(Vector3(0.0, 0.0, -2.0))
	assert_true(combat.try_shove())
	await wait_seconds(0.2)
	assert_eq(front.health, 95.0)
	assert_eq(front.state, Zombie.State.STAGGER)
	assert_almost_eq(stats.stamina, 76.0, 0.01)


func test_second_attack_is_blocked_by_cooldown() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	combat.hitstop_enabled = false
	assert_true(combat.try_attack())
	assert_false(combat.try_attack())


func test_attack_is_rejected_with_insufficient_stamina() -> void:
	_add_floor()
	var player := _spawn_player()
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	combat.hitstop_enabled = false
	stats.spend_stamina(90.0)
	assert_false(combat.try_attack())
	assert_eq(stats.stamina, 10.0)
```

**Paso 2 — escena del jugador**

En `game/player/player.tscn`:

1. Subir `load_steps` en tres (script de combate + `BoxMesh` + material del bate).
2. Agregar referencias:

   ```ini
   [ext_resource type="Script" path="res://game/combat/player_combat.gd" id="4"]

   [sub_resource type="BoxMesh" id="BoxMesh_1"]
   size = Vector3(0.06, 0.06, 0.8)

   [sub_resource type="StandardMaterial3D" id="StandardMaterial3D_2"]
   albedo_color = Color(0.35, 0.2, 0.1, 1)
   roughness = 0.8
   ```

3. Agregar el bate como hijo de `CameraRig` (sigue el yaw de la cámara, no el pitch, y se ve
   en primera y tercera persona):

   ```ini
   [node name="BatPivot" type="Node3D" parent="CameraRig"]
   position = Vector3(0.35, -0.25, -0.35)
   rotation = Vector3(-0.6, 0.3, 0)

   [node name="Bat" type="MeshInstance3D" parent="CameraRig/BatPivot"]
   position = Vector3(0, 0, -0.4)
   mesh = SubResource("BoxMesh_1")
   material_override = SubResource("StandardMaterial3D_2")
   ```

4. Agregar el nodo de combate después de `SurvivalStats`:

   ```ini
   [node name="PlayerCombat" type="Node" parent="."]
   script = ExtResource("4")
   ```

**Paso 3 — implementar**

`game/combat/player_combat.gd`:

```gdscript
class_name PlayerCombat
extends Node

signal stamina_rejected

@export var attack_damage: float = 40.0
@export var attack_stamina_cost: float = 16.0
@export var attack_cooldown: float = 0.45
@export var attack_radius: float = 2.4
@export var attack_half_angle_deg: float = 65.0
@export var attack_max_targets: int = 3
@export var attack_knockback: float = 4.5
@export var attack_stagger: float = 0.25
@export var attack_hit_delay: float = 0.08
@export var shove_damage: float = 5.0
@export var shove_stamina_cost: float = 24.0
@export var shove_cooldown: float = 0.7
@export var shove_radius: float = 2.6
@export var shove_half_angle_deg: float = 55.0
@export var shove_max_targets: int = 5
@export var shove_knockback: float = 8.0
@export var shove_stagger: float = 0.6
@export var shove_hit_delay: float = 0.12
@export var vertical_tolerance: float = 1.2
@export var swing_duration: float = 0.28
@export var hitstop_enabled: bool = true
@export var hitstop_duration: float = 0.04
@export var hitstop_time_scale: float = 0.1
@export var stats_path: NodePath = ^"../SurvivalStats"
@export var camera_rig_path: NodePath = ^"../CameraRig"
@export var bat_pivot_path: NodePath = ^"../CameraRig/BatPivot"

var _stats: SurvivalStats
var _camera_rig: PlayerCameraRig
var _bat_pivot: Node3D
var _bat_rest_rotation: Vector3
var _cooldown_left: float = 0.0
var _swing_tween: Tween


func _ready() -> void:
	_stats = get_node(stats_path)
	_camera_rig = get_node(camera_rig_path)
	_bat_pivot = get_node(bat_pivot_path)
	_bat_rest_rotation = _bat_pivot.rotation


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if Input.is_action_just_pressed("attack"):
		try_attack()
	if Input.is_action_just_pressed("shove"):
		try_shove()


func try_attack() -> bool:
	if _cooldown_left > 0.0:
		return false
	if not _stats.spend_stamina(attack_stamina_cost):
		stamina_rejected.emit()
		return false
	_cooldown_left = attack_cooldown
	_play_swing()
	_schedule_hit(attack_hit_delay, false)
	return true


func try_shove() -> bool:
	if _cooldown_left > 0.0:
		return false
	if not _stats.spend_stamina(shove_stamina_cost):
		stamina_rejected.emit()
		return false
	_cooldown_left = shove_cooldown
	_play_swing()
	_schedule_hit(shove_hit_delay, true)
	return true


func _schedule_hit(delay: float, is_shove: bool) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: _resolve_hit(is_shove))


func _resolve_hit(is_shove: bool) -> void:
	var origin := (get_parent() as Node3D).global_position
	var forward := -_camera_rig.global_transform.basis.z
	forward.y = 0.0
	var candidates: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("zombies"):
		if node is Node3D:
			candidates.append(node as Node3D)
	var targets := MeleeArc.select_targets(
		origin,
		forward,
		shove_radius if is_shove else attack_radius,
		shove_half_angle_deg if is_shove else attack_half_angle_deg,
		shove_max_targets if is_shove else attack_max_targets,
		candidates,
		vertical_tolerance
	)
	for target in targets:
		var zombie := target as Zombie
		if zombie == null or zombie.state == Zombie.State.DEAD:
			continue
		var knockback := target.global_position - origin
		knockback.y = 0.0
		knockback = knockback.normalized() * (
			shove_knockback if is_shove else attack_knockback
		)
		zombie.take_damage(
			shove_damage if is_shove else attack_damage,
			knockback,
			shove_stagger if is_shove else attack_stagger
		)
	if not targets.is_empty():
		_start_hitstop()


func _play_swing() -> void:
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	_bat_pivot.rotation = _bat_rest_rotation
	_swing_tween = create_tween()
	_swing_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(
		_bat_pivot, "rotation:y", _bat_rest_rotation.y - deg_to_rad(75.0), swing_duration * 0.35
	)
	_swing_tween.tween_property(
		_bat_pivot, "rotation:y", _bat_rest_rotation.y + deg_to_rad(55.0), swing_duration * 0.4
	)
	_swing_tween.tween_property(
		_bat_pivot, "rotation", _bat_rest_rotation, swing_duration * 0.25
	)


func _start_hitstop() -> void:
	if not hitstop_enabled or Engine.time_scale != 1.0:
		return
	Engine.time_scale = hitstop_time_scale
	var timer := get_tree().create_timer(hitstop_duration, true, false, true)
	timer.timeout.connect(func() -> void: Engine.time_scale = 1.0)
```

Notas:

- El daño se agenda con un `Tween` corto; el test espera 0,2 s. El hitstop se desactiva en
  tests para no tocar `Engine.time_scale`.
- El knockback se calcula desde el jugador hacia el zombie, en horizontal.
- Si no hay stamina, no hay swing ni tween; solo se emite `stamina_rejected` para el flash de
  la barra.

**Paso 4 — verificar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_combat_scene.gd
./tools/check.sh
```

**Commit:**

```bash
git add game/combat/player_combat.gd game/player/player.tscn tests/integration/test_combat_scene.gd
git add game/combat/player_combat.gd.uid tests/integration/test_combat_scene.gd.uid 2>/dev/null || true
git commit -m "feat: add bat and shove combat"
```

---

## Task 8 — `WavePlan`

**Archivos:**

- `game/zombies/wave_plan.gd` (nuevo)
- `tests/unit/test_wave_plan.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/unit/test_wave_plan.gd`:

```gdscript
extends GutTest


func test_wave_sizes_per_hour() -> void:
	assert_eq(WavePlan.size_for_hour(18), 3)
	assert_eq(WavePlan.size_for_hour(20), 3)
	assert_eq(WavePlan.size_for_hour(22), 2)
	assert_eq(WavePlan.size_for_hour(0), 2)


func test_total_is_ten_zombies() -> void:
	assert_eq(WavePlan.total_size(), 10)


func test_hours_without_wave_return_zero() -> void:
	assert_eq(WavePlan.size_for_hour(19), 0)
	assert_eq(WavePlan.size_for_hour(23), 0)
	assert_eq(WavePlan.size_for_hour(6), 0)
```

**Paso 2 — implementar**

`game/zombies/wave_plan.gd`:

```gdscript
class_name WavePlan
extends RefCounted

const HOURS := [18, 20, 22, 0]
const SIZES := [3, 3, 2, 2]


static func size_for_hour(hour: int) -> int:
	var index := HOURS.find(hour)
	if index < 0:
		return 0
	return int(SIZES[index])


static func total_size() -> int:
	var total := 0
	for size in SIZES:
		total += int(size)
	return total
```

**Paso 3 — verificar y commitear**

```bash
./tools/test.sh -gtest=res://tests/unit/test_wave_plan.gd
./tools/check.sh
git add game/zombies/wave_plan.gd tests/unit/test_wave_plan.gd
git add game/zombies/wave_plan.gd.uid tests/unit/test_wave_plan.gd.uid 2>/dev/null || true
git commit -m "feat: define the four-wave night plan"
```

---

## Task 9 — `HordeDirector`

**Archivos:**

- `game/zombies/horde_director.gd` (nuevo)
- `tests/integration/test_horde_director.gd` (nuevo)

**Paso 1 — test que falla**

`tests/integration/test_horde_director.gd`:

```gdscript
extends GutTest


func _add_spawn_point(parent: Node3D, position: Vector3) -> void:
	var marker := Marker3D.new()
	marker.position = position
	parent.add_child(marker)


func test_spawns_three_then_three_then_two_then_two() -> void:
	var director: HordeDirector = HordeDirector.new()
	for index in 6:
		_add_spawn_point(director, Vector3(index * 2.0, 0.0, 0.0))
	add_child_autofree(director)
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 18.0
	clock.reset()
	director.setup(clock)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	clock.set_time(19.99)
	clock.tick(1.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 6)
	clock.set_time(20.5)
	clock.tick(10.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 6)
	clock.set_time(21.9)
	clock.tick(5.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 8)
	clock.set_time(23.9)
	clock.tick(5.0)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 10)
```

**Paso 2 — implementar**

`game/zombies/horde_director.gd`:

```gdscript
class_name HordeDirector
extends Node3D

@export var zombie_scene: PackedScene = preload("res://game/zombies/zombie.tscn")
@export var spawn_height: float = 0.1

var _clock: GameClock
var _spawn_points: Array[Marker3D] = []
var _spawn_index: int = 0
var _spawned_hours: Dictionary = {}


func _ready() -> void:
	for child in get_children():
		if child is Marker3D:
			_spawn_points.append(child)


func setup(clock: GameClock) -> void:
	_clock = clock
	if not _clock.hour_changed.is_connected(_on_hour_changed):
		_clock.hour_changed.connect(_on_hour_changed)
	_spawn_wave(int(_clock.time_of_day))


func _on_hour_changed(hour: int) -> void:
	_spawn_wave(hour)


func _spawn_wave(hour: int) -> void:
	var size := WavePlan.size_for_hour(hour)
	if size <= 0 or _spawned_hours.has(hour):
		return
	_spawned_hours[hour] = true
	for _count in size:
		_spawn_zombie()


func _spawn_zombie() -> void:
	if _spawn_points.is_empty():
		return
	var point := _spawn_points[_spawn_index % _spawn_points.size()]
	_spawn_index += 1
	var zombie: Zombie = zombie_scene.instantiate()
	add_child(zombie)
	zombie.global_position = point.global_position + Vector3.UP * spawn_height
```

Notas:

- `setup()` arranca la primera oleada leyendo `clock.time_of_day`; no espera a que el reloj
  emita la hora 18.
- `_spawned_hours` evita duplicados si una señal llega dos veces.
- Los seis `Marker3D` hijos se colocan en `main.tscn` (Task 13); el director no conoce
  coordenadas hardcodeadas.
- Los zombies se agregan como hijos del director para que se limpien al recargar la escena.

**Paso 3 — verificar y commitear**

```bash
./tools/test.sh -gtest=res://tests/integration/test_horde_director.gd
./tools/check.sh
git add game/zombies/horde_director.gd tests/integration/test_horde_director.gd
git add game/zombies/horde_director.gd.uid tests/integration/test_horde_director.gd.uid 2>/dev/null || true
git commit -m "feat: spawn the horde in four waves"
```

---

## Task 10 — `GameSession`

**Archivos:**

- `game/core/game_session.gd` (nuevo)
- `tests/unit/test_game_session.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/unit/test_game_session.gd`:

```gdscript
extends GutTest


func _make() -> Array:
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 18.0
	clock.reset()
	var stats: SurvivalStats = autofree(SurvivalStats.new())
	stats.reset()
	var session: GameSession = autofree(GameSession.new())
	session.setup(clock, stats)
	return [session, clock, stats]


func test_starts_playing_with_no_result() -> void:
	var context := _make()
	var session: GameSession = context[0]
	assert_eq(session.state, GameSession.State.PLAYING)
	assert_eq(session.result, GameSession.Result.NONE)


func test_hour_five_does_not_end_the_night() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	clock.set_time(5.9)
	clock.tick(1.0)
	assert_eq(session.state, GameSession.State.PLAYING)


func test_sunrise_ends_as_survived() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	clock.set_time(5.95)
	clock.tick(2.0)
	assert_eq(session.state, GameSession.State.ENDED)
	assert_eq(session.result, GameSession.Result.SURVIVED)


func test_death_ends_as_died() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var stats: SurvivalStats = context[2]
	stats.damage(100.0)
	assert_eq(session.state, GameSession.State.ENDED)
	assert_eq(session.result, GameSession.Result.DIED)


func test_end_is_emitted_only_once() -> void:
	var context := _make()
	var session: GameSession = context[0]
	var clock: GameClock = context[1]
	var stats: SurvivalStats = context[2]
	var results: Array[int] = []
	session.ended.connect(func(result: int) -> void: results.append(result))
	stats.damage(100.0)
	clock.set_time(5.95)
	clock.tick(2.0)
	stats.damage(100.0)
	assert_eq(results.size(), 1)
	assert_eq(results[0], GameSession.Result.DIED)
```

**Paso 2 — implementar**

`game/core/game_session.gd`:

```gdscript
class_name GameSession
extends Node

enum Result { NONE, SURVIVED, DIED }
enum State { PLAYING, ENDED }

signal ended(result: Result)

var state: State = State.PLAYING
var result: Result = Result.NONE
var _clock: GameClock
var _stats: SurvivalStats


func setup(clock: GameClock, stats: SurvivalStats) -> void:
	_clock = clock
	_stats = stats
	if not _clock.hour_changed.is_connected(_on_hour_changed):
		_clock.hour_changed.connect(_on_hour_changed)
	if not _stats.died.is_connected(_on_died):
		_stats.died.connect(_on_died)


func _on_hour_changed(hour: int) -> void:
	if hour == 6:
		finish(Result.SURVIVED)


func _on_died() -> void:
	finish(Result.DIED)


func finish(new_result: Result) -> void:
	if state == State.ENDED or new_result == Result.NONE:
		return
	state = State.ENDED
	result = new_result
	ended.emit(result)
```

**Paso 3 — verificar y commitear**

```bash
./tools/test.sh -gtest=res://tests/unit/test_game_session.gd
./tools/check.sh
git add game/core/game_session.gd tests/unit/test_game_session.gd
git add game/core/game_session.gd.uid tests/unit/test_game_session.gd.uid 2>/dev/null || true
git commit -m "feat: track survived and died run outcomes"
```

## Task 11 — `DayNightLighting`

**Archivos:**

- `game/core/day_night_lighting.gd` (nuevo)
- `tests/unit/test_day_night_lighting.gd` (nuevo)

**Paso 1 — tests que fallan**

`tests/unit/test_day_night_lighting.gd`:

```gdscript
extends GutTest


func test_noon_is_full_light() -> void:
	assert_almost_eq(DayNightLighting.light_factor(12.0), 1.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(17.0), 1.0, 0.001)


func test_night_is_dark() -> void:
	assert_almost_eq(DayNightLighting.light_factor(20.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(23.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(5.9), 0.0, 0.001)


func test_dusk_interpolates_from_one_to_zero() -> void:
	assert_almost_eq(DayNightLighting.light_factor(18.5), 0.5, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(17.5), 0.8333, 0.001)


func test_dawn_interpolates_from_zero_to_one() -> void:
	assert_almost_eq(DayNightLighting.light_factor(6.0), 0.0, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(7.0), 0.5, 0.001)
	assert_almost_eq(DayNightLighting.light_factor(8.0), 1.0, 0.001)
```

**Paso 2 — implementar**

`game/core/day_night_lighting.gd`:

```gdscript
class_name DayNightLighting
extends Node

@export var sun_min_energy: float = 0.05
@export var sun_max_energy: float = 1.0
@export var ambient_min_energy: float = 0.12
@export var ambient_max_energy: float = 0.6
@export var sky_min_energy: float = 0.05
@export var sky_max_energy: float = 1.0
@export var day_color: Color = Color(1.0, 0.92, 0.78)
@export var night_color: Color = Color(0.55, 0.65, 0.9)

var _clock: GameClock
var _sun: DirectionalLight3D
var _environment: Environment


func setup(clock: GameClock, sun: DirectionalLight3D, environment: Environment) -> void:
	_clock = clock
	_sun = sun
	_environment = environment
	apply(_clock.time_of_day)


func _process(_delta: float) -> void:
	if _clock != null:
		apply(_clock.time_of_day)


# La lectura por frame es intencional: el reloj solo emite horas enteras y la noche
# necesita un degradado continuo entre las 17:00 y las 20:00.
static func light_factor(hour: float) -> float:
	var normalized := fposmod(hour, 24.0)
	if normalized >= 8.0 and normalized < 17.0:
		return 1.0
	if normalized >= 17.0 and normalized < 20.0:
		return 1.0 - (normalized - 17.0) / 3.0
	if normalized >= 20.0 or normalized < 6.0:
		return 0.0
	return (normalized - 6.0) / 2.0


func apply(hour: float) -> void:
	var factor := light_factor(hour)
	if _sun != null:
		_sun.light_energy = lerpf(sun_min_energy, sun_max_energy, factor)
		_sun.light_color = night_color.lerp(day_color, factor)
	if _environment != null:
		_environment.ambient_light_energy = lerpf(
			ambient_min_energy, ambient_max_energy, factor
		)
		_environment.background_energy_multiplier = lerpf(
			sky_min_energy, sky_max_energy, factor
		)
```

**Paso 3 — verificar y commitear**

```bash
./tools/test.sh -gtest=res://tests/unit/test_day_night_lighting.gd
./tools/check.sh
git add game/core/day_night_lighting.gd tests/unit/test_day_night_lighting.gd
git add game/core/day_night_lighting.gd.uid tests/unit/test_day_night_lighting.gd.uid 2>/dev/null || true
git commit -m "feat: fade sunlight and sky with the clock"
```

---

## Task 12 — HUD y panel de fin

**Archivos:**

- `game/ui/hud.gd` (nuevo)
- `game/ui/hud.tscn` (nuevo)

**Paso 1 — escena**

`game/ui/hud.tscn` con raíz `CanvasLayer` y `process_mode = 3` (ALWAYS). Árbol exacto:

```text
HUD (CanvasLayer, process_mode=ALWAYS, script hud.gd)
└─ Root (Control, full rect, mouse_filter=IGNORE)
   ├─ HealthGroup (VBoxContainer, abajo-izquierda, offsets 16/-104/236/-16)
   │  ├─ HealthLabel (Label)
   │  ├─ HealthBar (ProgressBar, max=100, value=100, show_percentage=false,
   │  │              custom_minimum_size=(200, 16))
   │  ├─ StaminaLabel (Label)
   │  └─ StaminaBar (ProgressBar, max=100, value=100, show_percentage=false,
   │                 custom_minimum_size=(200, 16))
   ├─ ClockLabel (Label, arriba-derecha, offsets -260/16/-16/48,
   │              horizontal_alignment=RIGHT)
   ├─ Crosshair (ColorRect, centro, offsets -2/-2/2/2, color blanco 0.9)
   ├─ DamageOverlay (ColorRect, full rect, color Color(0.6, 0, 0, 1),
   │                 modulate.a=0, mouse_filter=IGNORE)
   ├─ ControlsHint (Label, abajo-centro, offsets -320/-96/320/-64,
   │                 horizontal_alignment=CENTER)
   └─ EndPanel (Control, full rect, visible=false, mouse_filter=STOP)
      ├─ Dim (ColorRect, full rect, color negro alpha 0.65)
      └─ Center (VBoxContainer, centro, offsets -220/-140/220/140,
                 alignment=CENTER, separation=16)
         ├─ EndTitle (Label, font_size=36, horizontal_alignment=CENTER)
         ├─ RestartButton (Button, custom_minimum_size=(0, 48))
         └─ QuitButton (Button, custom_minimum_size=(0, 48))
```

Propiedades que no se pueden olvidar:

- `HUD.process_mode = 3` para que todo el HUD siga procesando con el árbol pausado.
- `Root.mouse_filter = 2` (IGNORE); `EndPanel.mouse_filter = 0` (STOP).
- **Todos** los controles del HUD salvo `EndPanel` y sus botones usan `mouse_filter = 2`
  (IGNORE). Si una barra o el crosshair quedan en STOP, se comen el clic del ataque.
- `EndPanel.visible = false` al inicio.
- `ClockLabel` y `ControlsHint` con `autowrap_mode = 2` (WORD_SMART) por si el ancho cambia.
- Los `ProgressBar` usan el tema por defecto; no hace falta arte.

**Paso 2 — script**

`game/ui/hud.gd`:

```gdscript
class_name HUD
extends CanvasLayer

@export var hint_duration: float = 8.0

@onready var health_bar: ProgressBar = $Root/HealthGroup/HealthBar
@onready var stamina_bar: ProgressBar = $Root/HealthGroup/StaminaBar
@onready var health_label: Label = $Root/HealthGroup/HealthLabel
@onready var stamina_label: Label = $Root/HealthGroup/StaminaLabel
@onready var clock_label: Label = $Root/ClockLabel
@onready var controls_hint: Label = $Root/ControlsHint
@onready var damage_overlay: ColorRect = $Root/DamageOverlay
@onready var end_panel: Control = $Root/EndPanel
@onready var end_title: Label = $Root/EndPanel/Center/EndTitle
@onready var restart_button: Button = $Root/EndPanel/Center/RestartButton
@onready var quit_button: Button = $Root/EndPanel/Center/QuitButton

var _clock: GameClock
var _damage_tween: Tween
var _stamina_tween: Tween
var _hint_hidden := false


func _ready() -> void:
	health_label.text = tr("Health")
	stamina_label.text = tr("Stamina")
	controls_hint.text = tr(
		"WASD move · Shift sprint · Left click attack · Right click shove · C camera"
	)
	restart_button.text = tr("Restart (R)")
	quit_button.text = tr("Quit")
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	end_panel.visible = false
	get_tree().create_timer(hint_duration, true).timeout.connect(_hide_hint)


func bind(clock: GameClock, stats: SurvivalStats, combat: PlayerCombat) -> void:
	_clock = clock
	stats.health_changed.connect(_on_health_changed)
	stats.stamina_changed.connect(_on_stamina_changed)
	stats.damaged.connect(_on_damaged)
	combat.stamina_rejected.connect(_on_stamina_rejected)
	_on_health_changed(stats.health, stats.max_health)
	_on_stamina_changed(stats.stamina, stats.max_stamina)


func _process(_delta: float) -> void:
	if _clock == null:
		return
	var night := _clock.day if _clock.time_of_day >= 12.0 else _clock.day - 1
	clock_label.text = "%s %d   %s" % [
		tr("Night"), maxi(night, 1), _clock.get_time_string()
	]


func _unhandled_input(event: InputEvent) -> void:
	if not _hint_hidden:
		if event is InputEventKey and event.pressed:
			_hide_hint()
		elif event is InputEventMouseButton and event.pressed:
			_hide_hint()
	if end_panel.visible and event.is_action_pressed("restart"):
		_on_restart_pressed()


func _on_health_changed(health: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = health


func _on_stamina_changed(stamina: float, max_stamina: float) -> void:
	stamina_bar.max_value = max_stamina
	stamina_bar.value = stamina


func _on_damaged(_amount: float) -> void:
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	damage_overlay.modulate.a = 0.35
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "modulate:a", 0.0, 0.25)


func _on_stamina_rejected() -> void:
	if _stamina_tween != null and _stamina_tween.is_valid():
		_stamina_tween.kill()
	stamina_bar.modulate = Color(1.0, 0.3, 0.3)
	_stamina_tween = create_tween()
	_stamina_tween.tween_property(stamina_bar, "modulate", Color.WHITE, 0.3)


func _hide_hint() -> void:
	_hint_hidden = true
	controls_hint.visible = false


func show_end(result: GameSession.Result) -> void:
	if result == GameSession.Result.DIED:
		end_title.text = tr("You died.")
	else:
		end_title.text = tr("You survived the night.")
	end_panel.visible = true
	restart_button.grab_focus()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().quit()
```

**Paso 3 — verificar**

El HUD todavía no está en `main.tscn`; el test real llega en Task 13. Por ahora:

```bash
./tools/check.sh
```

**Commit:**

```bash
git add game/ui/hud.gd game/ui/hud.tscn
git add game/ui/hud.gd.uid 2>/dev/null || true
git commit -m "feat: add survival HUD and end panel"
```

---

## Task 13 — `Main`: composición y fin de partida

**Archivos:**

- `game/main.gd` (nuevo)
- `game/main.tscn`
- `tests/integration/test_main_scene.gd` (nuevo)

**Paso 1 — test que falla**

`tests/integration/test_main_scene.gd`:

```gdscript
extends GutTest

const MainScene := preload("res://game/main.tscn")


func test_main_boots_with_hud_and_first_wave() -> void:
	var main: Node3D = MainScene.instantiate()
	add_child_autofree(main)
	await wait_physics_frames(2)
	assert_not_null(main.get_node_or_null("HUD"))
	assert_not_null(main.get_node_or_null("Player/SurvivalStats"))
	assert_not_null(main.get_node_or_null("Player/PlayerCombat"))
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	Engine.time_scale = 1.0
```

**Paso 2 — `main.gd`**

```gdscript
extends Node3D

@onready var clock: GameClock = $Clock
@onready var player: PlayerController = $Player
@onready var horde: HordeDirector = $HordeDirector
@onready var session: GameSession = $GameSession
@onready var lighting: DayNightLighting = $DayNightLighting
@onready var hud: HUD = $HUD
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var world_environment: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	session.setup(clock, stats)
	session.ended.connect(_on_session_ended)
	horde.setup(clock)
	lighting.setup(clock, sun, world_environment.environment)
	hud.bind(clock, stats, combat)


func _on_session_ended(result: GameSession.Result) -> void:
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	hud.show_end(result)
```

**Paso 3 — `main.tscn`**

1. Agregar referencias: `main.gd`, `hud.tscn`, `game_session.gd`, `day_night_lighting.gd`,
   `horde_director.gd`; asignar `script` al nodo raíz.
2. Dejar el orden de hijos: `WorldEnvironment`, `DirectionalLight3D`, `GrayboxRoom`,
   `Player`, `Clock`, `HordeDirector`, `GameSession`, `DayNightLighting`, `HUD`.
3. `HordeDirector` es un `Node3D` con seis `Marker3D` hijos. Posiciones (sala de 24×24,
   jugador en `(0, 0.1, 8)`):

   ```ini
   [node name="Spawn1" type="Marker3D" parent="HordeDirector"]
   position = Vector3(-10, 0.1, -10)

   [node name="Spawn2" type="Marker3D" parent="HordeDirector"]
   position = Vector3(10, 0.1, -10)

   [node name="Spawn3" type="Marker3D" parent="HordeDirector"]
   position = Vector3(0, 0.1, -10)

   [node name="Spawn4" type="Marker3D" parent="HordeDirector"]
   position = Vector3(-10, 0.1, 0)

   [node name="Spawn5" type="Marker3D" parent="HordeDirector"]
   position = Vector3(-10, 0.1, 10)

   [node name="Spawn6" type="Marker3D" parent="HordeDirector"]
   position = Vector3(10, 0.1, 10)
   ```

4. `GameSession` y `DayNightLighting` son nodos sin hijos, con sus scripts.
5. `HUD` se instancia desde `hud.tscn`.

Los seis puntos están a más de 4 m del jugador y alternan lados en cada oleada. La horda
spawnea desde los bordes, nunca encima del jugador.

**Paso 4 — verificar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_main_scene.gd
./tools/check.sh
./.tools/godot/godot --headless --path . --quit-after 120
```

El último comando debe arrancar y salir sin errores de script. No debe imprimir
`SCRIPT ERROR` ni `Parse Error`.

**Commit:**

```bash
git add game/main.gd game/main.tscn tests/integration/test_main_scene.gd
git add game/main.gd.uid tests/integration/test_main_scene.gd.uid 2>/dev/null || true
git commit -m "feat: compose the playable horde night"
```

---

## Task 14 — Playtest y gate de MVP-0

**Archivos:**

- `docs/playtests/2026-12-13-mvp0-la-horda.md` (nuevo)

**Paso 1 — checklist**

Crear el documento con esta estructura (se llena después de jugar):

```markdown
# Playtest — MVP-0 "La horda" (2026-12-13)

- **Build:** <commit>
- **Tester:** <name>
- **Godot:** 4.8 stable, Forward+
- **Duración:** <minutos>
- **Resultado:** <muerte / amanecer>

## Qué se probó

- Noche completa de 5 minutos, 10 zombies en 4 oleadas.
- Bate, empuje, stamina, sprint, salud y muerte.
- HUD, pista de controles, pantalla de fin y reinicio.
- Iluminación de 18:00 a 06:00.

## Checklist

- [ ] La pista de controles se lee y desaparece sola o con el primer input.
- [ ] El bate conecta con 1–3 zombies y el golpe se lee (flash, knockback, stagger).
- [ ] Un zombie detrás del jugador no recibe daño.
- [ ] El empuje abre espacio de forma clara y cuesta stamina.
- [ ] La stamina limita el spam y el sprint; la barra parpadea al rechazar un golpe.
- [ ] La horda presiona sin formar un bloque ni trabarse en pilares o plataforma.
- [ ] La noche se oscurece de forma legible; el HUD muestra salud, stamina y reloj.
- [ ] La muerte termina la partida y el reinicio funciona.
- [ ] El amanecer termina la partida con el mensaje de supervivencia.
- [ ] Salir desde el panel cierra el juego.
- [ ] Se mantienen 60 FPS (o al menos 30) con 10 zombies.
- [ ] Sin audio: se anota si el feedback visual alcanza.

## Resultado

- **Funcionó:**
- **Confundió:**
- **Rompió:**
- **Se corta / se cambia:**
- **Nota de feel (1–5):**
- **Decisión:** <iterar combate / pasar a MVP-1>
```

**Paso 2 — jugar**

```bash
./.tools/godot/godot --path .
```

Jugar al menos una noche completa, morir a propósito en otra si hace falta, y probar reinicio
y salida. Anotar solo lo observado; no arreglar números durante la primera partida.

**Paso 3 — verificación final**

```bash
./tools/check.sh
git status --short
```

Criterio de salida de MVP-0:

- `./tools/check.sh` verde.
- Los 8 criterios de éxito del diseño se pueden responder con evidencia del playtest.
- El desarrollador quiere jugar otra noche.
- El documento de playtest está lleno y commiteado.

**Commit:**

```bash
git add docs/playtests/2026-12-13-mvp0-la-horda.md
git commit -m "docs: record the MVP-0 horde playtest"
```

Si el playtest pide cambios de feel, se abren tasks nuevos en este plan (o un plan de
iteración) y no se toca MVP-1 hasta cerrarlos. Si el feel convence, se cierra la rama y se
pasa a `MVP-1 "La casa"`.

---

## Apéndice — números y archivos de referencia

| Parámetro | Valor | Dónde vive |
|---|---|---|
| Salud / stamina | 100 / 100 | `survival_stats.gd` |
| Regen / delay | 20/s / 0,8 s | `survival_stats.gd` |
| Drenaje de sprint | 12/s | `survival_stats.gd` |
| Bate | 40 daño, 16 stamina, 2,4 m, ±65°, 3 objetivos | `player_combat.gd` |
| Empuje | 5 daño, 24 stamina, 2,6 m, ±55°, 5 objetivos | `player_combat.gd` |
| Knockback / stagger | 4,5 / 8 m/s; 0,25 / 0,6 s | `player_combat.gd` |
| Hitstop | 0,04 s a time_scale 0,1 | `player_combat.gd` |
| Zombie | 100 vida, 4,2 m/s ±8 %, 12 daño | `zombie.gd` |
| Rango / windup / cooldown | 1,5 m / 0,5 s / 1,2 s | `zombie.gd` |
| Separación | radio 1,0 m, peso 1,5 | `zombie.gd` |
| Oleadas | 3/3/2/2 a las 18/20/22/00 | `wave_plan.gd` |
| Noche | 600 s/día, 18:00 → 06:00 | `game_clock.gd` |

**Deuda conocida y aceptada en MVP-0:** sin audio, sin export a Windows, sin CSV de
traducciones, sin navmesh. El playtest decide si alguna se adelanta.

**Regla de cierre:** ningún task se considera terminado si `./tools/check.sh` no está verde
o si se borró/silenció un test para lograrlo.
