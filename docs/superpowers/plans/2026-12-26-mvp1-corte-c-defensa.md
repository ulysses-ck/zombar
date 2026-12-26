# Plan de implementación — MVP-1 corte C "Defensa"

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Añadir defensa activa al refugio: barricadas construibles con `E` en puerta sur, puerta interior y ventana inferior que cierran la abertura y bloquean su link hasta romperse, zombies que atacan barricadas bloqueantes solo cuando persiguen o buscan al jugador, y una caja pre-fracturada en el patio que el bate/empuje rompe en 8 fragmentos físicos con rebake del navmesh.

**Architecture:** `Barricade` es un `Interactable` hijo de `Door` y `HouseWindow` con tablones visuales, vida y señales `built/removed/broken/damaged`; la puerta/ventana reacciona cerrando la hoja, deshabilitando el link, bloqueando el asa mientras está barricada y forzando la apertura al romperse. `Zombie` gana el estado `BARRICADE` al final de su enum: entra desde `CHASE`/`SEARCH` cuando `_has_path` es verdadero y `not _agent.is_target_reachable()` con una barricada construida en rango horizontal, y golpea con windup/cooldown existentes. `DestructibleProp` (`StaticBody3D` en grupo `destructibles`) oculta su malla intacta y libera 8 `RigidBody3D` precolocados en capa 7 `debris`; `PlayerCombat` selecciona props con el mismo `MeleeArc` que los zombies; `House` coloca la caja en `nav_patio` y su rotura llama al rebake existente de `patio`.

**Tech Stack:** Godot 4.8 stable, Forward+, GDScript tipado con tabs, GUT 9.7.1, gdformat/gdlint, `Area3D` + raycast, `NavigationAgent3D`/`NavigationServer3D`, `RigidBody3D` congelados precolocados, sin addons ni dependencias nuevas.

**Spec:** [`../specs/2026-12-26-mvp1-corte-c-defensa-design.md`](../specs/2026-12-26-mvp1-corte-c-defensa-design.md) · Diseño MVP-1: [`../specs/2026-12-15-mvp1-la-casa-design.md`](../specs/2026-12-15-mvp1-la-casa-design.md) · Corte B: [`../specs/2026-12-18-mvp1-corte-b-interaccion-design.md`](../specs/2026-12-18-mvp1-corte-b-interaccion-design.md) · ADR-001: [`../../decisions/0001-terrain-and-destruction.md`](../../decisions/0001-terrain-and-destruction.md) · ADR-002: [`../../decisions/0002-navigation-and-traversal.md`](../../decisions/0002-navigation-and-traversal.md)

## Global Constraints

- Godot 4.8 stable, Forward+, sin addons ni dependencias nuevas; no tocar `addons/`.
- GDScript tipado, tabs, `snake_case`, `PascalCase` para clases; texto visible con `tr()` y claves en inglés; docs y plan en español.
- Capas: 1 jugador (bit 1), 2 mundo (bit 2), 3 zombies (bit 4), 4 `nav_blocker` (bit 8, solo bake), 5 `interactable` (bit 16), 6 `vision_blocker` (bit 32), 7 `debris` (bit 64). `project.godot` agrega `layer_names/3d_physics/layer_7 = "debris"`. No cambian colisiones, links ni navmesh existentes salvo la caja del patio.
- Barricada: `Area3D` capa 16, mask 0, `monitoring = false`, `monitorable = true`, grupo `barricades`; vida 100; daño de zombie 20 por golpe; windup 0,5 s / cooldown 1,2 s; alcance horizontal 1,8 m; 3 tablones visuales sin colisión. `SIEGE` nunca ataca barricadas.
- Aberturas con barricada: `DoorSouth`, `DoorInner`, `WindowLower` (`allows_barricade = true` por defecto). `WindowUpper`: `allows_barricade = false`, barricada sin capa ni prompt. Las asas siguen usando `Open/Close door/window`; prompts nuevos: `"Barricade door"`, `"Barricade window"`, `"Remove barricade"`, todos con `tr()`.
- Caja: `DestructibleProp` capa 2, mask 0, grupo `destructibles` y `nav_patio` (en la escena de la casa); vida 100; bate 40 / empuje 5; 3 golpes de bate la rompen; 8 fragmentos `RigidBody3D` de ~0,42 m en grilla 2×2×2, capa 64, mask 2 (solo colisionan con mundo); no dañan ni chocan con jugador/zombies/interactuables; no entran a grupos de navegación.
- Rebake de la caja: al romperse sale de `destructibles` y `nav_patio`, su `collision_layer` pasa a 0, desactiva `IntactShape` y `House` llama a `_request_rebake(&"patio")`; sin `NavigationService` en el árbol es no-op como hoy.
- No se borra, silencia ni relaja ningún test existente; se adaptan aserciones solo cuando el conteo/contrato cambia. GUT 9.7.1 cuenta `push_error` como fallo salvo `assert_push_error`.
- Gate por task: `./tools/check.sh` verde y un commit convencional. Si `gdformat --check` falla: `.venv/bin/gdformat game tests`. Commitear los `.uid` que genere Godot. No implementar sin aprobación del desarrollador.

## Review Focus

- **Punto de barricada tapado, solapado con el asa o inaccesible desde una cara:** el rayo del `InteractionSensor` debe golpear el área de barricada antes que la hoja/pared desde ambas caras, distinguirla del asa y dejar el asa inoperante mientras dura (el asa existe pero `can_interact` es `false`; el sensor devuelve `null` al apuntarle). Tests en Tasks 1, 2 y 5.
- **Falsos positivos/negativos de `BARRICADE`:** no debe atacar si el objetivo es alcanzable por otra ruta, si está en `SIEGE`, si la abertura solo está cerrada sin barricada, ni si la barricada está fuera de 1,8 m; sí debe atacar desde `CHASE`/`SEARCH` con path parcial y desde `SEARCH` girando cerca del último punto visto al otro lado de una barricada. Tests en Task 3.
- **Rotura/quitado y daño repetido:** `broken` abre la hoja y habilita el link en el mismo frame del golpe; el zombie sale de `BARRICADE` en el siguiente tick y cruza con `TRAVERSE`; quitar la barricada deja la abertura cerrada sin emitir `broken`; daño posterior a romper/quitar es no-op y las señales se emiten una vez; `STAGGER` y una percepción que vuelve a ver al jugador interrumpen el ataque. Tests en Tasks 1, 2 y 3.
- **Prop pre-fracturado y combate:** la caja intacta recibe daño/solo se rompe al llegar a 0; al romperse oculta `Intact`, desactiva colisión y grupos, muestra/descongela los 8 fragmentos con velocidad radial+arriba incluso con impulso cero; un mismo swing daña zombie y caja; hitstop se dispara solo si algo recibió daño. Tests en Task 4.
- **Caja en el navmesh y rebake:** la caja bloquea el path del patio antes de romperse; al romperse dispara `mark_region_dirty(&"patio")`, espera `region_rebaked` y el hueco queda libre; sin servicio no falla; los fragmentos no contaminan navmesh; los conteos de `Geometry` (39/10) y las rutas existentes no cambian; `WindowUpper` no ofrece barricada. Tests en Task 5.

## Cómo ejecutar este plan

- Rama `feat/mvp1-corte-c-defensa` desde `main`. Cada task termina con tests nuevos/adaptados pasando, `./tools/check.sh` verde y un commit.
- TDD estricto: escribir el test, verlo fallar por API/comportamiento faltante, implementar lo mínimo, verlo pasar. Test enfocado: `./tools/test.sh -gtest=res://tests/...` (hace `--import` antes).
- La suite completa puede tardar más de 180 s; usar timeout amplio. Antes de tests de física: `await wait_physics_frames(2)`; tras cambiar links de navegación: 3 frames de física; para rebake: `await wait_for_signal(_service.region_rebaked, 10.0)` y 4 frames de física (patrón de `test_toggle_rebake_piece`).
- Zombies con percepción activa necesitan un cuerpo real en capa 1 dentro del grupo `player` y visible por raycast; con percepción desactivada se configura `enabled = false` antes de `add_child`. En tests de integración usar un `StaticBody3D` en grupo `player`, capa 1, con caja `(0.6, 1.8, 0.6)` centrada en `y = 0.9`, o `PlayerScene`.
- No usar `TODO`, `TBD` ni dejar pasos sin archivo/interfaz concreto. Si un test revela que una coordenada de prueba necesita ajuste por granularidad del navmesh, ajustar solo la coordenada dentro del mismo caso y registrar la decisión en el commit; nunca eliminar la aserción de comportamiento.

## Orden y dependencias

```text
rama (Task 0)
├─ Task 1: Barricade + capa 7 debris + test_unit
│   └─ Task 2: Door/HouseWindow + Barricade, WindowUpper=false, soga
│       └─ Task 3: Zombie BARRICADE + integración con casa/links
└─ Task 4: DestructibleProp + crate.tscn + PlayerCombat (independiente de 1–3)
    └─ Task 5: House Props/Crate + rebake + aiming real (depende de 2 y 4)
        └─ Task 6: Gate final + plantilla de playtest
```

---

## Estructura de archivos

**Crear:**

- `game/interaction/barricade.gd`, `game/interaction/barricade.tscn` — componente `Barricade` y tablones.
- `game/destruction/destructible_prop.gd`, `game/destruction/crate.tscn` — prop genérico y caja.
- `tests/unit/test_barricade.gd`, `tests/unit/test_destructible_prop.gd`.
- `tests/integration/test_zombie_barricade.gd`.
- `docs/playtests/2026-12-26-mvp1-corte-c-defensa.md` — plantilla de playtest.

**Modificar:**

- `project.godot` — capa 7 `debris`.
- `game/interaction/door.gd`, `game/interaction/door.tscn`, `game/interaction/house_window.gd`, `game/interaction/window.tscn`.
- `game/zombies/zombie.gd`.
- `game/combat/player_combat.gd`.
- `game/levels/house.gd`, `game/levels/house.tscn`.
- `tests/unit/test_project_setup.gd`, `tests/unit/test_door.gd`, `tests/unit/test_house_window.gd`, `tests/unit/test_rope.gd`.
- `tests/integration/test_combat_scene.gd`, `tests/integration/test_house_interactions.gd`, `tests/integration/test_house_scene.gd`.

---

## Geometría y valores verificados

### Capas (`project.godot`)

| Capa | Bit | Uso |
|---|---|---|
| 1 | 1 | Jugador |
| 2 | 2 | Mundo (casa, hojas, props, caja intacta) |
| 3 | 4 | Zombies |
| 4 | 8 | Bloqueador de navmesh (solo bake) |
| 5 | 16 | Interactuables (asas, cortina, soga, barricada) |
| 6 | 32 | Bloqueador de visión (cortinas) |
| 7 | 64 | `debris`: fragmentos del prop |

### `Barricade` (nodos y constantes)

- `barricade.tscn`: raíz `Barricade` (`Area3D`, `groups=["barricades"]`, capa 16, mask 0, `monitoring = false`, `monitorable = true`, script `barricade.gd`).
  - `Planks` (`Node3D`, `visible = false`): `PlankTop`, `PlankMiddle`, `PlankBottom` (`MeshInstance3D`, `BoxMesh` `(1.32, 0.18, 0.18)`, posiciones locales `(0, 0.42, 0)`, `(0, 0, 0)`, `(0, -0.42, 0)`, material madera `Color(0.52, 0.35, 0.2)`, `roughness = 0.9`). Sin colisión.
  - `InteractionFront` y `InteractionBack` (`CollisionShape3D`, hijas directas de la raíz): `BoxShape3D` `(0.32, 0.32, 0.24)`, centros locales `(-0.2, 0, 0.22)` y `(-0.2, 0, -0.22)` (sobresalen más allá de la hoja de 0,1 m y del sash de 0,06 m; no se solapan con el asa en x local `0.45`, cuyas formas ocupan x `0.29..0.61` y la barricada `-0.36..-0.04`).
- En `door.tscn`: `Barricade` instanciado bajo la raíz en `position = Vector3(0, 1.1, 0)`, `build_prompt_key = "Barricade door"`.
- En `window.tscn`: `Barricade` bajo la raíz en `position = Vector3(0, 1.5, 0)`, `build_prompt_key = "Barricade window"`.
- Feedback de daño en `Barricade`: constantes `FLASH_DURATION = 0.08`, `FLASH_COLOR = Color.WHITE`, `SHAKE_DURATION = 0.12`, `SHAKE_OFFSET = 0.04`; `_ready()` duplica una vez el material de los tablones y lo comparte entre los 3; al dañar pone temporalmente color blanco y `Planks.position = Vector3(SHAKE_OFFSET, 0, 0)` y ambos vuelven a su valor base con tweens; al construir/romper/quitar se mata el tween y se resetean color/posición.
- `get_attack_position() -> Vector3` devuelve `global_position` (centro del hueco).

### Puertas/ventanas y aberturas

- `Door` y `HouseWindow`: export `allows_barricade: bool = true`; hija `$Barricade`; `_ready()` conecta `built/removed/broken` y llama `barricade.set_enabled(allows_barricade)`.
- En `house.tscn`: `WindowUpper` con `allows_barricade = false`; `DoorSouth`, `DoorInner`, `WindowLower` usan `true`.
- Geometría existente intacta: `DoorSouth` `(-7, 0, 1.85)`, `DoorInner` `(-5, 0, -1.4)`, `WindowLower` `(-0.15, 0, -1.4)`, `WindowUpper` `(-0.15, 3, -1.4)`; `Geometry` sigue con 39 `StaticBody3D` y 10 `MeshInstance3D`.

### Zombie

- `enum State`: agregar `BARRICADE` al final.
- Exports nuevos: `barricade_damage: float = 20.0`, `barricade_attack_range: float = 1.8`. Reusa `windup_duration = 0.5`, `attack_cooldown = 1.2`.
- Distancia horizontal entre `global_position` del zombie y `barricade.get_attack_position()`; la comparación de path usa `_has_path` y `not _agent.is_target_reachable()` después de `_navigate_toward`.
- Para el giro en `SEARCH` cerca del último punto visto (`flat.length() <= 0.6`), comprobar que ese punto no es alcanzable con `NavigationServer3D.map_get_path(map, global_position, last_seen, true, _agent.navigation_layers)` (path vacío, o último punto a >0.5 m horizontal o >1.0 m vertical del destino).

### Caja y fragmentos

- `crate.tscn`: raíz `Crate` (`StaticBody3D`, `groups=["destructibles"]`, capa 2, mask 0, script `destructible_prop.gd`).
  - `IntactShape` (`CollisionShape3D`, `BoxShape3D` `(0.9, 0.9, 0.9)`, posición `(0, 0.45, 0)`).
  - `Intact` (`Node3D`): `Mesh` (`MeshInstance3D`, `BoxMesh` `(0.9, 0.9, 0.9)`, posición `(0, 0.45, 0)`, material madera `Color(0.52, 0.36, 0.2)`, `roughness = 0.9`).
  - `Fragments` (`Node3D`, `visible = false`): `Fragment1..Fragment8` (`RigidBody3D`, `visible = false`, `freeze = true`, `collision_layer = 64`, `collision_mask = 2`, `gravity_scale = 1.0`), cada uno con `CollisionShape3D` (`BoxShape3D` `(0.42, 0.42, 0.42)`) y `MeshInstance3D` (`BoxMesh` `(0.42, 0.42, 0.42)`, mismo material madera).
  - Posiciones de fragmentos: 8 combinaciones de `(±0.225, 0.45 ± 0.225, ±0.225)` (reconstruyen la caja de 0,9 m).
- Constantes de `DestructibleProp`: `FRAGMENT_HIT_SCALE = 0.5`, `FRAGMENT_RADIAL_SPEED = 1.8`, `FRAGMENT_UP_SPEED = 2.2`, `FRAGMENT_JITTER = 0.25`. Al romper: `linear_velocity = impulse * FRAGMENT_HIT_SCALE + radial * FRAGMENT_RADIAL_SPEED + Vector3.UP * FRAGMENT_UP_SPEED + jitter(i)`, con `radial` horizontal normalizado desde `_intact_mesh.global_position` al fragmento (si es cero, `(cos(i), 0, sin(i))`) y `jitter(i) = Vector3(sin(i * 2.3), 0, cos(i * 1.7)) * FRAGMENT_JITTER`.
- `house.tscn`: `Props` (`Node3D`) con `Crate` instanciado en `position = Vector3(-2.0, 0, 4.8)` y `groups = ["destructibles", "nav_patio"]`.
- Path de prueba del rebake: de `(-4.5, 0.1, 4.8)` a `(0.5, 0.1, 4.8)`; antes de romper la caja debe rodearla y ser al menos 1,0 m más largo que la distancia plana (5,0 m); tras `region_rebaked` debe medir 5,0 ± 0,8 m.

---

## Task 0 — Rama y línea base

**Archivos:** ninguno.

**Interfaces:**

- Consume: `main` en `8f6ceb9`.
- Produce: rama `feat/mvp1-corte-c-defensa`.

- [ ] **Paso 1 — crear la rama desde `main`**

```bash
git switch main
git switch -c feat/mvp1-corte-c-defensa
```

- [ ] **Paso 2 — correr la línea base**

```bash
./tools/check.sh
```

Esperado: 31 scripts de test, 166 tests, 935 aserciones, 1 warning conocido de GUT (clase interna); suite verde. Si algo falla, detenerse antes de tocar código. La suite puede tardar más de 180 s; usar timeout amplio.

- [ ] **Paso 3 — confirmar el punto de partida**

```bash
git log --oneline -1
```

Esperado: `8f6ceb9 docs: approve MVP-1 slice C design`. Sin commit en este task.

---

## Task 1 — Capa `debris` y componente `Barricade`

**Archivos:**

- Modificar: `project.godot` (`[layer_names]`).
- Crear: `game/interaction/barricade.gd`, `game/interaction/barricade.tscn`.
- Crear: `tests/unit/test_barricade.gd`.
- Modificar: `tests/unit/test_project_setup.gd`.

**Interfaces:**

- Consume: `Interactable` (`Area3D` base, capa 16, `signal state_changed`, `get_prompt()`, `can_interact(player)`, `interact(player)`).
- Produce:

```gdscript
class_name Barricade
extends Interactable

signal built
signal removed
signal broken
signal damaged(health_left: float)

@export var build_prompt_key: String = "Barricade"
@export var max_health: float = 100.0

var is_built: bool = false
var health: float = 0.0

func build() -> void
func remove_barricade() -> void
func apply_damage(amount: float) -> bool
func get_attack_position() -> Vector3
func set_enabled(value: bool) -> void
func interact(_player: Node3D) -> void
```

- `get_prompt()`: `""` si está deshabilitada; `tr("Remove barricade")` si `is_built`; si no `tr(build_prompt_key)`.
- `can_interact(player)` devuelve `true` solo si está habilitada. `set_enabled(false)` pone `collision_layer = 0` y deshabilita prompt/interacción/build sin tocar `is_built` ni `health`; `set_enabled(true)` restaura `collision_layer = 16`. `interact(player)` llama a `remove_barricade()` si está construida o a `build()` si no (ambos ya son no-op si están deshabilitados o en el estado contrario).
- `build()` solo si está habilitada y no construida: `is_built = true`, `health = max_health`, `Planks.visible = true`, resetea feedback, emite `built` y `state_changed`. `remove_barricade()` solo si construida: `is_built = false`, `health = 0`, oculta `Planks`, resetea feedback, emite `removed` y `state_changed` (no `broken`).
- `apply_damage(amount)`: no-op y devuelve `false` si no construida o `amount <= 0`; resta vida con mínimo 0, ejecuta flash/sacudida de tablones, emite `damaged(health)`; si la vida llega a 0: `is_built = false`, oculta `Planks`, resetea feedback, emite `broken` y `state_changed`, devuelve `true`. Llamadas posteriores no hacen nada.
- `barricade.tscn` y posiciones/valores exactos: ver sección "Geometría y valores verificados".

- [ ] **Paso 1 — escribir tests rojos**

En `tests/unit/test_project_setup.gd`: actualizar `test_layer_names_describe_gameplay_layers` para esperar 7 capas con `"debris"` al final; agregar aserción explícita de `layer_names/3d_physics/layer_7 == "debris"`.

Crear `tests/unit/test_barricade.gd` con `const BarricadeScene := preload("res://game/interaction/barricade.tscn")` y helper `_spawn_barricade() -> Barricade` (instancia en `_root` en `(0, 1.1, 0)`):

- `test_initial_state_not_built_and_prompt`: `is_built false`, `health 0`, capa 16, mask 0, `monitoring false`, `monitorable true`, `is_in_group("barricades")`, `get_prompt() == "Barricade"`, `Planks.visible == false`, 3 hijos `MeshInstance3D` bajo `Planks`, `can_interact(null) true`, `get_attack_position()` ≈ `global_position`, formas hijas directas de la raíz con cajas `(0.32, 0.32, 0.24)` en `(-0.2, 0, ±0.22)`.
- `test_build_sets_health_shows_planks_and_emits_once`: `build_prompt_key = "Barricade door"` antes de `build`; prompt `"Barricade door"`; `watch_signals`; `interact(null)`; `is_built true`, `health 100`, `Planks.visible true`, prompt `"Remove barricade"`, `built` 1, `state_changed` 1, `broken`/`removed` 0; segundo `build()` no cambia señales.
- `test_damage_reduces_health_signals_and_flashes_planks`: construir; capturar color base del material duplicado; `watch_signals`; `apply_damage(20)` devuelve `false`, `health 80`, `damaged` emitida 1 con `[80.0]`, sigue construida, `Planks.visible true`; inmediato: color de tablones ≈ `Color.WHITE` y `Planks.position.x ≈ 0.04`; tras `await wait_seconds(0.2)` y un frame de física: color ≈ base y `Planks.position ≈ Vector3.ZERO`; `apply_damage(0)` y `apply_damage(-5)` no cambian vida ni señales.
- `test_five_hits_of_twenty_break_once_and_later_calls_are_noop`: construir; `watch_signals`; 4 llamadas `apply_damage(20)` devuelven `false` y dejan `health 20`, `is_built true`, `Planks.visible true`; la quinta devuelve `true`, deja `is_built false`, `health 0`, `Planks.visible false`, `broken` 1, `state_changed` 1, `damaged` 5 con última `[0.0]`, prompt `"Barricade"`; otra llamada `apply_damage(20)` devuelve `false` y no emite `broken` ni `damaged` extra; `remove_barricade()` posterior no emite `removed`.
- `test_remove_barricade_clears_without_broken`: construir; `watch_signals`; `remove_barricade()` deja `is_built false`, `health 0`, `Planks.visible false`, `removed` 1, `state_changed` 1, `broken` 0, `damaged` 0, prompt `"Barricade"`; repetir no emite; `apply_damage(10)` devuelve `false`.
- `test_set_enabled_false_disables_layer_prompt_and_actions`: `set_enabled(false)` deja capa 0, prompt `""`, `can_interact(null) false`; `watch_signals`, `interact(null)` y `build()` no construyen ni emiten; `set_enabled(true)` restaura capa 16 y prompt `"Barricade"`; construir y deshabilitar deja capa 0/prompt `""`, rehabilitar deja prompt `"Remove barricade"` y capa 16.

- [ ] **Paso 2 — ver fallar los tests**

```bash
./tools/test.sh -gtest=res://tests/unit/test_project_setup.gd
./tools/test.sh -gtest=res://tests/unit/test_barricade.gd
```

Esperado: fallo por capa 7 ausente/clase `Barricade` inexistente.

- [ ] **Paso 3 — implementar**

Agregar `3d_physics/layer_7="debris"` en `project.godot`. Crear `barricade.gd` con `class_name Barricade extends Interactable` y la interfaz anterior; usar `@onready var _planks: Node3D = $Planks`; en `_ready()` duplicar el `material_override` de los 3 `MeshInstance3D` bajo `Planks` a un único material compartido y guardar `_plank_base_color`. Crear `barricade.tscn` con el árbol y valores exactos de "Geometría y valores verificados". El flash/sacudida usa un `Tween` guardado y reiniciado en cada daño; `_reset_planks_feedback()` mata el tween, restaura color base y `Planks.position = Vector3.ZERO`.

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_project_setup.gd
./tools/test.sh -gtest=res://tests/unit/test_barricade.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add project.godot game/interaction/barricade.gd game/interaction/barricade.gd.uid game/interaction/barricade.tscn tests/unit/test_barricade.gd tests/unit/test_project_setup.gd
git commit -m "feat: add barricade component and debris physics layer"
```

---

## Task 2 — Barricadas en `Door`/`HouseWindow`, `WindowUpper` y soga

**Archivos:**

- Modificar: `game/interaction/door.gd`, `game/interaction/door.tscn`, `game/interaction/house_window.gd`, `game/interaction/window.tscn`.
- Modificar: `game/levels/house.tscn` (solo `WindowUpper.allows_barricade = false`).
- Modificar: `tests/unit/test_door.gd`, `tests/unit/test_house_window.gd`, `tests/unit/test_rope.gd`.
- Modificar: `tests/integration/test_house_interactions.gd` (aserciones de cableado de barricadas).

**Interfaces:**

- Consume: `Barricade` (Task 1), `Door`, `HouseWindow`, `Rope`.
- Produce:
  - `Door` y `HouseWindow`: `@export var allows_barricade: bool = true`; `@onready var barricade: Barricade = $Barricade`; `can_interact(player) -> bool` devuelve `not barricade.is_built`; `toggle()` retorna sin efecto si `barricade.is_built`; `get_prompt()` del asa sin cambios.
  - Señales de `barricade`: `built` → si `is_open`: `is_open = false`, `_apply_link_state()`, `_animate_swing()`, `state_changed.emit()`; si ya estaba cerrada no cambia hoja ni emite. `removed` → `_apply_link_state()` (no cambia `is_open` ni emite; la abertura queda cerrada con link deshabilitado). `broken` → `is_open = true`, `_apply_link_state()`, `_animate_swing()`, `state_changed.emit()`.
  - `_ready()`: resolver link como hoy, conectar señales de `barricade`, `is_open = starts_open`, fijar link/pivote y llamar `barricade.set_enabled(allows_barricade)` y `_sync_interaction_shapes()`.

- [ ] **Paso 1 — escribir/adaptar tests rojos**

En `tests/unit/test_door.gd`: extender `_spawn_door(starts_open := false, allows_barricade := true)` para fijar `door.allows_barricade` antes de `add_child`; agregar:

- `test_barricade_child_configuration_and_prompt`: nodo `Barricade` existe, `is Barricade`, `position ≈ Vector3(0, 1.1, 0)`, `build_prompt_key == "Barricade door"`, `get_prompt() == "Barricade door"`, `collision_layer == 16`, no construida.
- `test_building_barricade_on_open_door_closes_it_disables_link_and_blocks_handle`: puerta abierta (`starts_open true`, link `enabled true`, `swing_duration = 0.05`); `watch_signals(door)`; `barricade.build()`; inmediato: `barricade.is_built true`, `door.is_open false`, link `enabled false`, `door.can_interact(null) false`, `barricade.get_prompt() == "Remove barricade"`, `state_changed` 1; `door.toggle()` y `door.interact(null)` no cambian estado ni emiten más; `await wait_seconds(0.12)` + `wait_physics_frames(1)`: pivote en `0.0` (±0.02).
- `test_building_on_closed_door_emits_no_state_change`: cerrada; `watch_signals(door)`; `barricade.build()`; `is_open false`, link false, `state_changed` 0, `can_interact(null) false`.
- `test_broken_barricade_forces_door_open_enables_link_and_restores_handle`: cerrada, `swing_duration = 0.05`; construir; `watch_signals(door)`; `barricade.apply_damage(100.0)` devuelve `true`; inmediato: `is_open true`, link `enabled true`, `can_interact(null) true`, `state_changed` 1, `barricade.is_built false`; tras esperar 0.12 s + frame de física: pivote ≈ `-deg_to_rad(90.0)`; `get_prompt() == "Close door"`.
- `test_removed_barricade_leaves_door_closed`: abierta; construir (cierra); `watch_signals(door)`; `barricade.remove_barricade()`; `is_open false`, link `enabled false`, `can_interact(null) true`, `state_changed` 0, `get_prompt() == "Open door"`.
- `test_allows_barricade_false_disables_point_without_touching_handle`: `_spawn_door(false, false)`; `barricade.collision_layer == 0`, prompt `""`, `can_interact(null) false`; `barricade.build()` no construye; la puerta sigue operando (`door.can_interact(null) true`, `door.interact(null)` abre y habilita link).

En `tests/unit/test_house_window.gd`: extender `_spawn_window(starts_open := false, allows_barricade := true)` y replicar los 6 tests anteriores con `Barricade` en `(0, 1.5, 0)`, `build_prompt_key == "Barricade window"`, prompts `"Barricade window"` / `"Remove barricade"` / `"Open window"` / `"Close window"`, ángulo abierto `-deg_to_rad(60.0)` y link `WindowPatioLink`.

En `tests/unit/test_rope.gd` agregar:

- `test_barricade_build_and_break_sync_rope_with_window_state`: ventana cerrada + soga; `window.interact(null)` abre → `rope.collision_layer == 16`, prompt `"Descend rope"`; `window.barricade.build()` cierra la ventana → `window.is_open false`, `rope.collision_layer == 0`, prompt `""`; `window.barricade.apply_damage(100.0)` fuerza apertura → `window.is_open true`, `rope.collision_layer == 16`, prompt `"Descend rope"`.

En `tests/integration/test_house_interactions.gd`: en `test_thresholds_are_wired_with_positions_and_initial_states` agregar que `DoorSouth`, `DoorInner`, `WindowLower` tienen `allows_barricade true` y su `Barricade` hija con `collision_layer == 16` y sin construir; `WindowUpper` tiene `allows_barricade false`, `Barricade.collision_layer == 0`, `get_prompt() == ""`; los conteos existentes (6 thresholds, 4 links, 3 blockers, 6 siege points) se conservan.

- [ ] **Paso 2 — ver fallar los tests**

```bash
./tools/test.sh -gtest=res://tests/unit/test_door.gd
./tools/test.sh -gtest=res://tests/unit/test_house_window.gd
./tools/test.sh -gtest=res://tests/unit/test_rope.gd
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
```

- [ ] **Paso 3 — implementar**

Agregar `ext_resource` de `barricade.tscn` y nodo `Barricade` en `door.tscn` (transform `(0, 1.1, 0)`, `build_prompt_key = "Barricade door"`) y `window.tscn` (transform `(0, 1.5, 0)`, `build_prompt_key = "Barricade window"`), actualizando `load_steps`. Implementar en `door.gd` y `house_window.gd` el export, la referencia `barricade`, las conexiones y los handlers descritos; `_ready()` llama `barricade.set_enabled(allows_barricade)` después de resolver el link. En `house.tscn` agregar `allows_barricade = false` al nodo `WindowUpper`.

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_door.gd
./tools/test.sh -gtest=res://tests/unit/test_house_window.gd
./tools/test.sh -gtest=res://tests/unit/test_rope.gd
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/interaction/door.gd game/interaction/door.tscn game/interaction/house_window.gd game/interaction/window.tscn game/levels/house.tscn tests/unit/test_door.gd tests/unit/test_house_window.gd tests/unit/test_rope.gd tests/integration/test_house_interactions.gd
git commit -m "feat: wire barricades into doors and windows"
```

---

## Task 3 — Estado `BARRICADE` del zombie y ataque a barricadas

**Archivos:**

- Modificar: `game/zombies/zombie.gd`.
- Crear: `tests/integration/test_zombie_barricade.gd`.

**Interfaces:**

- Consume: `Barricade` (Task 1), `Door`/`HouseWindow` con barricada (Task 2), `NavigationService`, `House`.
- Produce en `Zombie`:
  - `enum State { CHASE, WINDUP, RECOVER, STAGGER, FALL, TRAPPED, TRAVERSE, DEAD, SEARCH, SIEGE, BARRICADE }`.
  - Exports `barricade_damage: float = 20.0`, `barricade_attack_range: float = 1.8`; vars privadas `_barricade_target: Barricade`, `_barricade_winding_up: bool`.
  - `_tick_state`: `State.BARRICADE: _tick_barricade(delta)`.
  - `_chase(delta)`: tras `_navigate_toward(...)` (tanto hacia `_target.global_position` como hacia `_perception.last_seen_position`), llamar `_try_enter_barricade()`; si entra, terminar el tick.
  - `_tick_search(delta)`: si `flat.length() <= 0.6`: `_search_turning = true`, `_stop_agent()` y, si el último punto visto no es alcanzable (`_is_destination_reachable`) y hay barricada en rango, `_try_enter_barricade(true)`; si no, `_search_turning = false`, `_navigate_toward(...)` y `_try_enter_barricade()`.
  - `_try_enter_barricade(assume_blocked := false) -> bool`: exige `assume_blocked` o (`_has_path and not _agent.is_target_reachable()`); busca la `Barricade` construida (`is_built` y habilitada) más cercana en grupo `barricades` con distancia horizontal a `get_attack_position()` ≤ `barricade_attack_range`; si existe, `_enter_barricade(barricade)` y devuelve `true`.
  - `_enter_barricade(barricade)`: `_stop_agent()`, guarda `_barricade_target`, `_barricade_winding_up = true`, `_state_time = windup_duration`, `_search_turning = false`, `state = State.BARRICADE`, `_set_warning(true)`.
  - `_tick_barricade(delta)`: fuerza `velocity.x = 0.0`, `velocity.z = 0.0`; si el target es nulo/inválido o `not is_built`: limpia objetivo/aviso y `_enter_state_from_perception()`; si la percepción está habilitada y `_perception.can_see`: limpia objetivo y `_enter_chase()`; descuenta `_state_time`; al llegar a 0: si estaba en windup aplica `_barricade_target.apply_damage(barricade_damage)`, apaga aviso, marca fin de windup y `_state_time = attack_cooldown`; si no, inicia nuevo windup (`_state_time = windup_duration`, aviso encendido).
  - `_update_facing(delta)`: en `BARRICADE`, mirar hacia `_barricade_target.get_attack_position() - global_position` con `_face_direction`.
  - `_clear_barricade_target()`: limpia `_barricade_target`, `_barricade_winding_up` y apaga aviso (`_set_warning(false)`); llamarla al entrar a `CHASE`, `SEARCH`, `SIEGE` y en `take_damage`/`_die` (incluido el golpe letal).
  - No cambian ataque al jugador, `WINDUP/RECOVER`, `TRAVERSE`, `FALL`, `TRAPPED`, percepción, links ni `_on_link_reached`.

- [ ] **Paso 1 — escribir tests rojos**

Crear `tests/integration/test_zombie_barricade.gd` con constantes `HouseScene`, `ServiceScript`, `ZombieScene`; helpers:
- `_spawn_house_world()` como en `test_zombie_thresholds.gd` (house + servicio, esperar `navigation_ready` 25 s).
- `_spawn_target(position) -> StaticBody3D`: `StaticBody3D` capa 1 mask 0 en grupo `player`, `CollisionShape3D` con caja `(0.6, 1.8, 0.6)` en `(0, 0.9, 0)`, `global_position = position`; sirve tanto para percepción desactivada como para el raycast de visión con percepción activada.
- `_spawn_zombie(position, yaw := 0.0, perception_enabled := false) -> Zombie`: instancia `ZombieScene`, fija `position`, `rotation.y` y `(zombie.get_node("ZombiePerception") as ZombiePerception).enabled = perception_enabled` antes de `_root.add_child(zombie)`. Para cualquier test que necesite exports propios (`windup_duration`, `attack_cooldown`, `siege_radius`) o `set_siege_anchor`, instanciar `ZombieScene` directamente en el test, fijar posición/rotación/percepción/exports antes de `_root.add_child(zombie)`; `_spawn_zombie` se reserva para los casos con valores por defecto.
- `_wait_for_state(zombie, state, max_frames := 240) -> bool` igual que en tests existentes.

Tests:

1. `test_chase_zombie_attacks_window_barricade_breaks_and_traverses`: mundo casa; `WindowLower` cerrada con `barricade.build()`; link `WindowPatioLink.enabled false`; target en `(-2.0, 0.1, -1.4)`; zombie en `(3.0, 0.05, -1.4)` con percepción desactivada, `windup_duration = 0.1`, `attack_cooldown = 0.1`; `watch_signals(window.barricade)` y `watch_signals(window)`; loop hasta 900 frames registrando `saw_barricade = state == BARRICADE` y `saw_traverse = state == TRAVERSE`, cortando cuando `saw_traverse and zombie.state == CHASE and zombie.global_position.x < -0.5`; assert `saw_barricade`, `saw_traverse`, `window.is_open true`, link `enabled true`, `barricade.is_built false`, `window.can_interact(null) true`, `broken` emitida 1 vez, `damaged` ≥ 5, `state_changed` de `window` 1, y zombie dentro (`x < -0.5`).
2. `test_chase_zombie_attacks_south_door_barricade_breaks_and_traverses`: igual con `DoorSouth` (`barricade.build()`, link `DoorSouthLink` deshabilitado), target `(-7.0, 0.1, -2.0)`, zombie `(-7.0, 0.05, 4.5)`, `windup_duration = 0.1`, `attack_cooldown = 0.1`; loop hasta 900 frames cortando cuando `saw_traverse and zombie.state == CHASE and zombie.global_position.z < 1.0`; assert `saw_barricade`, `saw_traverse`, `door.is_open true`, link `enabled true`, `barricade.is_built false`, `state_changed` de `door` 1, `broken` 1.
3. `test_windup_and_cooldown_gate_barricade_damage`: mundo casa; `WindowLower` barricada; target `(-2.0, 0.1, -1.4)`; zombie en `(0.9, 0.05, -1.4)` con percepción desactivada, `windup_duration = 0.2`, `attack_cooldown = 0.3`; esperar estado `BARRICADE`; `watch_signals(barricade)`; `await wait_for_signal(barricade.damaged, 2.0)`; assert `barricade.health == 80.0`; `await wait_seconds(0.2)`; assert `barricade.health == 80.0` (cooldown aún activo); `await wait_for_signal(barricade.damaged, 2.0)`; assert `barricade.health == 60.0`.
4. `test_removing_barricade_mid_attack_leaves_window_closed`: mundo casa; `WindowLower` barricada; target interior; zombie en `(3.0, 0.05, -1.4)` desactivado; esperar estado `BARRICADE`; `watch_signals(barricade)`; `barricade.interact(null)`; assert `not barricade.is_built`, `health == 0`, `removed` 1, `broken` 0, `window.is_open false`, link `enabled false`; esperar 2 frames de física: `zombie.state != BARRICADE`; en 60 frames siguientes nunca `TRAVERSE` y `zombie.global_position.x > 0.3`; `barricade.get_prompt() == "Barricade window"`, `window.get_prompt() == "Open window"`.
5. `test_stagger_interrupts_and_returns_to_barricade`: mundo casa; `WindowLower` barricada; target interior; zombie en `(0.9, 0.05, -1.4)` desactivado con `windup_duration = 1.0`; esperar `BARRICADE`; `zombie.take_damage(10.0, Vector3.ZERO, 0.15)`; assert `state == STAGGER`, `_barricade_target == null`, `barricade.health == 100.0`; esperar hasta 180 frames a que vuelva a `BARRICADE` y assert `_barricade_target == barricade`, o que haya cruzado si la ventana se abriera (no ocurre: sigue construida).
6. `test_siege_zombie_never_attacks_barricade`: mundo casa; `WindowLower` barricada; target interior `(-2.0, 0.1, -1.4)`; percepción activada; zombie con `siege_radius = 0.6`, `set_siege_anchor(Vector3(0.6, 0.0, -1.4))` antes de `add_child`, en `(0.6, 0.05, -1.4)`; durante 300 frames registrar si `state == BARRICADE`; assert nunca `BARRICADE`, `barricade.health == 100.0`, `barricade.is_built true`, `perception.has_seen false`.
7. `test_closed_opening_without_barricade_is_not_attacked`: mundo casa; `WindowLower` cerrada sin `build()`; target interior; zombie en `(3.0, 0.05, -1.4)` desactivado; durante 240 frames assert `zombie.state != BARRICADE`; todas las `Barricade` del grupo `barricades` tienen `health == 0` e `is_built false`.
8. `test_reachable_target_near_barricade_is_not_attacked`: mundo casa; `WindowLower` barricada; target en `(3.5, 0.1, -1.4)` (mismo patio); zombie en `(0.8, 0.05, -1.4)` (a 0,95 m de la barricada) desactivado; durante 120 frames assert `state != BARRICADE`, `barricade.health == 100.0` e `is_built true`.
9. `test_search_zombie_enters_barricade_from_memory`: mundo casa; `WindowLower.interact(null)` abierta y link habilitado; target `(-1.2, 0.1, -1.4)`; zombie en `(3.0, 0.05, -1.4)` con yaw `PI/2` (mirando a `-X`), percepción activada con `memory_duration = 0.2`, `search_duration = 5.0`, `check_interval = 0.05`, `windup_duration = 0.1`, `attack_cooldown = 0.1`; esperar hasta 120 frames a `state == CHASE and perception.has_seen`; `window.barricade.build()` (cierra ventana y deshabilita link); esperar hasta 120 frames a `not perception.can_see`; esperar `SEARCH` (hasta 120 frames); luego `BARRICADE` (hasta 240 frames); assert `_barricade_target == barricade`; esperar hasta 120 frames a que `barricade.health < 100.0`.
10. `test_search_turning_near_threshold_attacks_barricade_across_it`: mundo casa; `WindowLower` barricada; target interior `(-2.0, 0.1, -1.4)`; zombie en `(0.45, 0.05, -1.4)` con percepción activada; esperar 1 frame de física (primer `check_now` con target oculto); fijar `perception.check_interval = 100.0`, `perception._timer = 100.0`, `perception.has_seen = true`, `perception.last_seen_position = Vector3(-0.10, 0.1, -1.4)`, `perception.memory_left = 4.0`, `perception.search_duration = 5.0`; llamar `zombie._enter_search()`; esperar hasta 30 frames a `state == BARRICADE`; assert `_barricade_target == barricade`.
11. `test_visible_player_with_perception_enabled_breaks_off_barricade`: mundo casa; `WindowLower` barricada; target interior; zombie en `(0.9, 0.05, -1.4)` con percepción activada; esperar 1 frame; fijar `perception.check_interval = 100.0`, `perception._timer = 100.0`, `perception._can_see = true`; llamar `zombie._enter_barricade(barricade)`; esperar 1 frame de física; assert `zombie.state == CHASE`, `_barricade_target == null`, `barricade.health == 100.0`.

- [ ] **Paso 2 — ver fallar los tests**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_barricade.gd
```

- [ ] **Paso 3 — implementar**

En `zombie.gd`: agregar enum/export/vars y métodos según Interfaces. `_find_barricade_in_range() -> Barricade` recorre `get_tree().get_nodes_in_group("barricades")`, filtra `is Barricade`, `is_built`, `can_interact(null)`, calcula distancia horizontal a `get_attack_position()` y devuelve la más cercana dentro de `barricade_attack_range`. `_is_destination_reachable(destination) -> bool` usa `NavigationServer3D.map_get_path(_agent.get_navigation_map(), global_position, destination, true, _agent.navigation_layers)`; si el mapa no es válido devuelve `true`; si el path está vacío devuelve `false`; si no, comprueba último punto a ≤0.5 m horizontal y ≤1.0 m vertical del destino. Insertar la detección en `_chase`/`_tick_search` después de navegar; asegurar que `_enter_barricade`, `_tick_barricade`, `_update_facing` y la limpieza en transiciones/`take_damage`/`_die` cumplan el contrato. No tocar otras ramas de la FSM.

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_zombie_barricade.gd
```

Si alguna coordenada de `test_search_turning...` falla solo por el último punto del navmesh, ajustar la coordenada del zombie/destino dentro de la vecindad del hueco manteniendo la aserción de que entra en `BARRICADE`; registrar el ajuste en el mensaje del commit.

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/zombies/zombie.gd tests/integration/test_zombie_barricade.gd
git commit -m "feat: make zombies attack blocking barricades"
```

---

## Task 4 — `DestructibleProp`, `crate.tscn` y daño melee a props

**Archivos:**

- Crear: `game/destruction/destructible_prop.gd`, `game/destruction/crate.tscn`.
- Modificar: `game/combat/player_combat.gd`.
- Crear: `tests/unit/test_destructible_prop.gd`.
- Modificar: `tests/integration/test_combat_scene.gd`.

**Interfaces:**

- Consume: `MeleeArc.select_targets`, `PlayerCombat`, `Zombie`.
- Produce:

```gdscript
class_name DestructibleProp
extends StaticBody3D

signal damaged(health_left: float)
signal broken

@export var max_health: float = 100.0
@export var flash_duration: float = 0.08

var health: float = 100.0

func is_broken() -> bool
func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO) -> void
```

- `_ready()`: `health = max_health`, `_broken = false`, resolver `$IntactShape`, `$Intact/Mesh`, `$Fragments`; duplicar el material de `Intact/Mesh` para el flash y guardar su color base; asegurar fragmentos ocultos, `freeze = true`, capa 64, mask 2. La raíz ya está en capa 2/mask 0/grupo `destructibles` desde `crate.tscn`.
- `take_damage(amount, impulse)`: no-op si `_broken` o `amount <= 0`; resta vida con mínimo 0; `_flash()` (blanco → color base en `flash_duration`); emite `damaged(health)`; si `health <= 0`: `_break(impulse)`.
- `_break(impulse)`: guarda `_broken = true` una sola vez; `remove_from_group("destructibles")`; `remove_from_group("nav_patio")`; `collision_layer = 0`; `Intact.visible = false`; `_intact_shape.set_deferred("disabled", true)`; `Fragments.visible = true`; para cada `RigidBody3D` hijo: `visible = true`, `collision_layer = 64`, `collision_mask = 2`, `freeze = false`, `sleeping = false`, y `linear_velocity` según fórmula y constantes de "Geometría y valores verificados"; al final emite `broken` una vez. `broken` se emite después de sacar grupos y desactivar colisión/layer.
- `PlayerCombat._resolve_hit(is_shove)`: mantiene la selección/daño de zombies existente; agrega selección separada de candidatos del grupo `"destructibles"` que sean `DestructibleProp` y `not is_broken()`, usando `MeleeArc.select_targets` con los mismos `origin`, `forward`, radio/semiángulo/máximo (`shove_*` o `attack_*`) y `vertical_tolerance`; a cada prop seleccionado llama `take_damage(damage, impulse)` con `damage = shove_damage` (5) o `attack_damage` (40) e `impulse` = dirección horizontal normalizada de `origin` al prop multiplicada por `shove_knockback` (8,0) o `attack_knockback` (4,5). El hitstop se dispara si al menos un zombie vivo o prop recibió daño en el swing.

- [ ] **Paso 1 — escribir tests rojos**

Crear `tests/unit/test_destructible_prop.gd` con `const CrateScene := preload("res://game/destruction/crate.tscn")` y helper `_spawn_crate(at := Vector3.ZERO) -> DestructibleProp`:

- `test_initial_state_geometry_and_frozen_hidden_fragments`: `health 100`, `is_broken false`, grupo `destructibles`, capa 2/mask 0; `Intact.visible true`, `Intact/Mesh` `BoxMesh` `(0.9,0.9,0.9)` en `(0,0.45,0)`; `IntactShape` `BoxShape3D` `(0.9,0.9,0.9)` en `(0,0.45,0)`; `Fragments.visible false`; 8 hijos `RigidBody3D`, cada uno `visible false`, `freeze true`, capa 64, mask 2, con `BoxShape3D`/`BoxMesh` `(0.42,0.42,0.42)` y posiciones de la grilla 2×2×2 (`x/z ±0.225`, `y 0.45 ± 0.225`).
- `test_partial_damage_emits_damaged_flashes_and_does_not_break`: `watch_signals`; capturar color base; `take_damage(40.0)`; `health 60`, `is_broken false`, `damaged` 1 con `[60.0]`, `broken` 0, `Intact.visible true`, fragmentos ocultos/congelados, color de malla inmediato `Color.WHITE`; tras `await wait_seconds(0.2)` color ≈ base; `take_damage(0.0)` y `take_damage(-5.0)` no cambian vida ni señales.
- `test_lethal_damage_breaks_once_removes_groups_and_releases_fragments`: agregar la caja a `nav_patio`; `watch_signals`; capturar posiciones iniciales de fragmentos; `take_damage(60.0)`; assert `health 0`, `is_broken true`, `damaged` 1 con `[0.0]`, `broken` 1, fuera de `destructibles` y `nav_patio`, `collision_layer 0`, `Intact.visible false`, `Fragments.visible true`; esperar 1 frame de física y assert `IntactShape.disabled true`; los 8 fragmentos `visible true`, `freeze false`, `sleeping false`, capa 64, mask 2, `linear_velocity.y > 0.0`; `take_damage(40.0)` posterior no emite señales ni cambia vida; `await wait_physics_frames(8)`: cada fragmento se movió >0.05 m de su posición inicial.
- `test_impulse_pushes_all_fragments_away_from_hit`: `take_damage(100.0, Vector3(4.5, 0.0, 0.0))`; inmediato: los 8 fragmentos tienen `linear_velocity.x > 0.0` y `linear_velocity.y > 0.0`, `freeze false`, visibles.
- `test_zero_impulse_still_blows_fragments_radially_up`: capturar centro (`Intact/Mesh.global_position`); `take_damage(100.0)`; para cada fragmento: `linear_velocity.y > 0.0` y `Vector2(linear_velocity.x, linear_velocity.z).dot(Vector2(initial.x - center.x, initial.z - center.z)) > 0.0`; tras 8 frames de física las distancias entre al menos un par de fragmentos aumentaron.

En `tests/integration/test_combat_scene.gd`: agregar `const CrateScene := preload("res://game/destruction/crate.tscn")`, helper `_spawn_crate(at: Vector3) -> DestructibleProp` y `after_each()` que restaure `Engine.time_scale = 1.0`; tests:

- `test_bat_damages_crate_in_arc_only`: suelo, jugador, `combat.hitstop_enabled = false`; caja frontal en `(0, 0, -2.0)`, trasera en `(0, 0, 2.0)`, fuera de radio en `(0, 0, -3.0)`; `assert_true(combat.try_attack())`; `await wait_seconds(0.2)`; frontal `health 60`, trasera y fuera de radio `health 100`.
- `test_shove_damages_crate_for_five`: igual con `try_shove()` y caja frontal: `health 95`, `is_broken false`, fragmentos congelados/ocultos.
- `test_three_bat_hits_break_crate_and_fragments_activate`: suelo, jugador, `hitstop_enabled = false`, `attack_cooldown = 0.05`, caja frontal; `watch_signals(crate)`; 3 ciclos de `assert_true(combat.try_attack())` + `await wait_seconds(0.12)`; assert `is_broken true`, `Intact.visible false`, `broken` 1, `damaged` 3, `Fragments.visible true`, 8 fragmentos visibles/`freeze false`/capa 64/mask 2 con `linear_velocity.length() > 0.5`; cuarto `try_attack()` + espera no emite `broken` extra.
- `test_bat_hits_zombie_and_crate_in_same_swing`: zombie quieto en `(0, 0, -2.2)` y caja en `(0.6, 0, -2.0)`; `try_attack()` + `await wait_seconds(0.2)`; zombie `health 60` y caja `health 60`.
- `test_prop_hitstop_triggers_on_prop_hit_but_not_on_miss`: suelo, jugador, `attack_cooldown = 0.05`; caja frontal; `combat.hitstop_enabled = true`, `hitstop_time_scale = 0.5`; llamar directamente `combat._resolve_hit(false)`; assert caja `health 60` y `Engine.time_scale == 0.5`; restaurar `Engine.time_scale = 1.0`; mover la caja a `(0, 0, 2.0)`; `combat._resolve_hit(false)`; assert `Engine.time_scale == 1.0` y caja sigue `health 60`.

- [ ] **Paso 2 — ver fallar los tests**

```bash
./tools/test.sh -gtest=res://tests/unit/test_destructible_prop.gd
./tools/test.sh -gtest=res://tests/integration/test_combat_scene.gd
```

- [ ] **Paso 3 — implementar**

Crear `destructible_prop.gd` y `crate.tscn` según Interfaces y "Geometría y valores verificados" (la raíz de `crate.tscn` en `groups=["destructibles"]`; los 8 fragmentos con nombres `Fragment1..Fragment8`, ocultos, congelados, capa 64/mask 2). En `player_combat.gd`, factorizar la selección de arco en un helper privado si hace falta, pero mantener intacta la selección/daño de zombies; agregar la selección separada de `DestructibleProp` y el cálculo de `hit_any` para hitstop.

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/unit/test_destructible_prop.gd
./tools/test.sh -gtest=res://tests/integration/test_combat_scene.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/destruction/destructible_prop.gd game/destruction/destructible_prop.gd.uid game/destruction/crate.tscn game/combat/player_combat.gd tests/unit/test_destructible_prop.gd tests/integration/test_combat_scene.gd
git commit -m "feat: add prefractured destructible crate and melee prop damage"
```

---

## Task 5 — Caja en la casa, rebake del patio y aiming real de barricadas

**Archivos:**

- Modificar: `game/levels/house.gd`, `game/levels/house.tscn` (agregar `Props/Crate`).
- Modificar: `tests/integration/test_house_interactions.gd`.
- Modificar: `tests/integration/test_house_scene.gd`.

**Interfaces:**

- Consume: `DestructibleProp`/`crate.tscn` (Task 4), `Barricade`/`Door`/`HouseWindow` (Tasks 1–2), `InteractionSensor`, `NavigationService`, `House._request_rebake(region_id)`.
- Produce:
  - `house.tscn`: `Props` (`Node3D`) con `Crate` instanciado de `crate.tscn` en `position = Vector3(-2.0, 0, 4.8)` y `groups = ["destructibles", "nav_patio"]`; `WindowUpper.allows_barricade = false` ya presente desde Task 2. Actualizar `load_steps` y el `ext_resource` de `crate.tscn`.
  - `house.gd`: en `_ready()` obtener `_crate` de `$Props/Crate` como `DestructibleProp` y conectar `broken` a `_on_crate_broken()` (sin doble conexión); `_on_crate_broken()` llama `_request_rebake(&"patio")` (sin `await`, mismo patrón que `toggle_rebake_piece()`).

- [ ] **Paso 1 — escribir tests rojos**

En `tests/integration/test_house_scene.gd` agregar:

- `test_house_crate_groups_and_upper_window_barricade_disabled`: `_spawn_world(false)`; `_house.get_node("Props/Crate")` es `DestructibleProp`, posición ≈ `Vector3(-2.0, 0, 4.8)`, está en grupos `destructibles` y `nav_patio`; `WindowUpper` tiene `allows_barricade false`, su `barricade.collision_layer == 0` y prompt `""`; las otras tres aberturas (`DoorSouth`, `DoorInner`, `WindowLower`) tienen `allows_barricade true` y barricada capa 16 no construida. El test existente `test_house_builds_graybox_geometry_regions_and_marks` conserva `39` estáticos y `10` mallas sin cambios.
- `test_breaking_crate_rebakes_patio_and_frees_path`: `_spawn_world(true)`; `from := Vector3(-4.5, 0.1, 4.8)`, `to := Vector3(0.5, 0.1, 4.8)`; `blocked := _path_length(_service.find_path(from, to))`; assert `blocked > _flat_distance(from, to) + 1.0`; `var crate := _house.get_node("Props/Crate") as DestructibleProp`; `crate.take_damage(100.0)`; `await wait_for_signal(_service.region_rebaked, 10.0)`; `await wait_physics_frames(4)`; `clear := _path_length(_service.find_path(from, to))`; assert `clear <= _flat_distance(from, to) + 0.8` y `blocked - clear > 1.0`; assert `not crate.is_in_group("nav_patio")`, `not crate.is_in_group("destructibles")`, `crate.collision_layer == 0`; cada fragmento visible, `freeze false`, capa 64/mask 2 y fuera de los grupos `nav_patio`, `nav_ground` y `nav_upper`.

En `tests/integration/test_house_interactions.gd` agregar helpers de rig de apuntado real (`CharacterBody3D` capa 1/mask 0 + `Camera3D` hija llamada `Camera` + `InteractionSensor` hija con `camera_path = ^"../Camera"` añadida al `_root` después de la casa) y `_aim_at(face_position, outward)` igual que `test_interaction_sensor.gd` (jugador en `face + out - Vector3(0, 1.1, 0)`, cámara en `face + out * 0.8`, `look_at(face, UP)`). Tests:

- `test_sensor_aims_door_barricade_and_handle_from_both_faces`: `_spawn_world(false)`; `DoorSouth` con `swing_duration = 0.0`; spawn rig; referencias a `barricade := door.get_node("Barricade") as Barricade`, `bf := barricade.get_node("InteractionFront") as CollisionShape3D`, `bb := InteractionBack`, `hf := door.get_node("InteractionFront") as CollisionShape3D`. Para cada cara de barricada (`bf` con `door.global_transform.basis.z`, `bb` con `-door.global_transform.basis.z`): `_aim_at(shape.global_position, outward)`, `await wait_physics_frames(2)`, assert `sensor.target == barricade` y prompt `"Barricade door"`. Para cada cara del asa (`hf` con `door.global_transform.basis.z`, `hb` con `-basis.z`): target `door` y prompt `"Open door"`. `barricade.interact(null)` (construir); esperar 2 frames de física; apuntar a `bf`/`bb` → target `barricade`, prompt `"Remove barricade"`; apuntar a `hf` → target `null`, prompt `""` (asa bloqueada). `barricade.interact(null)` (quitar); esperar 2 frames; apuntar a `bf` → target `barricade`, prompt `"Barricade door"`; apuntar a `hf` → target `door`, prompt `"Open door"`. `door.interact(null)`; esperar 2 frames de física; apuntar a la forma frontal actual del asa (`hf.global_position` con `(door.get_node("Pivot") as Node3D).global_transform.basis.z`) → target `door`, prompt `"Close door"`.
- `test_sensor_aims_window_barricade_and_handle_from_both_faces`: igual con `WindowLower` (`swing_duration = 0.0`), `barricade` en `(0, 1.5, 0)`, prompts `"Barricade window"` / `"Remove barricade"` / `"Open window"`; construir sobre la ventana abierta: `window.interact(null)` abre (link `enabled true`, prompt `"Close window"`); `window.barricade.interact(null)` cierra y barrica; apuntar caras de barricada → target `barricade`, prompt `"Remove barricade"`; `window.barricade.apply_damage(100.0)` fuerza apertura; esperar 2 frames de física; apuntar a la forma frontal actual del asa con `pivot.global_transform.basis.z` → target `window`, prompt `"Close window"`; link `enabled true`.

- [ ] **Paso 2 — ver fallar los tests**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

- [ ] **Paso 3 — implementar**

En `house.tscn`: agregar `ext_resource` de `crate.tscn`, nodo `Props` y nodo `Crate` instanciado con `position = Vector3(-2.0, 0, 4.8)` y `groups = ["destructibles", "nav_patio"]` (actualizar `load_steps`). En `house.gd`: referencia `@onready var _crate: DestructibleProp = get_node_or_null("Props/Crate") as DestructibleProp`, conexión de `broken` en `_ready()` y handler `_on_crate_broken()` que llama `_request_rebake(&"patio")`. No cambiar `toggle_rebake_piece()`, regiones, links ni bloqueadores.

- [ ] **Paso 4 — ver los tests pasar**

```bash
./tools/test.sh -gtest=res://tests/integration/test_house_interactions.gd
./tools/test.sh -gtest=res://tests/integration/test_house_scene.gd
```

- [ ] **Paso 5 — gate y commit**

```bash
./tools/check.sh
git add game/levels/house.gd game/levels/house.tscn tests/integration/test_house_interactions.gd tests/integration/test_house_scene.gd
git commit -m "feat: place crate in patio and test barricade aiming in house"
```

---

## Task 6 — Gate final y plantilla de playtest

**Archivos:**

- Crear: `docs/playtests/2026-12-26-mvp1-corte-c-defensa.md`.

**Interfaces:**

- Consume: todo el corte C. No produce código nuevo.

- [ ] **Paso 1 — crear la plantilla de playtest**

Crear `docs/playtests/2026-12-26-mvp1-corte-c-defensa.md` (se llena después de jugar):

```markdown
# Playtest — MVP-1 corte C "Defensa" (2026-12-26)

- **Build:** <commit>
- **Tester:** <name>
- **Godot:** 4.8 stable, Forward+
- **Duración:** <minutos>
- **Resultado:** <muerte / amanecer>

## Qué se probó

- Barricadas en puerta sur, puerta interior y ventana inferior; ventana superior sin barricada.
- Ataque de zombies a barricadas bloqueantes; `SEARCH`/`SIEGE`; cruce tras romperse.
- Caja pre-fracturada en el patio; 3 golpes de bate, 8 fragmentos y rebake del navmesh.
- Regresión del corte B: puertas, ventanas, cortinas, soga, links, percepción, pozo, escalera y combate.

## Checklist

- [ ] Barricar la ventana inferior desde dentro y desde el patio; se ve el tablero y el prompt cambia.
- [ ] Un zombie que persigue al jugador ataca la barricada; se ve el windup y el flash de los tablones.
- [ ] La barricada se rompe tras varios golpes; la ventana queda abierta y los zombies entran.
- [ ] Un zombie que nunca vio al jugador merodea el patio sin atacar barricadas.
- [ ] Quitar una barricada antes de que se rompa deja la ventana cerrada y normal.
- [ ] La puerta sur y la interior se barrican igual; la ventana superior no ofrece barricada.
- [ ] La caja de madera se rompe con 3 golpes de bate y saltan 8 fragmentos; zombies y jugador no se traban con los escombros.
- [ ] Los zombies rodean la caja mientras está intacta y el hueco queda libre tras romperla.
- [ ] 10 zombies y fragmentos a 60 FPS (o al menos 30).
- [ ] Sin audio: se anota si el feedback visual (tablones, flash, windup, fragmentos) alcanza.
- [ ] Rutas, pozo, escalera, cortina, soga y combate de cortes previos siguen funcionando.

## Resultado

- **Funcionó:**
- **Confundió:**
- **Rompió:**
- **Se corta / se cambia:**
- **Nota de feel (1–5):**
- **Decisión:** <iterar feel/números / pasar al corte D>
```

- [ ] **Paso 2 — jugar el corte C**

```bash
./.tools/godot/godot --path .
```

Jugar al menos una partida completa: barricar las tres aberturas, dejar que un zombie perseguidor rompa una barricada, esconderse para observar `SIEGE` sin ataques a barricadas, golpear la caja hasta romperla y comprobar el paso libre por el patio. Anotar solo lo observado; no rebalancear números durante la primera partida.

- [ ] **Paso 3 — verificación final**

```bash
./tools/check.sh
git status --short
```

Criterio de salida del corte C:

- `./tools/check.sh` verde con todos los tests nuevos y adaptados (sin tests omitidos ni relajados).
- El juego arranca desde `main.tscn`; la primera oleada aparece solo tras `navigation_ready` y todas las rutas de spawn siguen siendo alcanzables.
- Barricadas construidas cierran la abertura y bloquean el link; zombies en `CHASE`/`SEARCH` las atacan, `SIEGE` no; al romperse la abertura queda abierta, el link habilitado y el zombie cruza con `TRAVERSE`; quitar la barricada deja la abertura cerrada.
- La caja bloquea el navmesh del patio antes de romperse; 3 golpes de bate la rompen, liberan 8 fragmentos en capa 64/mask 2 y disparan el rebake del patio; los fragmentos no estorban a jugador/zombies.
- El playtest está lleno y commiteado.

```bash
git add docs/playtests/2026-12-26-mvp1-corte-c-defensa.md
git commit -m "docs: record the slice C defense playtest"
```

Si el playtest pide cambios de feel o de números, se abren tasks nuevos en este plan y no se toca el corte D hasta cerrarlos.

---

## Self-review del plan

### Cobertura de la especificación

- [x] Capa 7 `debris` y nombres de capas: Task 1.
- [x] `Barricade` (estado, prompts, tablones, vida 100, daño 20×5, flash/sacudida, `set_enabled`, señales, `get_attack_position`): Task 1.
- [x] `Door`/`HouseWindow` con barricada (cierre al construir, bloqueo del asa, link, apertura forzada al romper, quitar deja cerrada, `allows_barricade`, `WindowUpper` deshabilitada, soga sincronizada): Tasks 2 y 5.
- [x] Zombie `BARRICADE` (enum, exports 20/1,8, detección CHASE/SEARCH, giro de búsqueda, windup/cooldown, daño, salida por rotura/quitado/stagger/visión, nunca en SIEGE, `_update_facing`, limpieza): Task 3.
- [x] `DestructibleProp` genérico y `crate.tscn` (salud 100, flash, 8 fragmentos 2×2×2, capa 64/mask 2, impulso radial+arriba+jitter, grupos, idempotencia): Task 4.
- [x] `PlayerCombat` daña props con arco/radios/topes existentes, 40/5, impulso 4,5/8,0, hitstop con props o zombies: Task 4.
- [x] `Props/Crate` en `nav_patio` a `(-2, 0, 4.8)`, rebake de `patio` al romper, paths antes/después y ausencia de servicio: Task 5.
- [x] Adaptaciones/extensiones de tests existentes sin borrar ni relajar aserciones: Tasks 1–5.
- [x] Gate por task, gate final y plantilla de playtest: todas las tasks y Task 6.

### Escaneo de pasos y consistencia de tipos

- [x] Sin `TODO`, `TBD` ni pasos sin archivo/interfaz concreto.
- [x] Nombres y firmas consistentes: `Barricade` (`interact`, `build`, `remove_barricade`, `apply_damage`, `get_attack_position`, `set_enabled`), `Door.barricade`/`HouseWindow.barricade`, `Zombie.State.BARRICADE`, `barricade_damage`, `barricade_attack_range`, `DestructibleProp` (`is_broken`, `take_damage`), `House._request_rebake`, `House._on_crate_broken`.
- [x] Geometría y valores de la spec copiados verbatim o concretados como decisiones del builder en "Geometría y valores verificados": barricada 100 HP/20 daño/0,5 s/1,2 s/1,8 m/3 tablones, caja 100 HP/0,9 m/8×0,42 m, bate 40/empuje 5, capa 7 bit 64/mask 2, `WindowUpper` sin barricada, caja en `(-2.0, 0, 4.8)`.
- [x] Cada step de test indica nombre, setup y aserciones; los steps de código indican firmas, archivos y valores; los cuerpos solo aparecen en contratos y algoritmos no obvios (detección/tick de `BARRICADE`, impulso de fragmentos).
- [x] Cada task termina con `./tools/check.sh` verde y commit; no se implementa antes de la aprobación del desarrollador.

### Revisión de los tests del Review Focus

- Punto de barricada vs asa/pared y bloqueo del asa: `test_barricade.gd`, `test_door.gd`, `test_house_window.gd` (Task 2) y tests de aiming real en `test_house_interactions.gd` (Task 5).
- Falsos positivos/negativos de `BARRICADE` (SIEGE, sin barricada, alcanzable, fuera de rango, SEARCH con memoria, SEARCH girando, visión): `test_zombie_barricade.gd` (Task 3).
- Rotura/quitado, señales únicas, idempotencia y cruce tras romper: `test_barricade.gd` (Task 1), `test_door.gd`/`test_house_window.gd`/`test_rope.gd` (Task 2) y `test_zombie_barricade.gd` (Task 3).
- Prop pre-fracturado, combate simultáneo, impulse cero y hitstop: `test_destructible_prop.gd` y `test_combat_scene.gd` (Task 4).
- Caja en navmesh, rebake y `WindowUpper`: `test_house_scene.gd` y `test_house_interactions.gd` (Task 5).

### Proporción

- El plan fija interfaces, valores y tests sin transcribir los cuerpos completos de los scripts; los bloques de código son contratos y el algoritmo acotado de `BARRICADE`/fragmentos que el implementador no puede inferir del diseño.
