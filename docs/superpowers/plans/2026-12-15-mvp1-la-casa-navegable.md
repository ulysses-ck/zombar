# Plan de implementación — MVP-1 corte A "La casa navegable"

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reemplazar la sala graybox por una casa navegable de dos plantas con patio, pozo y ventana, y hacer que la horda la recorra con navmesh, caiga al pozo y salga por la rampa, sin perder el combate de MVP-0.

**Architecture:** Tres `NavigationRegion3D` (`ground`, `upper`, `patio`) se hornean en runtime al arrancar bajo un `NavigationService` que espera `navigation_ready` antes del primer spawn. El zombie conserva su FSM y combate, pero en `CHASE` sigue un `NavigationAgent3D` con steering directo solo como fallback sin path; añade `FALL`, `TRAPPED` y `TRAVERSE` para el pozo y la ventana. La geometría graybox se construye desde una tabla de constantes en `house.gd`, para que las coordenadas verificadas sean la única fuente de verdad.

**Tech Stack:** Godot 4.8 stable, Forward+, GDScript tipado con tabs, GUT 9.7.1, gdformat/gdlint, `NavigationServer3D` + `NavigationAgent3D` + `NavigationLink3D`, sin dependencias nuevas.

**Spec:** [`../specs/2026-12-15-mvp1-la-casa-design.md`](../specs/2026-12-15-mvp1-la-casa-design.md) · ADR: [`../../decisions/0002-navigation-and-traversal.md`](../../decisions/0002-navigation-and-traversal.md)

## Global Constraints

- Godot 4.8 stable, Forward+, sin addons nuevos ni dependencias nuevas; no tocar `addons/`.
- GDScript tipado, tabs, `snake_case`, `PascalCase` para clases; texto visible con `tr()` y clave en inglés; docs en español.
- Capas: jugador 1 (`mask 6`), mundo 2, zombies 4 (`mask 3`). La geometría de casa/patio/pozo va en capa 2, `mask 0`.
- Navmesh: `cell_size = 0.2`, `cell_height = 0.25`, `agent_radius = 0.4`, `agent_height = 2.0`, `agent_max_climb = 0.25` (múltiplos exactos de `cell_height`; el zombie físico sigue midiendo 1,8 y su `step_height` es 0,5, ver desviación 6), `agent_max_slope = 45°`, `geometry_parsed_geometry_type = STATIC_COLLIDERS`, fuente por grupos con hijos, máscara 2.
- Agente zombie: radio 0,4, altura 1,8, velocidad máxima 4,2, avoidance on, `neighbor_distance 2.0`, `max_neighbors 8`, `time_horizon_agents 0.5`; path cada 0,5 s ± 0,2 s.
- Los números de combate de MVP-0 no cambian; F3 es una herramienta de debug, no una mecánica de jugador.
- Fuera de alcance de A: puertas/ventanas/cortinas interactivas, barricadas, soga, props destructibles, audio, export, rebalanceo de combate.
- Ningún task borra, silencia ni relaja tests; si un test de escena queda flaky se arregla la espera, nunca el assert.
- Gate por task: `./tools/check.sh` verde y un commit convencional con el mensaje indicado. Rama: `feat/mvp1-a-casa-navegable`.
- Si `gdformat --check` falla: `.venv/bin/gdformat game tests`; commitear los `.gd.uid` que genere Godot.

## Review Focus

- Path parcial o destino inalcanzable: el zombie debe detenerse en el último punto del path, nunca hacer fallback directo contra una pared (test de arena partida en Task 4).
- Spawn antes del navmesh: sin `navigation_ready` no debe aparecer ningún zombie, y los seis markers deben tener path hasta el jugador (Tasks 1 y 7).
- Pozo: una caída dentro no puede quedar en softlock y una caída fuera del pozo no puede dejarlo en `TRAPPED` (Task 5).
- Traversal de ventana: al terminar debe restaurar colisión y gravedad; daño o muerte a mitad del cruce no puede dejar un zombie fantasma sin colisión (Task 6).
- Toggle F3: una pulsación (incluido `echo`/repetición) cambia el estado una sola vez, y toda consulta posterior espera al rebake (Task 3).
- Escalera fiable con `cell_size 0.2` y la rampa en **ambos** grupos (`nav_ground` + `nav_upper`); volver a 0,25 o dejar la rampa solo en `nav_upper` rompe la subida (Tasks 1, 2 y 4).

## Cómo ejecutar este plan

- Un task por sesión de trabajo. Cada task termina con `./tools/check.sh` verde y un commit.
- TDD: escribir el test que falla, verlo fallar, implementar, verlo pasar. Los tasks de escena se prueban con los tests de integración indicados.
- Antes de ejecutar un test aislado: `./tools/test.sh -gtest=res://tests/...` (el script hace el `--import` previo).
- Los tests de navegación esperan `navigation_ready` o `region_rebaked` con timeout y usan aserciones de progreso (longitud, altura, distancia), no posiciones exactas.
- Cada task deja el juego booteable; no se empieza el siguiente con `./tools/check.sh` en rojo.

## Orden y dependencias

```
rama
 └─ NavigationService + cell_size 0.2
     └─ house.tscn + house.gd + rutas
         └─ RebakePiece + F3
             └─ zombie CHASE con agente
                 ├─ FALL + TRAPPED (pozo)
                 └─ TRAVERSE (ventana)
                     └─ horde markers + Main asíncrono
                         └─ gate + playtest
```

---

## Geometría de referencia (verificada en simulación)

`house.gd` construye esta tabla; todos los `StaticBody3D` van en capa 2 y `mask 0`. Grupos: `G` = `nav_ground`, `U` = `nav_upper`, `P` = `nav_patio`, `GU` = ambos, `GP` = `nav_ground` + `nav_patio`. Rotaciones en radianes.

| # | Posición (x, y, z) | Tamaño (x, y, z) | Rotación | Grupos |
|---|---|---|---|---|
| 1 | (-7.0, -0.15, -3.0) | (14.0, 0.3, 10.0) | — | GU |
| 2 | (-10.8, 3.0, 1.85) | (6.4, 6.0, 0.3) | — | GU |
| 3 | (-3.2, 3.0, 1.85) | (6.4, 6.0, 0.3) | — | GU |
| 4 | (-7.0, 4.1, 1.85) | (1.2, 3.8, 0.3) | — | GU |
| 5 | (-7.0, 3.0, -7.85) | (14.0, 6.0, 0.3) | — | GU |
| 6 | (-13.85, 3.0, -3.0) | (0.3, 6.0, 10.0) | — | GU |
| 7 | (-0.15, 0.45, -3.0) | (0.3, 0.9, 10.0) | — | GU |
| 8 | (-0.15, 4.05, -3.0) | (0.3, 3.9, 10.0) | — | GU |
| 9 | (-0.15, 1.5, 0.6) | (0.3, 1.2, 2.8) | — | GU |
| 10 | (-0.15, 1.5, -5.0) | (0.3, 1.2, 6.0) | — | GU |
| 11 | (-5.0, 1.5, -5.0) | (0.3, 3.0, 6.0) | — | GU |
| 12 | (-5.0, 1.5, 0.6) | (0.3, 3.0, 2.8) | — | GU |
| 13 | (-11.95, 1.5, -4.0) | (3.5, 3.0, 0.3) | — | GU |
| 14 | (-3.5, 2.85, -3.0) | (7.0, 0.3, 10.0) | — | U |
| 15 | (-13.0, 2.85, -3.0) | (2.0, 0.3, 10.0) | — | U |
| 16 | (-9.5, 2.85, -1.95) | (5.0, 0.3, 7.9) | — | U |
| 17 | (-5.0, 4.5, -5.0) | (0.3, 3.0, 6.0) | — | U |
| 18 | (-5.0, 4.5, 0.6) | (0.3, 3.0, 2.8) | — | U |
| 19 | (-9.5, 3.5, -5.83) | (5.0, 1.0, 0.14) | — | U |
| 20 | (-12.07, 3.5, -6.8) | (0.14, 1.0, 1.8) | — | U |
| 21 | (-9.44855, 1.414251, -6.7) | (5.830952, 0.2, 1.2) | Z 0.5404195 | GU |
| 22 | (0.0, -0.5, -10.0) | (30.0, 1.0, 4.0) | — | P |
| 23 | (0.0, -0.5, 7.0) | (30.0, 1.0, 10.0) | — | P |
| 24 | (-14.5, -0.5, -3.0) | (1.0, 1.0, 10.0) | — | P |
| 25 | (7.5, -0.5, -6.15) | (15.0, 1.0, 3.7) | — | P |
| 26 | (7.5, -0.5, 0.65) | (15.0, 1.0, 2.7) | — | P |
| 27 | (2.6, -0.5, -2.5) | (5.2, 1.0, 3.6) | — | P |
| 28 | (11.9, -0.5, -2.5) | (6.2, 1.0, 3.6) | — | P |
| 29 | (7.0, -1.65, -2.5) | (3.0, 0.3, 3.0) | — | P |
| 30 | (7.75, -0.75, -4.15) | (2.1, 1.5, 0.3) | — | P |
| 31 | (7.0, -0.75, -0.85) | (3.0, 1.5, 0.3) | — | P |
| 32 | (5.35, -0.75, -2.5) | (0.3, 1.5, 3.6) | — | P |
| 33 | (8.65, -0.75, -2.5) | (0.3, 1.5, 3.6) | — | P |
| 34 | (6.1, -0.836619, -3.049972) | (1.2, 0.2, 3.001666) | X 0.5232783 | P |
| 35 | (-7.0, -0.15, 2.0) | (1.8, 0.3, 1.2) | — | GP |
| 36 | (2.5, 0.6, -3.0) | (0.3, 1.2, 4.0) | — | P |

- La caja 21 es la rampa invisible de la escalera: colisiona y navega, pero **no** lleva malla visible. Va en `GU` (ver "Desviaciones").
- Las cajas 22–28 forman el patio y el brocal; las 29–33 el pozo; la 34 la rampa del pozo. La 36 es `RebakePiece`, el bloque de debug del patio.
- Escalones visuales: 10 `MeshInstance3D` con `BoxMesh` de tamaño `(0.5, 0.3, 1.2)` en `x = -11.75 + 0.5 * i`, `y = 0.15 + 0.3 * i`, `z = -6.7`, `i` de 0 a 9. No colisionan y no van en grupos de navegación.
- AABBs de horneado: `ground` = `AABB((-14.4, -0.5, -8.4), (14.8, 1.7, 11.0))`; `upper` = `AABB((-14.4, -0.5, -8.4), (14.8, 4.2, 10.8))`; `patio` = `AABB((-15.2, -2.0, -12.2), (30.4, 2.8, 24.4))`.
- `WellVolume`: `Area3D` en `(7.0, -0.75, -2.5)`, `BoxShape3D` de `(3.0, 1.5, 3.0)`, capa 0, máscara 4, `monitoring = true`, grupo `well_volume`; hijo `Marker3D ExitPoint` local `(-0.9, 0.85, -2.5)` (global `(6.1, 0.1, -5.0)`).
- `WindowPatioLink`: posición `(0, 0.1, -1.4)`, `start_position (1, 0, 0)`, `end_position (-1, 0, 0)`, bidireccional, habilitado, `travel_cost 1.0`.

## Desviaciones verificadas respecto al diseño

Estas seis diferencias están probadas en simulación headless sobre la geometría de arriba. Se documentan aquí porque el diseño fija los valores; el plan los cambia a propósito.

1. **`cell_size = 0.2` en vez de 0.25.** Con `agent_radius = 0.4`, la erosión de Recast a 0.25 cierra huecos de 1,2 m (la puerta sur y la ventana), y el umbral real de paso sube a ~1,5 m. Con 0.2 los huecos de 1,2 m hornean abiertos y la escalera sube de forma fiable. Se fija en `project.godot` (`navigation/3d/default_cell_size=0.2`) y en cada `NavigationMesh` de `house.gd`; el resto de parámetros no cambia.
2. **La rampa de la escalera (caja 21) va en `nav_ground` y `nav_upper`.** Si va solo en `nav_upper`, la región `ground` hornea suelo caminable bajo la rampa y aparecen atajos y giros en U que hacían fallar la subida (2 de 3 corridas). Con ambos grupos la subida fue fiable en 3 de 3 corridas (frames 260, 264 y 335; altura > 2,5 m).

3. **`get_path` se llama `find_path`.** `Node` ya define `get_path() -> NodePath`; GDScript no permite sobrecargarlo con otra firma (error de parseo, verificado). El servicio expone `find_path(from, to, layer)` con el mismo comportamiento de `map_get_path`. Verificado en prototipo headless: ids `ground`/`window_patio`, path de 2 puntos con el link apagado y de 4 con el link encendido.

4. **Los valores de agente del navmesh se cuantizan a múltiplos de `cell_height`.** Godot 4.8 redondea `agent_height` hacia arriba y `agent_max_climb` hacia abajo al hornear (`1.8 → 2.0`, `0.3 → 0.25`) y emite un warning por cada propiedad; GUT 9.7.1 trata esos warnings como errores de test. Se declaran los valores efectivos `agent_height = 2.0` y `agent_max_climb = 0.25` en todos los `NavigationMesh`, con el mismo horneado (4 vértices en la prueba headless) y sin warnings. El agente zombie conserva altura 1,8; su `step_height` se ajusta en la desviación 6 y solo cambia la holgura del navmesh.

5. **`path_desired_distance = 0.6` en vez de 1.0.** Godot mide la distancia al waypoint en 3D y el navmesh horneado queda 0,5 m sobre el origen del zombie; con 1.0 el radio horizontal efectivo es ~0,87 m y el agente salta los vértices de la esquina de la pared en L, empujando contra el muro (fallo intermitente en 2 de 11 corridas). Con 0.6 el radio horizontal baja a ~0,33 m y la prueba en L pasó 15/15. Valores menores que el desfase vertical (p. ej. 0.2) nunca avanzan el primer waypoint y dejan al zombie clavado en el spawn.

6. **`step_height = 0.5` y `StepClimber` recibe el movimiento previo a `move_and_slide()`.** Con `path_desired_distance = 0.6` el zombie llega al waypoint exacto del costado de la rampa de la escalera, donde el navmesh conecta suelo y rampa con 0,25 m de `agent_max_climb` pero el escalón físico mide ~0,45 m; además `move_and_slide()` dejaba la velocidad en cero contra la pared y `StepClimber` no recibía movimiento. Con `step_height = 0.5` y el movimiento pre-colisión el zombie sube la rampa; 5/5 corridas de la suite de navegación verdes.

---
## Task 0 — Rama y línea base

**Archivos:** ninguno.

- [ ] **Paso 1 — crear la rama desde `main`**

```bash
git switch main
git switch -c feat/mvp1-a-casa-navegable
```

- [ ] **Paso 2 — correr la línea base**

```bash
./tools/check.sh
```

Esperado: 16 scripts de test, 68 tests, 68 pasando, 159 asserts, 0 fallos. Si algo falla, detenerse y arreglarlo antes de tocar navegación.

- [ ] **Paso 3 — confirmar el punto de partida**

```bash
git log --oneline -1
```

Esperado: `docs: add approved MVP-1 house design`. Sin commit en este task.

---

## Task 1 — `NavigationService` y `cell_size` 0.2

**Archivos:**

- Crear: `game/navigation/navigation_service.gd`
- Crear: `tests/unit/test_navigation_service.gd`
- Modificar: `project.godot`

**Interfaces:**

- Consume: `NavigationServer3D.map_get_path(map, from, to, optimize, layer)`, `NavigationRegion3D.bake_navigation_mesh(on_thread)`, señales `bake_finished`, `NavigationLink3D.enabled/travel_cost/enter_cost`.
- Produce: `class_name NavigationService extends Node`, grupo `navigation_service`, señales `navigation_ready` y `region_rebaked(region_id: StringName)`; métodos `find_path(from: Vector3, to: Vector3, layer: int = 1) -> PackedVector3Array`, `is_reachable(from: Vector3, to: Vector3, layer: int = 1) -> bool`, `register_region(region: NavigationRegion3D, region_id: StringName) -> void`, `mark_region_dirty(region_id: StringName) -> void`, `register_link(link: NavigationLink3D, link_id: StringName) -> void`, `set_link_enabled(link_id: StringName, enabled: bool) -> void`, `set_link_cost(link_id: StringName, cost: float) -> void`, `wait_until_ready() -> void`.

- [ ] **Paso 1 — escribir el test que falla**

Crear `tests/unit/test_navigation_service.gd`:

```gdscript
extends GutTest

const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const GROUP := &"nav_test"


func _make_root() -> Node3D:
	var root := Node3D.new()
	add_child_autofree(root)
	return root


func _nav_mesh(source_group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = source_group
	mesh.geometry_collision_mask = 2
	mesh.cell_size = 0.2
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.4
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.filter_baking_aabb = aabb
	return mesh


func _box(parent: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = position
	body.add_to_group(GROUP)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


func _add_region(root: Node3D, region_name: String, aabb: AABB) -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	region.name = region_name
	region.navigation_mesh = _nav_mesh(GROUP, aabb)
	root.add_child(region)
	return region


func _add_flat(root: Node3D) -> NavigationRegion3D:
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0))
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	return _add_region(root, "GroundRegion", aabb)


func _add_wall_and_link(root: Node3D) -> void:
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0))
	_box(root, Vector3(0.0, 1.5, 0.0), Vector3(0.3, 3.0, 10.0))
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	_add_region(root, "GroundRegion", aabb)
	var link := NavigationLink3D.new()
	link.name = "WindowPatioLink"
	link.start_position = Vector3(-1.2, 0.1, 0.0)
	link.end_position = Vector3(1.2, 0.1, 0.0)
	link.bidirectional = true
	link.enabled = false
	root.add_child(link)


func _path_length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func test_default_navigation_cell_size_is_twenty_centimeters() -> void:
	var value := float(ProjectSettings.get_setting("navigation/3d/default_cell_size", 0.25))
	assert_almost_eq(value, 0.2, 0.001)


func test_navigation_ready_emits_once_and_bakes_a_flat_region() -> void:
	var root := _make_root()
	_add_flat(root)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	watch_signals(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	await wait_physics_frames(10)
	assert_signal_emit_count(service, "navigation_ready", 1)
	var from := Vector3(-2.0, 0.1, 0.0)
	var to := Vector3(2.0, 0.1, 0.0)
	assert_gt(service.find_path(from, to).size(), 0)
	assert_true(service.is_reachable(from, to))
	await service.wait_until_ready()
	assert_true(service.is_reachable(from, to))


func test_wall_blocks_the_path_until_the_link_is_enabled() -> void:
	var root := _make_root()
	_add_wall_and_link(root)
	var service: NavigationService = ServiceScript.new()
	service.register_region(root.get_node("GroundRegion") as NavigationRegion3D, &"ground")
	service.register_link(root.get_node("WindowPatioLink") as NavigationLink3D, &"window_patio")
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-3.0, 0.1, 0.0)
	var to := Vector3(3.0, 0.1, 0.0)
	assert_false(service.is_reachable(from, to))
	service.set_link_enabled(&"window_patio", true)
	await wait_physics_frames(3)
	assert_true(service.is_reachable(from, to))
	assert_gt(service.find_path(from, to).size(), 2)


func test_set_link_cost_keeps_the_link_route() -> void:
	var root := _make_root()
	_add_wall_and_link(root)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-3.0, 0.1, 0.0)
	var to := Vector3(3.0, 0.1, 0.0)
	service.set_link_enabled(&"window_patio", true)
	await wait_physics_frames(3)
	var before := service.find_path(from, to)
	service.set_link_cost(&"window_patio", 3.0)
	await wait_physics_frames(3)
	var after := service.find_path(from, to)
	assert_almost_eq(_path_length(after), _path_length(before), 0.01)
	assert_true(service.is_reachable(from, to))


func test_mark_region_dirty_rebakes_and_changes_the_route() -> void:
	var root := _make_root()
	_box(root, Vector3(0.0, -0.15, 0.0), Vector3(12.0, 0.3, 10.0))
	var blocker := _box(root, Vector3(0.0, 0.6, -1.5), Vector3(0.3, 1.2, 4.0))
	var aabb := AABB(Vector3(-6.5, -1.0, -5.5), Vector3(13.0, 4.0, 11.0))
	_add_region(root, "GroundRegion", aabb)
	var service: NavigationService = ServiceScript.new()
	root.add_child(service)
	await wait_for_signal(service.navigation_ready, 15.0)
	var from := Vector3(-2.0, 0.1, -3.0)
	var to := Vector3(2.0, 0.1, -3.0)
	var blocked := _path_length(service.find_path(from, to))
	assert_almost_eq(blocked, 4.41, 0.3)
	blocker.collision_layer = 0
	watch_signals(service)
	service.mark_region_dirty(&"ground")
	await wait_for_signal(service.region_rebaked, 10.0)
	assert_signal_emit_count(service, "region_rebaked", 1)
	await wait_physics_frames(4)
	var clear := _path_length(service.find_path(from, to))
	assert_almost_eq(clear, 4.0, 0.5)
	assert_gt(blocked - clear, 0.3)
```

- [ ] **Paso 2 — ver el test fallar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_navigation_service.gd
```

Esperado: falla por `navigation_service.gd` inexistente y por `navigation/3d/default_cell_size`.

- [ ] **Paso 3 — fijar el tamaño de celda por defecto**

Agregar al final de `project.godot` (después del bloque `[input]`):

```ini
[navigation]

3d/default_cell_size=0.2
```

- [ ] **Paso 4 — implementar el servicio**

Crear `game/navigation/navigation_service.gd`:

```gdscript
class_name NavigationService
extends Node

signal navigation_ready
signal region_rebaked(region_id: StringName)

const GROUP := &"navigation_service"
const SYNC_FRAMES := 2
const SETTLE_FRAMES := 4

var _regions: Dictionary = {}
var _links: Dictionary = {}
var _map: RID
var _is_ready := false
var _is_syncing := false


func _ready() -> void:
	add_to_group(GROUP)
	var world := get_viewport().find_world_3d()
	if world == null:
		push_error("NavigationService needs a World3D")
		return
	_map = world.navigation_map
	_discover()
	_sync_map()


func wait_until_ready() -> void:
	if _is_ready:
		return
	await navigation_ready


func find_path(from: Vector3, to: Vector3, layer: int = 1) -> PackedVector3Array:
	if not _is_ready:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(_map, from, to, true, layer)


func is_reachable(from: Vector3, to: Vector3, layer: int = 1) -> bool:
	var path := find_path(from, to, layer)
	if path.is_empty():
		return false
	var last := path[path.size() - 1]
	var flat := Vector2(last.x - to.x, last.z - to.z)
	return flat.length() < 0.5 and absf(last.y - to.y) < 1.0


func register_region(region: NavigationRegion3D, region_id: StringName) -> void:
	if region == null or _regions.has(region_id):
		return
	_regions[region_id] = region


func register_link(link: NavigationLink3D, link_id: StringName) -> void:
	if link == null or _links.has(link_id):
		return
	_links[link_id] = link


func mark_region_dirty(region_id: StringName) -> void:
	var region := _regions.get(region_id) as NavigationRegion3D
	if region == null or not region.is_inside_tree():
		return
	region.bake_navigation_mesh(true)
	await region.bake_finished
	for i in SETTLE_FRAMES:
		await get_tree().physics_frame
	region_rebaked.emit(region_id)


func set_link_enabled(link_id: StringName, enabled: bool) -> void:
	var link := _links.get(link_id) as NavigationLink3D
	if link != null:
		link.enabled = enabled


func set_link_cost(link_id: StringName, cost: float) -> void:
	var link := _links.get(link_id) as NavigationLink3D
	if link != null:
		link.travel_cost = maxf(cost, 0.0)
		link.enter_cost = 0.0


func _discover() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for node in parent.find_children("*", "NavigationRegion3D", true, false):
		var region := node as NavigationRegion3D
		if region != null:
			register_region(region, _id_for(region.name, "Region"))
	for node in parent.find_children("*", "NavigationLink3D", true, false):
		var link := node as NavigationLink3D
		if link != null:
			register_link(link, _id_for(link.name, "Link"))


func _id_for(node_name: String, suffix: String) -> StringName:
	return StringName(node_name.trim_suffix(suffix).to_snake_case())


func _sync_map() -> void:
	if _is_syncing:
		return
	_is_syncing = true
	for i in SYNC_FRAMES:
		await get_tree().physics_frame
	for region in _regions.values():
		var nav_region := region as NavigationRegion3D
		if nav_region == null or not nav_region.is_inside_tree():
			continue
		nav_region.bake_navigation_mesh(true)
		await nav_region.bake_finished
	for i in SETTLE_FRAMES:
		await get_tree().physics_frame
	_is_syncing = false
	_is_ready = true
	navigation_ready.emit()
```

- [ ] **Paso 5 — ver el test pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_navigation_service.gd
```

Esperado: 5 tests, 0 fallos. Si el rebake emite antes de que el test empiece a escuchar, el `wait_for_signal` expira: en ese caso el bug es del test (debe registrar `watch_signals` antes de llamar a `mark_region_dirty`), no del servicio.

- [ ] **Paso 6 — correr el gate completo y commitear**

```bash
./tools/check.sh
git add project.godot game/navigation/navigation_service.gd tests/unit/test_navigation_service.gd
git add tests/unit/test_navigation_service.gd.uid 2>/dev/null || true
git commit -m "feat: add navigation service with runtime baking"
```

---
## Task 2 — `house.tscn`, geometría graybox y rutas

**Archivos:**

- Crear: `game/levels/house.tscn`
- Crear: `game/levels/house.gd`
- Crear: `tests/integration/test_house_scene.gd`

**Interfaces:**

- Consume: `NavigationService` del Task 1; constantes y tabla de la sección "Geometría de referencia".
- Produce: `class_name House extends Node3D` con hijos `Geometry` (contenedor), `GroundRegion`, `UpperRegion`, `PatioRegion`, `WindowPatioLink`, `WellVolume/ExitPoint` y el nodo `Geometry/RebakePiece`; la geometría se construye en `_ready()` antes de que el `NavigationService` hornee.

- [ ] **Paso 1 — escribir el test que falla**

Crear `tests/integration/test_house_scene.gd`:

```gdscript
extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")

var _root: Node3D
var _house: House
var _service: NavigationService


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func after_each() -> void:
	Engine.time_scale = 1.0


func _spawn_world(with_service := true) -> void:
	_house = HouseScene.instantiate()
	_root.add_child(_house)
	if with_service:
		_service = ServiceScript.new()
		_root.add_child(_service)
		await wait_for_signal(_service.navigation_ready, 20.0)


func _path_length(path: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_house_builds_graybox_geometry_regions_and_marks() -> void:
	await _spawn_world(false)
	assert_not_null(_house.get_node_or_null("GroundRegion"))
	assert_not_null(_house.get_node_or_null("UpperRegion"))
	assert_not_null(_house.get_node_or_null("PatioRegion"))
	assert_not_null(_house.get_node_or_null("WindowPatioLink"))
	var well := _house.get_node_or_null("WellVolume") as Area3D
	assert_not_null(well)
	if well == null:
		return
	assert_true(well.is_in_group(&"well_volume"))
	assert_eq(well.collision_mask, 4)
	assert_not_null(well.get_node_or_null("ExitPoint"))
	var geometry := _house.get_node("Geometry")
	var statics := 0
	var meshes := 0
	for child in geometry.get_children():
		if child is StaticBody3D:
			statics += 1
			assert_eq((child as StaticBody3D).collision_layer, 2)
		elif child is MeshInstance3D:
			meshes += 1
	assert_eq(statics, 36)
	assert_eq(meshes, 10)
	var piece := geometry.get_node_or_null("RebakePiece") as StaticBody3D
	assert_not_null(piece)
	if piece == null:
		return
	assert_eq(piece.collision_layer, 2)


func test_house_routes_reach_the_upper_floor_and_the_well_exit() -> void:
	await _spawn_world()
	var ground := Vector3(-7.0, 0.1, 0.0)
	var upper := Vector3(-3.0, 3.1, 0.0)
	var up_path := _service.find_path(ground, upper)
	assert_gt(up_path.size(), 10)
	assert_almost_eq(_path_length(up_path), 21.6, 1.5)
	assert_almost_eq(up_path[up_path.size() - 1].y, 3.5, 0.2)
	assert_true(_service.is_reachable(ground, upper))
	var well_bottom := Vector3(7.0, -1.4, -2.5)
	var exit := Vector3(6.1, 0.1, -5.0)
	var exit_path := _service.find_path(well_bottom, exit)
	assert_gt(exit_path.size(), 4)
	assert_almost_eq(_path_length(exit_path), 4.3, 1.0)
	assert_true(_service.is_reachable(well_bottom, exit))


func test_window_link_shortens_the_route_from_the_patio() -> void:
	await _spawn_world()
	var from := Vector3(3.0, 0.1, -1.4)
	var to := Vector3(-2.0, 0.1, -1.4)
	var linked := _service.find_path(from, to)
	assert_gt(linked.size(), 3)
	assert_almost_eq(_path_length(linked), 6.3, 0.8)
	assert_true(_service.is_reachable(from, to))
	_service.set_link_enabled(&"window_patio", false)
	await wait_physics_frames(3)
	var blocked := _service.find_path(from, to)
	assert_gt(blocked.size(), 1)
	assert_almost_eq(_path_length(blocked), 4.1, 0.8)
	assert_false(_service.is_reachable(from, to))
	assert_gt(_flat_distance(blocked[blocked.size() - 1], to), 1.5)
	_service.set_link_enabled(&"window_patio", true)
	await wait_physics_frames(3)
	assert_true(_service.is_reachable(from, to))
```

- [ ] **Paso 2 — ver el test fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

Esperado: falla porque `res://game/levels/house.tscn` no existe.

- [ ] **Paso 3 — crear la escena**

Crear `game/levels/house.tscn`:

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://game/levels/house.gd" id="1"]

[sub_resource type="BoxShape3D" id="BoxShape3D_well"]
size = Vector3(3, 1.5, 3)

[node name="House" type="Node3D"]
script = ExtResource("1")

[node name="Geometry" type="Node3D" parent="."]

[node name="GroundRegion" type="NavigationRegion3D" parent="."]

[node name="UpperRegion" type="NavigationRegion3D" parent="."]

[node name="PatioRegion" type="NavigationRegion3D" parent="."]

[node name="WindowPatioLink" type="NavigationLink3D" parent="."]
position = Vector3(0, 0.1, -1.4)
start_position = Vector3(1, 0, 0)
end_position = Vector3(-1, 0, 0)
bidirectional = true

[node name="WellVolume" type="Area3D" parent="." groups=["well_volume"]]
collision_layer = 0
collision_mask = 4
monitoring = true
position = Vector3(7, -0.75, -2.5)

[node name="CollisionShape3D" type="CollisionShape3D" parent="WellVolume"]
shape = SubResource("BoxShape3D_well")

[node name="ExitPoint" type="Marker3D" parent="WellVolume"]
position = Vector3(-0.9, 0.85, -2.5)
```

- [ ] **Paso 4 — crear `house.gd` con la tabla exacta**

Crear `game/levels/house.gd`:

```gdscript
class_name House
extends Node3D

const WALL_LAYER := 2
const GROUND_GROUP := &"nav_ground"
const UPPER_GROUP := &"nav_upper"
const PATIO_GROUP := &"nav_patio"
const NAV_CELL_SIZE := 0.2
const NAV_CELL_HEIGHT := 0.25
const NAV_AGENT_RADIUS := 0.4
const NAV_AGENT_HEIGHT := 2.0
const NAV_MAX_CLIMB := 0.25
const NAV_MAX_SLOPE := 45.0
const STAIR_STEPS := 10
const STAIR_BOTTOM_X := -11.75
const STAIR_STEP_WIDTH := 0.5
const STAIR_STEP_HEIGHT := 0.3
const STAIR_STEP_DEPTH := 1.2
const STAIR_Z := -6.7

@onready var geometry: Node3D = $Geometry
@onready var ground_region: NavigationRegion3D = $GroundRegion
@onready var upper_region: NavigationRegion3D = $UpperRegion
@onready var patio_region: NavigationRegion3D = $PatioRegion

var _material: StandardMaterial3D


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.55, 0.57, 0.6)
	_material.roughness = 0.9
	_build_regions()
	_build_house()
	_build_stair_steps()


func _build_regions() -> void:
	var ground_aabb := AABB(Vector3(-14.4, -0.5, -8.4), Vector3(14.8, 1.7, 11.0))
	var upper_aabb := AABB(Vector3(-14.4, -0.5, -8.4), Vector3(14.8, 4.2, 10.8))
	var patio_aabb := AABB(Vector3(-15.2, -2.0, -12.2), Vector3(30.4, 2.8, 24.4))
	ground_region.navigation_mesh = _nav_mesh(GROUND_GROUP, ground_aabb)
	upper_region.navigation_mesh = _nav_mesh(UPPER_GROUP, upper_aabb)
	patio_region.navigation_mesh = _nav_mesh(PATIO_GROUP, patio_aabb)


func _nav_mesh(source_group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = source_group
	mesh.geometry_collision_mask = WALL_LAYER
	mesh.cell_size = NAV_CELL_SIZE
	mesh.cell_height = NAV_CELL_HEIGHT
	mesh.agent_radius = NAV_AGENT_RADIUS
	mesh.agent_height = NAV_AGENT_HEIGHT
	mesh.agent_max_climb = NAV_MAX_CLIMB
	mesh.agent_max_slope = NAV_MAX_SLOPE
	mesh.filter_baking_aabb = aabb
	return mesh


func _build_house() -> void:
	var both: Array[StringName] = [GROUND_GROUP, UPPER_GROUP]
	var upper: Array[StringName] = [UPPER_GROUP]
	var patio: Array[StringName] = [PATIO_GROUP]
	var ground_patio: Array[StringName] = [GROUND_GROUP, PATIO_GROUP]
	_box(Vector3(-7.0, -0.15, -3.0), Vector3(14.0, 0.3, 10.0), both)
	_box(Vector3(-10.8, 3.0, 1.85), Vector3(6.4, 6.0, 0.3), both)
	_box(Vector3(-3.2, 3.0, 1.85), Vector3(6.4, 6.0, 0.3), both)
	_box(Vector3(-7.0, 4.1, 1.85), Vector3(1.2, 3.8, 0.3), both)
	_box(Vector3(-7.0, 3.0, -7.85), Vector3(14.0, 6.0, 0.3), both)
	_box(Vector3(-13.85, 3.0, -3.0), Vector3(0.3, 6.0, 10.0), both)
	_box(Vector3(-0.15, 0.45, -3.0), Vector3(0.3, 0.9, 10.0), both)
	_box(Vector3(-0.15, 4.05, -3.0), Vector3(0.3, 3.9, 10.0), both)
	_box(Vector3(-0.15, 1.5, 0.6), Vector3(0.3, 1.2, 2.8), both)
	_box(Vector3(-0.15, 1.5, -5.0), Vector3(0.3, 1.2, 6.0), both)
	_box(Vector3(-5.0, 1.5, -5.0), Vector3(0.3, 3.0, 6.0), both)
	_box(Vector3(-5.0, 1.5, 0.6), Vector3(0.3, 3.0, 2.8), both)
	_box(Vector3(-11.95, 1.5, -4.0), Vector3(3.5, 3.0, 0.3), both)
	_box(Vector3(-3.5, 2.85, -3.0), Vector3(7.0, 0.3, 10.0), upper)
	_box(Vector3(-13.0, 2.85, -3.0), Vector3(2.0, 0.3, 10.0), upper)
	_box(Vector3(-9.5, 2.85, -1.95), Vector3(5.0, 0.3, 7.9), upper)
	_box(Vector3(-5.0, 4.5, -5.0), Vector3(0.3, 3.0, 6.0), upper)
	_box(Vector3(-5.0, 4.5, 0.6), Vector3(0.3, 3.0, 2.8), upper)
	_box(Vector3(-9.5, 3.5, -5.83), Vector3(5.0, 1.0, 0.14), upper)
	_box(Vector3(-12.07, 3.5, -6.8), Vector3(0.14, 1.0, 1.8), upper)
	_box(Vector3(-9.44855, 1.414251, -6.7), Vector3(5.830952, 0.2, 1.2), both, Vector3(0, 0, 0.5404195), false)
	_box(Vector3(0.0, -0.5, -10.0), Vector3(30.0, 1.0, 4.0), patio)
	_box(Vector3(0.0, -0.5, 7.0), Vector3(30.0, 1.0, 10.0), patio)
	_box(Vector3(-14.5, -0.5, -3.0), Vector3(1.0, 1.0, 10.0), patio)
	_box(Vector3(7.5, -0.5, -6.15), Vector3(15.0, 1.0, 3.7), patio)
	_box(Vector3(7.5, -0.5, 0.65), Vector3(15.0, 1.0, 2.7), patio)
	_box(Vector3(2.6, -0.5, -2.5), Vector3(5.2, 1.0, 3.6), patio)
	_box(Vector3(11.9, -0.5, -2.5), Vector3(6.2, 1.0, 3.6), patio)
	_box(Vector3(7.0, -1.65, -2.5), Vector3(3.0, 0.3, 3.0), patio)
	_box(Vector3(7.75, -0.75, -4.15), Vector3(2.1, 1.5, 0.3), patio)
	_box(Vector3(7.0, -0.75, -0.85), Vector3(3.0, 1.5, 0.3), patio)
	_box(Vector3(5.35, -0.75, -2.5), Vector3(0.3, 1.5, 3.6), patio)
	_box(Vector3(8.65, -0.75, -2.5), Vector3(0.3, 1.5, 3.6), patio)
	_box(Vector3(6.1, -0.836619, -3.049972), Vector3(1.2, 0.2, 3.001666), patio, Vector3(0.5232783, 0, 0))
	_box(Vector3(-7.0, -0.15, 2.0), Vector3(1.8, 0.3, 1.2), ground_patio)
	var piece := _box(Vector3(2.5, 0.6, -3.0), Vector3(0.3, 1.2, 4.0), patio)
	piece.name = "RebakePiece"


func _box(
	position: Vector3,
	size: Vector3,
	groups: Array[StringName],
	rotation := Vector3.ZERO,
	with_mesh := true
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	body.position = position
	body.rotation = rotation
	for group in groups:
		body.add_to_group(group)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if with_mesh:
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh_instance.mesh = mesh
		mesh_instance.material_override = _material
		body.add_child(mesh_instance)
	geometry.add_child(body)
	return body


func _build_stair_steps() -> void:
	for i in STAIR_STEPS:
		var step := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(STAIR_STEP_WIDTH, STAIR_STEP_HEIGHT, STAIR_STEP_DEPTH)
		step.mesh = mesh
		step.material_override = _material
		step.position = Vector3(
			STAIR_BOTTOM_X + STAIR_STEP_WIDTH * i,
			STAIR_STEP_HEIGHT * 0.5 + STAIR_STEP_HEIGHT * i,
			STAIR_Z
		)
		geometry.add_child(step)
```

- [ ] **Paso 5 — ver el test pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

Esperado: 3 tests, 0 fallos. Los valores 21.6 m, 4.3 m, 6.3 m y 4.1 m son los medidos en la simulación; la tolerancia absorbe el redondeo de Recast.

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/levels/house.tscn game/levels/house.gd tests/integration/test_house_scene.gd
git add game/levels/house.gd.uid tests/integration/test_house_scene.gd.uid 2>/dev/null || true
git commit -m "feat: add navigable two-story house"
```

---
## Task 3 — `RebakePiece` y toggle F3

**Archivos:**

- Modificar: `project.godot` (acción `debug_rebake`)
- Modificar: `game/levels/house.gd`
- Modificar: `tests/integration/test_house_scene.gd`

**Interfaces:**

- Consume: `NavigationService.GROUP`, `mark_region_dirty(region_id) -> void`, señal `region_rebaked` (Task 1); `House` y `RebakePiece` (Task 2).
- Produce: `House.toggle_rebake_piece() -> void` y la acción de input `debug_rebake` (F3). Una pulsación alterna `RebakePiece.collision_layer` entre 2 y 0 y pide el rebake de `patio`; `echo` y repetición no cuentan como pulsación nueva.

- [ ] **Paso 1 — añadir los tests que fallan**

Al final de `tests/integration/test_house_scene.gd`:

```gdscript
func test_toggle_rebake_piece_reroutes_the_patio() -> void:
	await _spawn_world()
	var from := Vector3(0.0, 0.1, -3.0)
	var to := Vector3(5.0, 0.1, -3.0)
	var blocked := _path_length(_service.find_path(from, to))
	assert_almost_eq(blocked, 6.9, 0.8)
	_house.toggle_rebake_piece()
	await wait_for_signal(_service.region_rebaked, 10.0)
	await wait_physics_frames(4)
	var clear := _path_length(_service.find_path(from, to))
	assert_almost_eq(clear, 4.6, 0.8)
	assert_gt(blocked - clear, 1.5)
	_house.toggle_rebake_piece()
	await wait_for_signal(_service.region_rebaked, 10.0)
	await wait_physics_frames(4)
	assert_almost_eq(_path_length(_service.find_path(from, to)), 6.9, 0.8)


func test_f3_echo_and_repeat_do_not_flip_the_piece_twice() -> void:
	await _spawn_world(false)
	var piece := _house.get_node("Geometry/RebakePiece") as StaticBody3D
	var before := piece.collision_layer
	var echo := InputEventKey.new()
	echo.physical_keycode = KEY_F3
	echo.pressed = true
	echo.echo = true
	_house._unhandled_input(echo)
	assert_eq(piece.collision_layer, before)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F3
	press.pressed = true
	_house._unhandled_input(press)
	assert_ne(piece.collision_layer, before)
```

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

Esperado: falla porque `House.toggle_rebake_piece()` no existe y porque la acción `debug_rebake` no está en el `InputMap`.

- [ ] **Paso 3 — registrar F3**

En `project.godot`, dentro de `[input]`, después del bloque `restart` y antes de `[navigation]`, agregar:

```ini
debug_rebake={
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
"physical_keycode": 4194334,
"key_label": 0,
"unicode": 0,
"location": 0,
"echo": false,
"script": null
)]
}
```

- [ ] **Paso 4 — implementar el toggle en `house.gd`**

Agregar la constante junto a las demás:

```gdscript
const DEBUG_REBAKE_ACTION := &"debug_rebake"
```

Agregar la variable junto a `_material`:

```gdscript
var _rebake_piece: StaticBody3D
```

Al final de `_build_house()`, reemplazar las dos últimas líneas:

```gdscript
	var piece := _box(Vector3(2.5, 0.6, -3.0), Vector3(0.3, 1.2, 4.0), patio)
	piece.name = "RebakePiece"
```

por:

```gdscript
	_rebake_piece = _box(Vector3(2.5, 0.6, -3.0), Vector3(0.3, 1.2, 4.0), patio)
	_rebake_piece.name = "RebakePiece"
```

Y agregar al final del archivo:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(DEBUG_REBAKE_ACTION):
		toggle_rebake_piece()


func toggle_rebake_piece() -> void:
	if _rebake_piece == null:
		return
	var layer := 0 if _rebake_piece.collision_layer != 0 else WALL_LAYER
	_rebake_piece.collision_layer = layer
	_request_rebake(&"patio")


func _request_rebake(region_id: StringName) -> void:
	var services := get_tree().get_nodes_in_group(NavigationService.GROUP)
	if services.is_empty():
		return
	var service := services[0] as NavigationService
	if service == null:
		return
	await service.mark_region_dirty(region_id)
```

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

Esperado: 5 tests, 0 fallos. El segundo toggle debe volver a 6.9 m; si no vuelve, el rebake se pidió antes de que el servicio terminara el primero.

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add project.godot game/levels/house.gd tests/integration/test_house_scene.gd
git commit -m "feat: add F3 debug rebake toggle for the patio"
```

---
## Task 4 — CHASE con `NavigationAgent3D`

**Archivos:**

- Modificar: `game/zombies/zombie.tscn`
- Modificar: `game/zombies/zombie.gd`
- Crear: `tests/integration/test_zombie_navigation.gd`

**Interfaces:**

- Consume: `House` y `NavigationService` (Tasks 2–3); `StepClimber.try_step_up(body, motion, height, forward) -> bool`; FSM y combate actuales.
- Produce: nodo hijo `NavigationAgent3D` en `zombie.tscn`; en `zombie.gd` los exports `path_update_interval`/`path_update_jitter`, el estado interno `_use_agent_velocity`, `_safe_velocity`, `_path_update_timer`, y los helpers `_enter_chase()`, `_stop_agent()`, `_separation_vector()` que usan los Tasks 5–6. El path manda; el steering directo solo actúa con path vacío.

- [ ] **Paso 1 — escribir los tests que fallan**

Crear `tests/integration/test_zombie_navigation.gd`:

```gdscript
extends GutTest

const HouseScene := preload("res://game/levels/house.tscn")
const ServiceScript := preload("res://game/navigation/navigation_service.gd")
const ZombieScene := preload("res://game/zombies/zombie.tscn")
const NAV_GROUP := &"nav_test"

var _root: Node3D
var _service: NavigationService


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)


func _box(position: Vector3, size: Vector3, group := &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = position
	if group != &"":
		body.add_to_group(group)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_root.add_child(body)
	return body


func _nav_mesh(group: StringName, aabb: AABB) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = group
	mesh.geometry_collision_mask = 2
	mesh.cell_size = 0.2
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.4
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.filter_baking_aabb = aabb
	return mesh


func _add_service(group: StringName, aabb: AABB) -> void:
	var region := NavigationRegion3D.new()
	region.name = "GroundRegion"
	region.navigation_mesh = _nav_mesh(group, aabb)
	_root.add_child(region)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 20.0)


func _spawn_target(position: Vector3) -> Node3D:
	var target := Node3D.new()
	target.position = position
	target.add_to_group("player")
	_root.add_child(target)
	return target


func _spawn_zombie(position: Vector3) -> Zombie:
	var zombie: Zombie = ZombieScene.instantiate()
	zombie.position = position
	_root.add_child(zombie)
	return zombie


func _flat_distance(a: Node3D, b: Node3D) -> float:
	return Vector2(
		a.global_position.x - b.global_position.x,
		a.global_position.z - b.global_position.z
	).length()


func test_chase_without_navmesh_uses_direct_steering() -> void:
	_box(Vector3(0.0, -0.5, 0.0), Vector3(30.0, 1.0, 30.0))
	var target := _spawn_target(Vector3(0.0, 0.1, 5.0))
	var zombie := _spawn_zombie(Vector3(0.0, 0.05, 0.0))
	await wait_physics_frames(90)
	assert_lt(_flat_distance(zombie, target), 3.0)


func test_zombie_goes_around_an_l_wall() -> void:
	_box(Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0), NAV_GROUP)
	_box(Vector3(0.0, 1.5, 2.0), Vector3(0.3, 3.0, 6.0), NAV_GROUP)
	_box(Vector3(2.0, 1.5, -1.0), Vector3(4.0, 3.0, 0.3), NAV_GROUP)
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	await _add_service(NAV_GROUP, aabb)
	var target := _spawn_target(Vector3(4.0, 0.1, 2.0))
	var zombie := _spawn_zombie(Vector3(-4.0, 0.05, 2.0))
	var arrived := false
	for frame in 360:
		await wait_physics_frames(1)
		if _flat_distance(zombie, target) < 2.0:
			arrived = true
			break
	assert_true(arrived)


func test_unreachable_target_stops_at_the_last_path_point() -> void:
	_box(Vector3(0.0, -0.15, 0.0), Vector3(20.0, 0.3, 10.0), NAV_GROUP)
	_box(Vector3(0.0, 1.5, 0.0), Vector3(0.3, 3.0, 10.0), NAV_GROUP)
	var aabb := AABB(Vector3(-10.5, -1.0, -5.5), Vector3(21.0, 4.0, 11.0))
	await _add_service(NAV_GROUP, aabb)
	var target := _spawn_target(Vector3(4.0, 0.1, 0.0))
	var zombie := _spawn_zombie(Vector3(-4.0, 0.05, 0.0))
	await wait_physics_frames(10)
	var agent := zombie.get_node("NavigationAgent3D") as NavigationAgent3D
	assert_false(agent.is_target_reachable())
	var max_x := -999.0
	for frame in 240:
		await wait_physics_frames(1)
		max_x = maxf(max_x, zombie.global_position.x)
	assert_lt(max_x, -0.6)
	assert_lt(zombie.global_position.x, -1.0)
	assert_gt(zombie.global_position.x, -2.2)
	assert_lt(absf(zombie.velocity.x), 0.6)


func test_zombie_climbs_the_house_stairs() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var target := _spawn_target(Vector3(-3.0, 3.05, 0.0))
	var zombie := _spawn_zombie(Vector3(-7.0, 0.05, 0.0))
	var max_y := -999.0
	for frame in 900:
		await wait_physics_frames(1)
		max_y = maxf(max_y, zombie.global_position.y)
		if max_y > 2.5:
			break
	assert_gt(max_y, 2.5)
```

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

Esperado: falla porque `zombie.tscn` no tiene `NavigationAgent3D` y el zombie sigue con steering directo (la prueba de la pared en L y la de la escalera no llegan).

- [ ] **Paso 3 — agregar el agente a la escena**

En `game/zombies/zombie.tscn`, después de `BodyMesh`:

```ini
[node name="NavigationAgent3D" type="NavigationAgent3D" parent="."]
radius = 0.4
height = 1.8
max_speed = 4.2
avoidance_enabled = true
neighbor_distance = 2.0
max_neighbors = 8
time_horizon_agents = 0.5
path_desired_distance = 0.6
target_desired_distance = 1.0
```

- [ ] **Paso 4 — implementar el seguimiento de path**

En `game/zombies/zombie.gd`:

1. Agregar exports después de `vertical_tolerance`:

```gdscript
@export var path_update_interval: float = 0.5
@export var path_update_jitter: float = 0.2
```

2. Agregar variables después de `_move_speed`:

```gdscript
var _agent: NavigationAgent3D
var _safe_velocity := Vector3.ZERO
var _use_agent_velocity := false
var _path_update_timer := 0.0
var _has_path := false
```

3. En `_ready()`, después de asignar `_base_color`:

```gdscript
	_agent = $NavigationAgent3D
	_agent.velocity_computed.connect(_on_velocity_computed)
```

4. Reemplazar `_physics_process` completo:

```gdscript
func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_state(delta)
	velocity.y = PlayerMotion.apply_gravity(velocity.y, gravity, delta)
	if _use_agent_velocity:
		velocity.x = _safe_velocity.x
		velocity.z = _safe_velocity.z
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	move_and_slide()
	if state == State.CHASE and _use_agent_velocity and is_on_floor() and is_on_wall():
		StepClimber.try_step_up(self, motion, step_height, step_forward)
```

`StepClimber` solo actúa con path (`_use_agent_velocity`); en el fallback directo se apaga a propósito porque en la simulación rompía la subida de la escalera. El movimiento se calcula antes de `move_and_slide()` para que `StepClimber` reciba dirección aunque la colisión deje la velocidad en cero (ver desviación 6).

5. Reemplazar `_chase()` por `_chase(delta: float)` y agregar los helpers:

```gdscript
func _chase(delta: float) -> void:
	if _target == null:
		_stop_agent()
		return
	if _is_target_in_reach():
		_enter_windup()
		return
	_path_update_timer -= delta
	var path := _agent.get_current_navigation_path()
	var next := _agent.get_next_path_position()
	if path.is_empty():
		_agent.velocity = Vector3.ZERO
		if _has_path:
			_use_agent_velocity = false
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			_use_agent_velocity = false
			var direction := _steering_direction()
			velocity.x = direction.x * _move_speed
			velocity.z = direction.z * _move_speed
	else:
		_has_path = true
		_use_agent_velocity = true
		var desired := Vector3.ZERO
		if not _agent.is_navigation_finished():
			var flat := Vector3(next.x - global_position.x, 0.0, next.z - global_position.z)
			if flat.length() > 0.05:
				var combined := flat.normalized() + _separation_vector() * separation_weight
				if combined.length_squared() > 0.0001:
					desired = combined.normalized() * _move_speed
		if not _agent.is_target_reachable():
			var last := path[path.size() - 1]
			var to_last := Vector2(last.x - global_position.x, last.z - global_position.z)
			if to_last.length() < _agent.target_desired_distance:
				desired = Vector3.ZERO
		_agent.velocity = desired
	if _path_update_timer <= 0.0:
		_agent.target_position = _target.global_position
		var jitter := path_update_jitter
		_path_update_timer = randf_range(
			path_update_interval - jitter, path_update_interval + jitter
		)


func _enter_chase() -> void:
	state = State.CHASE
	_path_update_timer = 0.0
	_stop_agent()


func _stop_agent() -> void:
	_use_agent_velocity = false
	_safe_velocity = Vector3.ZERO
	_agent.velocity = Vector3.ZERO
	velocity.x = 0.0
	velocity.z = 0.0


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	_safe_velocity = Vector3(safe_velocity.x, 0.0, safe_velocity.z)
```

`_has_path` evita que un path vacío transitorio (p. ej. al recalcular el destino cada 0,5 s) caiga al steering directo contra la pared después de haber seguido un path. Para destinos inalcanzables se frena explícitamente al entrar dentro de `target_desired_distance` del último punto del path parcial, porque `NavigationAgent3D` no frena el final de un path parcial por sí solo.

6. En `_tick_state`, cambiar `_chase()` por `_chase(delta)`.

7. Reemplazar `_steering_direction()` por la versión que usa `_separation_vector()`:

```gdscript
func _steering_direction() -> Vector3:
	var to_target := _target.global_position - global_position
	var direction := Vector3(to_target.x, 0.0, to_target.z).normalized()
	direction += _separation_vector() * separation_weight
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()


func _separation_vector() -> Vector3:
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
	return separation
```

8. En `_enter_windup()`, agregar `_stop_agent()` como primera línea.

9. En `_tick_recover()`, cambiar `state = State.CHASE` por `_enter_chase()`.

10. En `take_damage()`, en la rama no letal, agregar `_stop_agent()` antes de asignar `velocity`.

- [ ] **Paso 5 — ver los tests nuevos y los de combate pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_scene.gd
```

Esperado: 4 tests nuevos y los 3 de combate, 0 fallos. La escalera puede tardar ~335 frames; no bajar el timeout por debajo de 900.

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie.tscn game/zombies/zombie.gd tests/integration/test_zombie_navigation.gd
git add tests/integration/test_zombie_navigation.gd.uid 2>/dev/null || true
git commit -m "feat: chase the player through the navigation mesh"
```

---
## Task 5 — `FALL` y `TRAPPED` en el pozo

**Archivos:**

- Modificar: `game/zombies/zombie.gd`
- Modificar: `tests/integration/test_zombie_navigation.gd`

**Interfaces:**

- Consume: `WellVolume` (grupo `well_volume`, `collision_mask 4`) y su hijo `ExitPoint` (Task 2); `_enter_chase()`, `_stop_agent()`, `_agent` (Task 4).
- Produce: estados `State.FALL` y `State.TRAPPED`; export `fall_threshold` (0,8); `_inside_well`, `_exit_point`, `_airborne_peak_y`; handlers `_on_well_body_entered`/`_on_well_body_exited`; `_enter_trapped()` y `_trapped(delta)`. Al salir del área o quedar a menos de 0,5 m del `ExitPoint`, vuelve a `CHASE` con `target_desired_distance = 1.0`.

- [ ] **Paso 1 — añadir los tests que fallan**

Al final de `tests/integration/test_zombie_navigation.gd`:

```gdscript
func test_zombie_falls_into_the_well_and_climbs_out_by_the_ramp() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var zombie := _spawn_zombie(Vector3(7.0, 0.5, -2.5))
	var saw_fall := false
	var saw_trapped := false
	var exited := false
	var final_position := Vector3.ZERO
	for frame in 900:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.FALL:
			saw_fall = true
		if zombie.state == Zombie.State.TRAPPED:
			saw_trapped = true
		if saw_trapped and zombie.state == Zombie.State.CHASE:
			exited = true
			final_position = zombie.global_position
			break
	assert_true(saw_fall)
	assert_true(saw_trapped)
	assert_true(exited)
	var exit_offset := Vector2(final_position.x - 6.1, final_position.z + 5.0)
	assert_lt(exit_offset.length(), 2.0)


func test_fall_outside_the_well_returns_to_chase() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)
	var zombie := _spawn_zombie(Vector3(0.0, 2.5, 5.0))
	var saw_fall := false
	var trapped := false
	var landed := false
	for frame in 300:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.FALL:
			saw_fall = true
		if zombie.state == Zombie.State.TRAPPED:
			trapped = true
		if saw_fall and zombie.state == Zombie.State.CHASE:
			landed = true
			break
	assert_true(saw_fall)
	assert_false(trapped)
	assert_true(landed)
```

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

Esperado: falla porque `State.FALL`/`State.TRAPPED` no existen; el zombie queda en `CHASE` sin target.

- [ ] **Paso 3 — ampliar el enum y las variables**

1. Cambiar el enum a:

```gdscript
enum State { CHASE, WINDUP, RECOVER, STAGGER, FALL, TRAPPED, DEAD }
```

2. Agregar el export después de `vertical_tolerance`:

```gdscript
@export var fall_threshold: float = 0.8
```

3. Agregar las variables después de `_path_update_timer`:

```gdscript
var _inside_well := false
var _exit_point: Node3D
var _airborne_peak_y := 0.0
```

- [ ] **Paso 4 — conectar el volumen del pozo**

En `_ready()`, después de conectar `velocity_computed`:

```gdscript
	_airborne_peak_y = global_position.y
	for node in get_tree().get_nodes_in_group("well_volume"):
		var area := node as Area3D
		if area == null:
			continue
		area.body_entered.connect(_on_well_body_entered)
		area.body_exited.connect(_on_well_body_exited)
		if _exit_point == null:
			_exit_point = area.get_node_or_null("ExitPoint") as Node3D
```

Agregar los handlers al final del archivo:

```gdscript
func _on_well_body_entered(body: Node3D) -> void:
	if body == self:
		_inside_well = true


func _on_well_body_exited(body: Node3D) -> void:
	if body == self:
		_inside_well = false
		if state == State.TRAPPED:
			_enter_chase()
```

- [ ] **Paso 5 — implementar los estados**

1. En `_physics_process`, reemplazar el bloque final de `StepClimber` por:

```gdscript
	if state == State.TRAPPED and is_on_floor() and is_on_wall():
		var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
		StepClimber.try_step_up(self, motion, step_height + 0.05, step_forward)
	elif (
		state == State.CHASE
		and _use_agent_velocity
		and is_on_floor()
		and is_on_wall()
	):
		var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
		StepClimber.try_step_up(self, motion, step_height, step_forward)
	_update_fall()
```

2. En `_tick_state`, agregar los casos:

```gdscript
		State.FALL:
			_stop_agent()
		State.TRAPPED:
			_trapped(delta)
```

3. En `_enter_chase()`, agregar `_agent.target_desired_distance = 1.0` después de `state = State.CHASE`.

4. Agregar al final del archivo:

```gdscript
func _enter_trapped() -> void:
	state = State.TRAPPED
	_stop_agent()
	_agent.target_desired_distance = 0.4
	_path_update_timer = 0.0
	if _exit_point != null:
		_agent.target_position = _exit_point.global_position


func _trapped(delta: float) -> void:
	_use_agent_velocity = true
	if _exit_point == null:
		_enter_chase()
		return
	var exit_offset := Vector2(
		global_position.x - _exit_point.global_position.x,
		global_position.z - _exit_point.global_position.z
	)
	if exit_offset.length() < 0.5:
		_enter_chase()
		return
	_path_update_timer -= delta
	var path := _agent.get_current_navigation_path()
	var next := _agent.get_next_path_position()
	var desired := Vector3.ZERO
	if not path.is_empty() and not _agent.is_navigation_finished():
		var flat := Vector3(next.x - global_position.x, 0.0, next.z - global_position.z)
		if flat.length() > 0.05:
			desired = flat.normalized() * _move_speed
	_agent.velocity = desired
	if _path_update_timer <= 0.0:
		_agent.target_position = _exit_point.global_position
		_path_update_timer = 0.25 if path.is_empty() else 1.0


func _update_fall() -> void:
	if state in [State.TRAPPED, State.FALL]:
		if state == State.FALL and is_on_floor():
			if _inside_well:
				_enter_trapped()
			else:
				_enter_chase()
			_airborne_peak_y = global_position.y
		return
	if is_on_floor():
		_airborne_peak_y = global_position.y
		return
	_airborne_peak_y = maxf(_airborne_peak_y, global_position.y)
	if _airborne_peak_y - global_position.y > fall_threshold:
		state = State.FALL
		_use_agent_velocity = false
		_agent.velocity = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
```

- [ ] **Paso 6 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

Esperado: 6 tests, 0 fallos. La caída al pozo sale en ~97 frames; si no sale en 900, el path al `ExitPoint` no está llegando al agente. La caída exterior debe registrar `FALL` y volver a `CHASE` sin pasar por `TRAPPED`.

- [ ] **Paso 7 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie.gd tests/integration/test_zombie_navigation.gd
git commit -m "feat: trap zombies in the well and route them out"
```

---
## Task 6 — `TRAVERSE` por la ventana

**Archivos:**

- Modificar: `game/zombies/zombie.gd`
- Modificar: `tests/integration/test_zombie_navigation.gd`

**Interfaces:**

- Consume: `WindowPatioLink` (Task 2), señal `NavigationAgent3D.link_reached(details)`, claves `link_entry_position`/`link_exit_position`; `_enter_chase()`, `_stop_agent()`, `_shape`, `_agent` (Tasks 4–5).
- Produce: estado `State.TRAVERSE`, export `traverse_duration` (0,4 s), `_traverse_tween`, `_traverse_exit`, `_on_link_reached(details)`, `_finish_traverse()`, `_cancel_traverse()`. `take_damage` cancela el cruce; daño o muerte a mitad nunca deja el zombie sin colisión ni fuera del destino.

- [ ] **Paso 1 — añadir los tests que fallan**

Al final de `tests/integration/test_zombie_navigation.gd`:

```gdscript
func _spawn_house_world() -> void:
	var house: House = HouseScene.instantiate()
	_root.add_child(house)
	_service = ServiceScript.new()
	_root.add_child(_service)
	await wait_for_signal(_service.navigation_ready, 25.0)


func test_zombie_crosses_the_window_link_into_the_house() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw_traverse := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw_traverse = true
		if (
			saw_traverse
			and zombie.state == Zombie.State.CHASE
			and zombie.global_position.x < -0.5
		):
			break
	assert_true(saw_traverse)
	assert_lt(zombie.global_position.x, -0.5)
	await wait_physics_frames(5)
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	assert_false(shape.disabled)
	assert_true(zombie.is_on_floor())


func test_damage_mid_traverse_restores_collision_at_the_exit() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw = true
			break
	assert_true(saw)
	zombie.take_damage(10.0, Vector3.ZERO, 0.5)
	assert_eq(zombie.state, Zombie.State.STAGGER)
	assert_null(zombie._traverse_tween)
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	await wait_physics_frames(2)
	assert_false(shape.disabled)
	var offset := Vector2(zombie.global_position.x + 1.0, zombie.global_position.z + 1.4)
	assert_lt(offset.length(), 0.6)


func test_death_mid_traverse_does_not_leave_a_ghost() -> void:
	await _spawn_house_world()
	var target := _spawn_target(Vector3(-2.0, 0.1, -1.4))
	var zombie := _spawn_zombie(Vector3(3.0, 0.05, -1.4))
	var saw := false
	for frame in 600:
		await wait_physics_frames(1)
		if zombie.state == Zombie.State.TRAVERSE:
			saw = true
			break
	assert_true(saw)
	zombie.take_damage(100.0, Vector3.ZERO, 0.0)
	assert_eq(zombie.state, Zombie.State.DEAD)
	assert_false(zombie.is_in_group("zombies"))
	var shape := zombie.get_node("CollisionShape3D") as CollisionShape3D
	await wait_physics_frames(2)
	assert_true(shape.disabled)
	var offset := Vector2(zombie.global_position.x + 1.0, zombie.global_position.z + 1.4)
	assert_lt(offset.length(), 0.6)
```

- [ ] **Paso 2 — ver los tests fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

Esperado: falla porque `State.TRAVERSE` no existe y el agente cruza el link sin animación ni desactivar colisión.

- [ ] **Paso 3 — implementar el traversal**

1. Cambiar el enum a:

```gdscript
enum State { CHASE, WINDUP, RECOVER, STAGGER, FALL, TRAPPED, TRAVERSE, DEAD }
```

2. Agregar el export después de `fall_threshold`:

```gdscript
@export var traverse_duration: float = 0.4
```

3. Agregar las variables después de `_airborne_peak_y`:

```gdscript
var _shape: CollisionShape3D
var _traverse_tween: Tween
var _traverse_exit := Vector3.ZERO
```

4. En `_ready()`, después de `_agent.velocity_computed.connect(...)`:

```gdscript
	_shape = get_node("CollisionShape3D") as CollisionShape3D
	_agent.link_reached.connect(_on_link_reached)
```

5. En `_physics_process`, después del `if state == State.DEAD: return`:

```gdscript
	if state == State.TRAVERSE:
		return
```

6. En `_update_fall()`, cambiar la lista por:

```gdscript
	if state in [State.TRAVERSE, State.TRAPPED, State.FALL]:
```

7. En `take_damage()`, después del guard `if state == State.DEAD or amount <= 0.0: return`:

```gdscript
	_cancel_traverse()
```

8. Agregar al final del archivo:

```gdscript
func _on_link_reached(details: Dictionary) -> void:
	if state != State.CHASE:
		return
	var entry: Vector3 = details.get("link_entry_position", global_position)
	var exit: Vector3 = details.get("link_exit_position", global_position)
	state = State.TRAVERSE
	_use_agent_velocity = false
	_agent.velocity = Vector3.ZERO
	_safe_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	_traverse_exit = exit
	_shape.set_deferred("disabled", true)
	global_position = entry
	if _traverse_tween != null and _traverse_tween.is_valid():
		_traverse_tween.kill()
	_traverse_tween = create_tween()
	_traverse_tween.tween_property(self, "global_position", exit, traverse_duration)
	_traverse_tween.tween_callback(_finish_traverse)


func _finish_traverse() -> void:
	_traverse_tween = null
	global_position = _traverse_exit
	_shape.set_deferred("disabled", false)
	_enter_chase()


func _cancel_traverse() -> void:
	if _traverse_tween != null and _traverse_tween.is_valid():
		_traverse_tween.kill()
	_traverse_tween = null
	if state == State.TRAVERSE:
		global_position = _traverse_exit
		_shape.set_deferred("disabled", false)
		_enter_chase()
```

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_navigation.gd
```

Esperado: 9 tests, 0 fallos. El cruce dura ~23 frames (0,4 s); si el zombie no entra en `TRAVERSE`, revisar que el link siga habilitado y que el path lo use (test de Task 2).

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie.gd tests/integration/test_zombie_navigation.gd
git commit -m "feat: traverse the test window with a collision-safe tween"
```

---
## Task 7 — Horda, `Main` y arranque asíncrono

**Archivos:**

- Modificar: `game/main.gd`
- Modificar: `game/main.tscn`
- Modificar: `tests/integration/test_main_scene.gd`

**Interfaces:**

- Consume: `House` (Task 2), `NavigationService.wait_until_ready()` (Task 1), `HordeDirector` (sin cambios: ya recolecta sus hijos `Marker3D`).
- Produce: `main.tscn` con `House` + `NavigationService` (después de `House`) y seis markers; `main.gd` espera la navegación antes de `horde.setup(clock)`. Los seis spawns quedan en `(10,0,-11)`, `(-9,0,-11)`, `(14.5,0,-5)`, `(-11,0,11)`, `(14.5,0,9)` y `(9,0,11)`; las rutas de los seis al jugador miden 22.7, 27.6, 19.5, 11.4, 14.5 y 9.5 m.

- [ ] **Paso 1 — reescribir el test de arranque**

Reemplazar `tests/integration/test_main_scene.gd` por:

```gdscript
extends GutTest

const MainScene := preload("res://game/main.tscn")


func _spawn_main() -> Node3D:
	var main: Node3D = MainScene.instantiate()
	add_child_autofree(main)
	return main


func test_no_zombies_spawn_before_navigation_is_ready() -> void:
	var main := _spawn_main()
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 0)
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	await wait_physics_frames(5)
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)


func test_main_boots_with_house_hud_and_first_wave() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	await wait_physics_frames(5)
	assert_not_null(main.get_node_or_null("House"))
	assert_null(main.get_node_or_null("GrayboxRoom"))
	assert_not_null(main.get_node_or_null("HUD"))
	assert_not_null(main.get_node_or_null("Player/SurvivalStats"))
	assert_not_null(main.get_node_or_null("Player/PlayerCombat"))
	assert_eq(get_tree().get_nodes_in_group("zombies").size(), 3)
	Engine.time_scale = 1.0


func test_every_spawn_marker_has_a_path_to_the_player() -> void:
	var main := _spawn_main()
	var navigation := main.get_node("NavigationService") as NavigationService
	await wait_for_signal(navigation.navigation_ready, 30.0)
	var horde := main.get_node("HordeDirector") as HordeDirector
	var player := main.get_node("Player") as PlayerController
	var markers: Array[Marker3D] = []
	for child in horde.get_children():
		if child is Marker3D:
			markers.append(child as Marker3D)
	assert_eq(markers.size(), 6)
	for marker in markers:
		var path := navigation.find_path(marker.global_position, player.global_position)
		assert_gt(path.size(), 0)
		assert_true(navigation.is_reachable(marker.global_position, player.global_position))
```

- [ ] **Paso 2 — ver el test fallar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_main_scene.gd
```

Esperado: falla porque `Main` sigue instanciando `GrayboxRoom` y no tiene `NavigationService`.

- [ ] **Paso 3 — esperar la navegación en `main.gd`**

Reemplazar `game/main.gd` por:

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
@onready var navigation: NavigationService = $NavigationService


func _ready() -> void:
	var stats: SurvivalStats = player.get_node("SurvivalStats")
	var combat: PlayerCombat = player.get_node("PlayerCombat")
	session.setup(clock, stats)
	session.ended.connect(_on_session_ended)
	lighting.setup(clock, sun, world_environment.environment)
	hud.bind(clock, stats, combat)
	await navigation.wait_until_ready()
	horde.setup(clock)


func _on_session_ended(result: GameSession.Result) -> void:
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	hud.show_end(result)
```

- [ ] **Paso 4 — reemplazar la escena principal**

Reemplazar `game/main.tscn` por:

```ini
[gd_scene load_steps=13 format=3]

[ext_resource type="PackedScene" path="res://game/levels/house.tscn" id="1"]
[ext_resource type="PackedScene" path="res://game/player/player.tscn" id="2"]
[ext_resource type="Script" uid="uid://c32oydde50p55" path="res://game/core/game_clock.gd" id="3"]
[ext_resource type="Script" path="res://game/main.gd" id="4"]
[ext_resource type="PackedScene" path="res://game/ui/hud.tscn" id="5"]
[ext_resource type="Script" path="res://game/core/game_session.gd" id="6"]
[ext_resource type="Script" path="res://game/core/day_night_lighting.gd" id="7"]
[ext_resource type="Script" path="res://game/zombies/horde_director.gd" id="8"]
[ext_resource type="Script" path="res://game/navigation/navigation_service.gd" id="9"]

[sub_resource type="ProceduralSkyMaterial" id="ProceduralSkyMaterial_1"]

[sub_resource type="Sky" id="Sky_1"]
sky_material = SubResource("ProceduralSkyMaterial_1")

[sub_resource type="Environment" id="Environment_1"]
background_mode = 2
sky = SubResource("Sky_1")
ambient_light_source = 3
ambient_light_energy = 0.6

[node name="Main" type="Node3D"]
script = ExtResource("4")

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("Environment_1")

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.785398, -0.523599, 0)
shadow_enabled = true

[node name="House" parent="." instance=ExtResource("1")]

[node name="NavigationService" type="Node" parent="."]
script = ExtResource("9")

[node name="Player" parent="." instance=ExtResource("2")]
position = Vector3(0, 0.1, 8)

[node name="Clock" type="Node" parent="."]
script = ExtResource("3")

[node name="HordeDirector" type="Node3D" parent="."]
script = ExtResource("8")

[node name="Spawn1" type="Marker3D" parent="HordeDirector"]
position = Vector3(10, 0, -11)

[node name="Spawn2" type="Marker3D" parent="HordeDirector"]
position = Vector3(-9, 0, -11)

[node name="Spawn3" type="Marker3D" parent="HordeDirector"]
position = Vector3(14.5, 0, -5)

[node name="Spawn4" type="Marker3D" parent="HordeDirector"]
position = Vector3(-11, 0, 11)

[node name="Spawn5" type="Marker3D" parent="HordeDirector"]
position = Vector3(14.5, 0, 9)

[node name="Spawn6" type="Marker3D" parent="HordeDirector"]
position = Vector3(9, 0, 11)

[node name="GameSession" type="Node" parent="."]
script = ExtResource("6")

[node name="DayNightLighting" type="Node" parent="."]
script = ExtResource("7")

[node name="HUD" parent="." instance=ExtResource("5")]
```

- [ ] **Paso 5 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_main_scene.gd
./tools/test.sh -gtest=res://tests/integration/test_zombie_scene.gd
```

Esperado: 3 tests de Main y los 3 de combate, 0 fallos. Si aparece un zombie antes de `navigation_ready`, `main.gd` está llamando a `horde.setup` antes del `await`.

- [ ] **Paso 6 — gate y commit**

```bash
./tools/check.sh
git add game/main.gd game/main.tscn tests/integration/test_main_scene.gd
git commit -m "feat: boot the house after the navigation mesh is ready"
```

---

## Task 8 — Gate del corte A y playtest

**Archivos:**

- Crear: `docs/playtests/2026-12-15-mvp1-la-casa-navegable.md`

**Interfaces:**

- Consume: todo el corte A. No produce código nuevo.

- [ ] **Paso 1 — crear la plantilla del playtest**

Crear `docs/playtests/2026-12-15-mvp1-la-casa-navegable.md` (se llena después de jugar):

```markdown
# Playtest — MVP-1 corte A "La casa navegable" (2026-12-15)

- **Build:** <commit>
- **Tester:** <name>
- **Godot:** 4.8 stable, Forward+
- **Duración:** <minutos>
- **Resultado:** <muerte / amanecer>

## Qué se probó

- Casa de dos plantas, patio, pozo y ventana de prueba.
- Navegación de la horda por las tres regiones y el link de ventana.
- Caída al pozo, salida por la rampa y caída fuera del pozo.
- Toggle F3 del bloque de patio.
- Combate de MVP-0 en planta baja, escalera y planta alta.

## Checklist

- [ ] La horda rodea la casa y las paredes interiores sin trabarse.
- [ ] Sube la escalera y baja; no se cae por la barandilla.
- [ ] Entra por la ventana de prueba de forma legible (~0,4 s).
- [ ] Cae al pozo, se agrupa y sale por la rampa sin softlock.
- [ ] Una caída fuera del pozo no lo deja atrapado.
- [ ] F3 cambia la ruta del patio una sola vez por pulsación.
- [ ] Los zombies no atraviesan paredes ni la ventana sin link.
- [ ] El combate de MVP-0 funciona en planta baja y en la escalera.
- [ ] 10 zombies a 60 FPS (o al menos 30).
- [ ] Sin audio: se anota si el feedback visual alcanza.

## Resultado

- **Funcionó:**
- **Confundió:**
- **Rompió:**
- **Se corta / se cambia:**
- **Nota de feel (1–5):**
- **Decisión:** <iterar navegación / pasar al corte B>
```

- [ ] **Paso 2 — jugar el corte A**

```bash
./.tools/godot/godot --path .
```

Jugar al menos una partida completa con la casa, forzar una caída al pozo y probar F3. Anotar solo lo observado; no rebalancear números durante la primera partida.

- [ ] **Paso 3 — verificación final**

```bash
./tools/check.sh
git status --short
```

Criterio de salida del corte A:

- `./tools/check.sh` verde: 89 tests en total (68 de línea base, 5 de servicio, 5 de casa, 9 de navegación de zombie y 2 netos de Main).
- Los seis markers tienen path al jugador y la primera oleada aparece solo tras `navigation_ready`.
- El pozo no hace softlock y la ventana devuelve la colisión.
- El playtest está lleno y commiteado.

```bash
git add docs/playtests/2026-12-15-mvp1-la-casa-navegable.md
git commit -m "docs: record the slice A house playtest"
```

Si el playtest pide cambios de feel o de navegación, se abren tasks nuevos en este plan y no se toca el corte B hasta cerrarlos.

---
