# Zombar — Foundation Playable Graybox Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Crear la primera base ejecutable de Zombar en Godot 4.8: proyecto, harness de tests, reloj de partida y un jugador que se mueve, corre, salta, sube escalones y alterna cámara en primera/tercera persona dentro de una sala graybox.

**Architecture:** Proyecto Godot 4.8 con GDScript tipado y Forward+. Las reglas puras viven en clases testeables (`GameClock`, `PlayerMotion`); las escenas componen nodos pequeños (`PlayerCameraRig`, `PlayerController`, `GrayboxRoom`). La lógica de movimiento se prueba con GUT, la integración con escenas y el feel con playtest manual.

**Tech Stack:** Godot 4.8 stable, GDScript, GUT 9.7.1, gdtoolkit 4.5.0, Git.

**Spec:** [`spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md), [`spec/capability-map.md`](../../../spec/capability-map.md), [`docs/decisions/0002-navigation-and-traversal.md`](../../decisions/0002-navigation-and-traversal.md).

> **Completado (2026-12-11):** Plan ejecutado en `feat/foundation-graybox`. La revisión final fue sobre `8c681d0`; `./tools/check.sh` pasó con 27 tests/54 asserts y el arranque headless quedó limpio. El playtest manual en Windows sigue siendo el gate del usuario. Este commit añade una corrección del harness posterior al head revisado.

## Scope

Este plan cubre el primer corte vertical de MVP-0, no el MVP completo:

- Entorno Godot 4.8, GUT 9.7.1 y gdtoolkit 4.5.0 reproducibles.
- `core-runtime` en su porción mínima: `GameClock` con día/noche.
- `player-controller` en su porción jugable: movimiento, carrera, salto, escalones, cámara 1ª/3ª, captura de ratón y raycast de interacción reservado.
- Una sala graybox con escalera, plataforma, pilares y cajas.
- Tests unitarios y de integración, comandos de check y README.

**Fuera de este plan:** salud/stamina, combate, zombies, navegación, HUD, puertas/ventanas/cortinas, barricadas, soga, destrucción, i18n de UI, inventario, guardado, voxel, procgen y export a Windows. Cada uno tendrá su propio plan o spec de módulo.

## Global Constraints

- **Motor:** Godot 4.8 stable. No cambiar de versión ni de renderer sin preguntar.
- **Lenguaje:** GDScript tipado. Nada de C# en este plan.
- **Render:** Forward+ (`renderer/rendering_method="forward_plus"`).
- **Estilo:** tabs, `snake_case` para archivos/funciones/variables, `PascalCase` para clases/nodos, `CONSTANT_CASE` para constantes.
- **Escenas:** composición y señales; nada de `get_node("../../..")`.
- **Capas de colisión:** 1 = jugador, 2 = mundo. Reservadas: 3 = interactuables, 4 = zombies, 5 = props. No cambiar esta asignación sin actualizar el plan.
- **Input:** usar `physical_keycode`, no `keycode`, para que el teclado sea independiente del layout.
- **Autoloads:** el nombre de un autoload no puede coincidir con un `class_name` (Godot lanza “Class hides an autoload singleton”). En este plan `GameClock` es un nodo de escena, no un autoload.
- **Tests:** GUT para lógica pura e integración de escena. Ningún test roto se silencia ni se borra para llegar a verde.
- **Addons:** solo GUT, ya aprobado por el spec. No añadir más addons sin preguntar. No editar `addons/gut/` a mano.
- **Texto visible:** no hay UI en este corte. Si aparece cualquier texto visible, debe usar `tr()` y vivir en `localization/`.
- **Rendimiento:** objetivo 60 FPS en PC de gama media; mínimo aceptable 30 FPS. Este corte es graybox y no debe introducir cuellos de botella.
- **Commits:** un commit por tarea, después de que sus tests pasen.

## Review Focus

Los cinco fallos que más probablemente muerdan a un jugador en este corte, y el test que los fija:

1. **Mirar demasiado arriba/abajo:** el pitch debe quedar clavado en ±85° y no invertir la cámara. Lo fija `test_add_look_clamps_pitch` (Task 3).
2. **Cruzar medianoche:** el día debe incrementarse y la hora reiniciarse. Lo fija `test_midnight_wrap_increments_day` (Task 2).
3. **Mantener salto pulsado:** no debe haber bunny-hop; solo se salta en el frame de pulsación y con los pies en el suelo. Lo fija `test_jump_allowed` (Task 4).
4. **Cámara en tercera persona contra una pared:** el `SpringArm3D` debe acortarse, no atravesar la geometría. Lo fija `test_spring_arm_shortens_against_wall` (Task 3).
5. **Escalón más alto que `step_height`:** el jugador no debe teletransportarse arriba. Lo fija `test_player_does_not_climb_tall_step` (Task 4).

## Pre-flight Facts (2026-12-11)

Estos datos se validaron en un spike desechable fuera del repo antes de escribir el plan. El ejecutor puede confiar en ellos, pero Task 1 conserva el gate por si la máquina cambia:

- Godot 4.8 stable se descarga de `https://downloads.godotengine.org/?version=4.8&flavor=stable&slug=linux.x86_64.zip&platform=linux.64` y reporta `4.8.stable.official.6b1d9928d`.
- GUT 9.7.1 funciona en Godot 4.8, pero **exige** `godot --headless --path . --import` antes de `gut_cmdln.gd`; sin ese paso falla con “Some GUT class_names have not been imported”.
- GUT 9.7.1 declara oficialmente Godot 4.7.x. Si en una máquina limpia falla aun después de `--import`, **detenerse y preguntar** si se fija 4.7.2 o se cambia de runner. No cambiar la versión en silencio.
- gdtoolkit 4.5.0 funciona con Python 3.13/3.15. En esta máquina `uv` está disponible; `python3 -m venv` falla porque falta `python3-venv`.
- Una cápsula de `CharacterBody3D` **no** sube sola un escalón de 0,2 m: se queda contra la contrahuella. El plan incluye un helper `_try_step_up` validado en el spike.
- `SpringArm3D` castea a lo largo de su eje **+Z** y mueve a sus hijos hacia atrás; con una `Camera3D` como hija directa usa la forma del near-plane de la cámara.
- Keycodes físicos de Godot 4.8: W=87, A=65, S=83, D=68, Space=32, Shift=4194325, Ctrl=4194326, Esc=4194305, V=86, E=69.

## File Structure

```text
project.godot
.gitignore
tools/
  bootstrap.sh
  test.sh
  check.sh
addons/gut/                         # vendorizado; no editar
game/
  main.tscn
  core/
    game_clock.gd
  player/
    player_motion.gd
    player_camera_rig.gd
    player_camera_rig.tscn
    player_controller.gd
    player.tscn
  levels/
    graybox_room.tscn
tests/
  unit/
    test_bootstrap.gd
    test_game_clock.gd
    test_player_motion.gd
    test_player_camera_rig.gd
  integration/
    test_player_scene.gd
docs/
  playtests/
    2026-12-11-graybox-movement.md
```

Cada archivo tiene una responsabilidad: `GameClock` solo tiempo; `PlayerMotion` solo matemática pura; `PlayerCameraRig` solo cámara; `PlayerController` solo input/física del jugador; `GrayboxRoom` solo geometría de blockout.

---

### Task 1: Bootstrap Godot 4.8, GUT 9.7.1 and gdtoolkit 4.5.0

**Files:**
- Modify: `.gitignore`
- Create: `tools/bootstrap.sh`
- Create: `tools/test.sh`
- Create: `tools/check.sh`
- Create: `project.godot`
- Create: `game/main.tscn`
- Create: `tests/unit/test_bootstrap.gd`

**Interfaces:**
- Consumes: nothing.
- Produces: `./.tools/godot/godot` (4.8 stable), `addons/gut/` (9.7.1), `.venv/bin/gdformat` and `.venv/bin/gdlint` (4.5.0), `project.godot`, `./tools/test.sh`, `./tools/check.sh`, and a GUT smoke test.

- [ ] **Step 1: Add local toolchain directories to `.gitignore`**

Append:

```gitignore
# Toolchain local
.tools/
.venv/
```

- [ ] **Step 2: Create `tools/bootstrap.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_VERSION="4.8-stable"
GUT_VERSION="9.7.1"
GDTOOLKIT_VERSION="4.5.0"
TOOLS_DIR="$ROOT/.tools"
GODOT_DIR="$TOOLS_DIR/godot"
GODOT_BIN="$GODOT_DIR/godot"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$GODOT_DIR"

if [ ! -x "$GODOT_BIN" ]; then
  echo "Downloading Godot $GODOT_VERSION..."
  curl -fL --retry 3 -o "$TMP_DIR/godot.zip" \
    "https://downloads.godotengine.org/?version=4.8&flavor=stable&slug=linux.x86_64.zip&platform=linux.64"
  unzip -q "$TMP_DIR/godot.zip" -d "$TMP_DIR/godot"
  mv "$TMP_DIR/godot/Godot_v${GODOT_VERSION}_linux.x86_64" "$GODOT_BIN"
  chmod +x "$GODOT_BIN"
fi

if [ ! -d "$ROOT/addons/gut" ]; then
  echo "Vendoring GUT $GUT_VERSION..."
  curl -fL --retry 3 -o "$TMP_DIR/gut.zip" \
    "https://github.com/bitwes/Gut/archive/refs/tags/v${GUT_VERSION}.zip"
  unzip -q "$TMP_DIR/gut.zip" -d "$TMP_DIR/gut"
  mkdir -p "$ROOT/addons"
  cp -R "$TMP_DIR/gut/Gut-${GUT_VERSION}/addons/gut" "$ROOT/addons/gut"
fi

if [ ! -x "$ROOT/.venv/bin/gdformat" ]; then
  echo "Installing gdtoolkit $GDTOOLKIT_VERSION..."
  if command -v uv >/dev/null 2>&1; then
    uv venv --clear "$ROOT/.venv" --python python3
    uv pip install --python "$ROOT/.venv/bin/python" "gdtoolkit==${GDTOOLKIT_VERSION}"
  else
    python3 -m venv "$ROOT/.venv"
    "$ROOT/.venv/bin/pip" install "gdtoolkit==${GDTOOLKIT_VERSION}"
  fi
fi

"$GODOT_BIN" --version
"$ROOT/.venv/bin/gdformat" --version
"$ROOT/.venv/bin/gdlint" --version
echo "Bootstrap complete. Next: $ROOT/tools/test.sh"
```

Make it executable: `chmod +x tools/bootstrap.sh`.

- [ ] **Step 3: Create `tools/test.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/godot/godot}"
IMPORT_LOG="$(mktemp)"
OUTPUT_LOG="$(mktemp)"
trap 'rm -f "$IMPORT_LOG" "$OUTPUT_LOG"' EXIT

if ! "$GODOT" --headless --path "$ROOT" --import >"$IMPORT_LOG" 2>&1; then
  cat "$IMPORT_LOG"
  exit 1
fi

# An explicit -gtest or -gdir replaces the default directory scan. GUT's -gdir
# is repeatable, so leaving the default -gdir in place silently widens a
# focused run to the whole suite.
has_gtest=false
has_gdir=false
for arg in "$@"; do
  case "$arg" in
    -gtest|-gtest=*) has_gtest=true ;;
    -gdir|-gdir=*) has_gdir=true ;;
  esac
done

suite_args=(-gdir=res://tests -ginclude_subdirs)
if $has_gtest || $has_gdir; then
  suite_args=()
fi

# GUT 9.7.1 exits 0 when a collected script fails to parse or when no test
# runs at all, so the exit code alone cannot gate the suite.
set +e
"$GODOT" --headless --path "$ROOT" -s addons/gut/gut_cmdln.gd \
  "${suite_args[@]}" -gexit "$@" 2>&1 | tee "$OUTPUT_LOG"
status=${PIPESTATUS[0]}
set -e

if [[ $status -ne 0 ]]; then
  echo "tools/test.sh: GUT exited with status $status" >&2
  exit "$status"
fi

if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|Nothing was run' "$OUTPUT_LOG"; then
  echo "tools/test.sh: GUT reported script/collection errors; treating the run as failed." >&2
  exit 1
fi
```

Make it executable: `chmod +x tools/test.sh`.

The wrapper exits non-zero when GUT logs a parse error, a script that failed to load, or `Nothing was run`, and focused `-gtest`/`-gdir` runs omit the default `-gdir`/`-ginclude_subdirs` so they stay focused.

- [ ] **Step 4: Create `tools/check.sh`**

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

"$ROOT/.venv/bin/gdformat" --check "$ROOT/game" "$ROOT/tests"
"$ROOT/.venv/bin/gdlint" "$ROOT/game" "$ROOT/tests"
"$ROOT/tools/test.sh"
```

Make it executable: `chmod +x tools/check.sh`.

- [ ] **Step 5: Write `project.godot`**

Use this exact skeleton. Replace the `[input]` placeholder with the nine actions generated in Step 6.

```ini
; Engine configuration file.
; It's best edited using the editor UI and not directly.

config_version=5

[application]

config/name="Zombar"
run/main_scene="res://game/main.tscn"
config/features=PackedStringArray("4.8", "Forward Plus")

[debug]

gdscript/warnings/untyped_declaration=1

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[editor_plugins]

enabled=PackedStringArray("res://addons/gut/plugin.cfg")

[physics]

common/physics_ticks_per_second=60

[rendering]

renderer/rendering_method="forward_plus"

[input]

; generated from the template below
```

- [ ] **Step 6: Generate the nine input actions**

Use this exact template for every action, changing only the action name and `physical_keycode`:

```ini
move_forward={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":87,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
```

Actions and values:

| Action | `physical_keycode` |
|---|---|
| `move_forward` | 87 (W) |
| `move_back` | 83 (S) |
| `move_left` | 65 (A) |
| `move_right` | 68 (D) |
| `run` | 4194325 (Shift) |
| `jump` | 32 (Space) |
| `toggle_camera` | 86 (V) |
| `interact` | 69 (E) |
| `pause` | 4194305 (Esc) |

`interact` and `pause` se definen ya para que los siguientes planes no reescriban el input map. En este corte solo se usan movimiento, carrera, salto, cámara y `pause` para soltar el ratón.

- [ ] **Step 7: Create a minimal `game/main.tscn`**

```text
[gd_scene format=3]

[node name="Main" type="Node3D"]

[node name="Camera3D" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.6, 3)
```

Task 5 reemplaza esta escena por el graybox completo; este es solo el punto de arranque para validar el proyecto.

- [ ] **Step 8: Create the GUT smoke test**

`tests/unit/test_bootstrap.gd`:

```gdscript
extends GutTest


func test_gut_runs_on_godot_48() -> void:
	var info := Engine.get_version_info()
	assert_eq(info.major, 4)
	assert_eq(info.minor, 8)
```

- [ ] **Step 9: Run the bootstrap**

Run: `./tools/bootstrap.sh`

Expected: downloads Godot and GUT, installs gdtoolkit, prints `4.8.stable.official...`, `gdformat 4.5.0`, `gdlint 4.5.0`, then `Bootstrap complete.`

- [ ] **Step 10: Import the project and run the smoke test**

Run: `./.tools/godot/godot --headless --path . --import`
Then: `./tools/test.sh`

Expected: GUT reports `1/1 passed` and exits 0.

**Gate:** If GUT still reports “Some GUT class_names have not been imported” after a successful `--import`, or fails to load on 4.8, stop and ask the user whether to pin Godot 4.7.2 (GUT's declared support) or change the test runner. Do not change the engine version silently.

- [ ] **Step 11: Run the full check and a headless game boot**

Run: `./tools/check.sh`
Expected: `1 file would be left unchanged` (gdformat counts the checked scripts, not the formatted ones), `Success: no problems found`, and `1/1 passed`.

Run: `./.tools/godot/godot --headless --path . --quit-after 60`
Expected: exit 0 with no `SCRIPT ERROR`.

- [ ] **Step 12: Commit**

```bash
git add .gitignore tools project.godot game/main.tscn tests/unit/test_bootstrap.gd addons/gut
git commit -m "chore: bootstrap Godot 4.8 project with GUT and gdtoolkit"
```

---

### Task 2: GameClock with day/night tracking

**Files:**
- Create: `game/core/game_clock.gd`
- Create: `tests/unit/test_game_clock.gd`
- Modify: `game/main.tscn` (add a `Clock` node)

**Interfaces:**
- Consumes: Task 1's project and test harness.
- Produces: `class_name GameClock extends Node` with:
  - `signal hour_changed(hour: int)`
  - `signal day_changed(day: int)`
  - `@export var real_seconds_per_game_day: float = 600.0`
  - `@export var start_hour: float = 18.0`
  - `var day: int = 1`
  - `var time_of_day: float = 18.0` (horas, rango `[0, 24)`)
  - `func tick(delta: float) -> void`
  - `func set_time(hours: float) -> void`
  - `func reset() -> void`
  - `func get_time_string() -> String`

Behavior:
- Un día completo dura 600 s reales por defecto (10 min); a 18:00 el anochecer llega en ~50 s reales y la noche dura ~4 min. Es una decisión de ritmo para el MVP; se ajusta con playtest.
- `reset()` pone `day = 1` y `time_of_day = fposmod(start_hour, 24.0)`.
- `_ready()` llama a `reset()`.
- `_process(delta)` llama a `tick(delta)`.
- `tick(delta)` ignora `delta <= 0.0`. Calcula `hours_per_second := 24.0 / real_seconds_per_game_day`, guarda `previous_hour := int(time_of_day)`, avanza, y mientras `time_of_day >= 24.0` resta 24, incrementa `day` y emite `day_changed(day)`. Si `int(time_of_day) != previous_hour`, emite `hour_changed(int(time_of_day))` una vez con la hora final.
- `set_time(hours)` usa `fposmod(hours, 24.0)` y no cambia el día ni emite señales (es un setter de debug).
- `get_time_string()` devuelve `"%02d:%02d"` con la hora y los minutos enteros; por ejemplo `18.5 → "18:30"`, `0.0 → "00:00"`, `9.25 → "09:15"`.

- [ ] **Step 1: Write the failing tests**

`tests/unit/test_game_clock.gd`:

```gdscript
extends GutTest


func test_reset_applies_start_hour_and_day_one() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.start_hour = 6.0
	clock.reset()
	assert_almost_eq(clock.time_of_day, 6.0, 0.001)
	assert_eq(clock.day, 1)


func test_set_time_wraps_around_midnight() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(24.0)
	assert_almost_eq(clock.time_of_day, 0.0, 0.001)
	clock.set_time(-1.0)
	assert_almost_eq(clock.time_of_day, 23.0, 0.001)


func test_time_string_formats_hours_and_minutes() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.5)
	assert_eq(clock.get_time_string(), "18:30")
	clock.set_time(0.0)
	assert_eq(clock.get_time_string(), "00:00")
	clock.set_time(9.25)
	assert_eq(clock.get_time_string(), "09:15")


func test_tick_advances_at_configured_rate() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.real_seconds_per_game_day = 600.0
	clock.set_time(18.0)
	clock.tick(60.0)
	assert_almost_eq(clock.time_of_day, 20.4, 0.001)


func test_midnight_wrap_increments_day() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(23.5)
	var days: Array[int] = []
	var hours: Array[int] = []
	clock.day_changed.connect(func(day: int) -> void: days.append(day))
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(60.0)
	assert_eq(clock.day, 2)
	assert_almost_eq(clock.time_of_day, 1.9, 0.001)
	assert_eq(days, [2])
	assert_eq(hours, [1])


func test_tick_ignores_zero_and_negative_delta() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(12.0)
	clock.tick(0.0)
	clock.tick(-5.0)
	assert_almost_eq(clock.time_of_day, 12.0, 0.001)
	assert_eq(clock.day, 1)


func test_hour_changed_emitted_once_per_hour() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.0)
	var hours: Array[int] = []
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(30.0)
	assert_eq(hours, [19])


func test_hour_changed_not_emitted_within_same_hour() -> void:
	var clock: GameClock = autofree(GameClock.new())
	clock.set_time(18.0)
	var hours: Array[int] = []
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.tick(1.0)
	assert_eq(hours.size(), 0)
```

El tipo explícito es obligatorio en Godot 4.8 porque `autofree()` no está tipado; la implementación usa `var clock: GameClock = autofree(GameClock.new())`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `./tools/test.sh -gtest=res://tests/unit/test_game_clock.gd`

Expected: FAIL because `GameClock` does not exist yet (parse error or unresolved identifier).

- [ ] **Step 3: Implement `game/core/game_clock.gd`**

Implement the exact API and behavior from the Interfaces block. Keep the file focused on time; no game state, pause, or HUD logic.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `./tools/test.sh -gtest=res://tests/unit/test_game_clock.gd`

Expected: all game-clock tests pass.

- [ ] **Step 5: Add the clock to `game/main.tscn`**

Add an `ext_resource` for `res://game/core/game_clock.gd` and a child:

```text
[node name="Clock" type="Node" parent="."]
script = ExtResource("1")
```

Run: `./.tools/godot/godot --headless --path . --quit-after 60`

Expected: exit 0 with no `SCRIPT ERROR`.

- [ ] **Step 6: Format, lint and commit**

Run: `./.venv/bin/gdformat game tests`
Run: `./tools/check.sh`
Expected: clean and all tests pass.

```bash
git add game/core/game_clock.gd tests/unit/test_game_clock.gd game/main.tscn
git commit -m "feat(core): add game clock with day/night tracking"
```

---

### Task 3: First/third person camera rig

**Files:**
- Create: `game/player/player_camera_rig.gd`
- Create: `game/player/player_camera_rig.tscn`
- Create: `tests/unit/test_player_camera_rig.gd`

**Interfaces:**
- Consumes: Task 1's harness.
- Produces: `class_name PlayerCameraRig extends Node3D` with:
  - `enum Mode { FIRST_PERSON, THIRD_PERSON }`
  - `signal mode_changed(mode: Mode)`
  - `@export var third_person_distance: float = 3.0`
  - `@export var mouse_sensitivity: float = 0.0025`
  - `@export var pitch_limit_deg: float = 85.0`
  - `var mode: Mode = Mode.FIRST_PERSON`
  - `@onready var pitch_pivot: Node3D = $PitchPivot`
  - `@onready var spring_arm: SpringArm3D = $PitchPivot/SpringArm3D`
  - `func add_look(delta: Vector2) -> void`
  - `func get_yaw() -> float`
  - `func set_mode(new_mode: Mode) -> void`
  - `func toggle_mode() -> void`

Scene tree `game/player/player_camera_rig.tscn`:

```text
CameraRig (Node3D, player_camera_rig.gd)
└─ PitchPivot (Node3D)
   └─ SpringArm3D (spring_length = 0.0, collision_mask = 2, margin = 0.1)
      └─ Camera3D (current = true, fov = 75, near = 0.05)
```

Behavior:
- `add_look(delta)` rota el yaw del rig con `-delta.x * mouse_sensitivity` y el pitch del `PitchPivot` con `-delta.y * mouse_sensitivity`, clampeado a `±deg_to_rad(pitch_limit_deg)`.
- `get_yaw()` devuelve `rotation.y`.
- `set_mode(new_mode)` aplica `spring_arm.spring_length = 0.0` en primera persona o `third_person_distance` en tercera. Emite `mode_changed` solo cuando el modo cambia; si se llama con el mismo modo, solo reaplica la longitud.
- `toggle_mode()` alterna entre los dos modos.
- `_ready()` llama a `_apply_mode()` para que la escena arranque en primera persona aunque el valor por defecto del `SpringArm3D` sea otro.
- La `Camera3D` es hija directa del `SpringArm3D`, así que el spring arm usa la forma del near-plane de la cámara. El `collision_mask = 2` ve el mundo pero no al jugador (capa 1).

- [ ] **Step 1: Write the failing tests**

`tests/unit/test_player_camera_rig.gd`:

```gdscript
extends GutTest

const CameraRigScene := preload("res://game/player/player_camera_rig.tscn")


func _spawn_rig() -> PlayerCameraRig:
	var rig: PlayerCameraRig = CameraRigScene.instantiate()
	add_child_autofree(rig)
	return rig


func _add_wall(position: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.2)
	shape.shape = box
	body.add_child(shape)
	body.position = position
	add_child_autofree(body)


func test_starts_in_first_person() -> void:
	var rig := _spawn_rig()
	assert_eq(rig.mode, PlayerCameraRig.Mode.FIRST_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 0.0, 0.001)


func test_toggle_switches_to_third_person() -> void:
	var rig := _spawn_rig()
	watch_signals(rig)
	rig.toggle_mode()
	assert_eq(rig.mode, PlayerCameraRig.Mode.THIRD_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 3.0, 0.001)
	assert_signal_emitted_with_parameters(rig, "mode_changed", [PlayerCameraRig.Mode.THIRD_PERSON])


func test_toggle_returns_to_first_person() -> void:
	var rig := _spawn_rig()
	rig.toggle_mode()
	rig.toggle_mode()
	assert_eq(rig.mode, PlayerCameraRig.Mode.FIRST_PERSON)
	assert_almost_eq(rig.spring_arm.spring_length, 0.0, 0.001)


func test_add_look_rotates_yaw() -> void:
	var rig := _spawn_rig()
	rig.add_look(Vector2(100.0, 0.0))
	assert_almost_eq(rig.get_yaw(), -100.0 * rig.mouse_sensitivity, 0.001)


func test_add_look_clamps_pitch() -> void:
	var rig := _spawn_rig()
	var limit := deg_to_rad(rig.pitch_limit_deg)
	rig.add_look(Vector2(0.0, -100000.0))
	assert_almost_eq(rig.pitch_pivot.rotation.x, limit, 0.001)
	rig.add_look(Vector2(0.0, 100000.0))
	assert_almost_eq(rig.pitch_pivot.rotation.x, -limit, 0.001)


func test_toggle_preserves_yaw_and_pitch() -> void:
	var rig := _spawn_rig()
	rig.add_look(Vector2(40.0, -30.0))
	var yaw := rig.get_yaw()
	var pitch := rig.pitch_pivot.rotation.x
	rig.toggle_mode()
	assert_almost_eq(rig.get_yaw(), yaw, 0.001)
	assert_almost_eq(rig.pitch_pivot.rotation.x, pitch, 0.001)


func test_spring_arm_shortens_against_wall() -> void:
	var rig := _spawn_rig()
	_add_wall(Vector3(0.0, 0.0, 2.0))
	rig.set_mode(PlayerCameraRig.Mode.THIRD_PERSON)
	await wait_physics_frames(2)
	assert_lt(rig.spring_arm.get_hit_length(), 2.5)
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `./tools/test.sh -gtest=res://tests/unit/test_player_camera_rig.gd`

Expected: FAIL because `player_camera_rig.tscn` and `PlayerCameraRig` do not exist yet.

- [ ] **Step 3: Implement the camera rig**

Write `game/player/player_camera_rig.gd` with the exact API and behavior from the Interfaces block. Create `game/player/player_camera_rig.tscn` with the node tree and properties above. Use tabs and typed GDScript.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `./tools/test.sh -gtest=res://tests/unit/test_player_camera_rig.gd`

Expected: all camera-rig tests pass, including the spring-arm collision test.

- [ ] **Step 5: Format, lint and commit**

Run: `./.venv/bin/gdformat game tests`
Run: `./tools/check.sh`
Expected: clean and all tests pass.

```bash
git add game/player/player_camera_rig.gd game/player/player_camera_rig.tscn tests/unit/test_player_camera_rig.gd
git commit -m "feat(player): add first and third person camera rig"
```

---

### Task 4: Player movement, jumping and step-up

**Files:**
- Create: `game/player/player_motion.gd`
- Create: `game/player/player_controller.gd`
- Create: `game/player/player.tscn`
- Create: `tests/unit/test_player_motion.gd`
- Create: `tests/integration/test_player_scene.gd`

**Interfaces:**
- Consumes: Task 1's harness, Task 3's `PlayerCameraRig` and `player_camera_rig.tscn`.
- Produces: `class_name PlayerMotion extends RefCounted` with static methods:
  - `static func direction_from_input(input: Vector2, yaw: float) -> Vector3`
  - `static func horizontal_velocity(direction: Vector3, speed: float) -> Vector3`
  - `static func apply_gravity(current_vertical_speed: float, gravity: float, delta: float) -> float`
  - `static func is_jump_allowed(on_floor: bool, just_pressed: bool) -> bool`
- Produces: `class_name PlayerController extends CharacterBody3D` with exports:
  - `walk_speed = 4.0`, `run_speed = 7.0`, `jump_velocity = 4.5`, `gravity = 9.8`
  - `step_height = 0.25`, `step_forward = 0.4`
  - `@onready var camera_rig: PlayerCameraRig = $CameraRig`
  - `@onready var body_mesh: MeshInstance3D = $BodyMesh`
- Produces: `game/player/player.tscn` with the node tree below.

Scene tree `game/player/player.tscn`:

```text
Player (CharacterBody3D, player_controller.gd)
├─ CollisionShape3D (CapsuleShape3D radius 0.35, height 1.8, position 0,0.9,0)
├─ BodyMesh (MeshInstance3D, CapsuleMesh radius 0.35, height 1.8, position 0,0.9,0)
└─ CameraRig (instance of player_camera_rig.tscn, position 0,1.6,0)
```

Root properties in `player.tscn`: `collision_layer = 1`, `collision_mask = 2`, `floor_max_angle = 0.802851` (radians, 46°), `floor_snap_length = 0.3`.

Behavior:
- `_ready()` captura el ratón solo si `DisplayServer.get_name() != "headless"`, conecta `camera_rig.mode_changed` a `_on_camera_mode_changed` y aplica la visibilidad inicial del mesh (oculto en primera persona, visible en tercera).
- `_unhandled_input(event)`:
  - Si es `InputEventMouseButton` pulsado y el ratón no está capturado, lo captura y retorna.
  - Si es `InputEventMouseMotion` y el ratón está capturado, llama a `camera_rig.add_look(event.screen_relative)`.
  - Si `event.is_action_pressed("toggle_camera")`, llama a `camera_rig.toggle_mode()`.
  - Si `event.is_action_pressed("pause")`, alterna entre `MOUSE_MODE_CAPTURED` y `MOUSE_MODE_VISIBLE`.
- `_physics_process(delta)`:
  - Lee `Input.get_vector("move_left", "move_right", "move_forward", "move_back")`.
  - Calcula `direction := PlayerMotion.direction_from_input(input, camera_rig.get_yaw())`.
  - Usa `run_speed` si `Input.is_action_pressed("run")`, si no `walk_speed`.
  - Aplica `velocity.x` y `velocity.z` con `PlayerMotion.horizontal_velocity`.
  - Aplica gravedad con `PlayerMotion.apply_gravity`.
  - Si `PlayerMotion.is_jump_allowed(is_on_floor(), Input.is_action_just_pressed("jump"))`, pone `velocity.y = jump_velocity`.
  - Llama a `move_and_slide()`.
  - Si `is_on_floor() and is_on_wall()`, llama a `_try_step_up(direction * speed * delta)`.
- `_try_step_up(motion)` usa el algoritmo validado en el spike:

```gdscript
func _try_step_up(motion: Vector3) -> bool:
	if motion.length_squared() < 0.0001:
		return false
	var start := global_transform
	var direction := Vector3(motion.x, 0.0, motion.z).normalized()
	var forward := direction * (motion.length() + step_forward)
	global_position.y += step_height
	if move_and_collide(forward, true) != null:
		global_transform = start
		return false
	global_position += forward
	var from := global_position + Vector3.UP * 0.05
	var to := global_position - Vector3.UP * (step_height + 0.05)
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_transform = start
		return false
	global_position = hit.position
	return true
```

La longitud `step_forward` es una aproximación de graybox para que el centro de la cápsula quede sobre el escalón; se suavizará cuando exista animación de personaje.

- [ ] **Step 1: Write the failing motion tests**

`tests/unit/test_player_motion.gd`:

```gdscript
extends GutTest


func test_forward_at_zero_yaw() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(0.0, -1.0), 0.0)
	assert_almost_eq(direction.x, 0.0, 0.001)
	assert_almost_eq(direction.y, 0.0, 0.001)
	assert_almost_eq(direction.z, -1.0, 0.001)


func test_right_at_zero_yaw() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(1.0, 0.0), 0.0)
	assert_almost_eq(direction.x, 1.0, 0.001)
	assert_almost_eq(direction.z, 0.0, 0.001)


func test_forward_at_quarter_turn() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(0.0, -1.0), PI / 2.0)
	assert_almost_eq(direction.x, -1.0, 0.001)
	assert_almost_eq(direction.z, 0.0, 0.001)


func test_diagonal_is_normalized() -> void:
	var direction := PlayerMotion.direction_from_input(Vector2(1.0, -1.0), 0.0)
	assert_almost_eq(direction.length(), 1.0, 0.001)
	assert_almost_eq(direction.x, 0.7071, 0.001)
	assert_almost_eq(direction.z, -0.7071, 0.001)


func test_zero_input_returns_zero() -> void:
	assert_eq(PlayerMotion.direction_from_input(Vector2.ZERO, 0.0), Vector3.ZERO)


func test_horizontal_velocity_scales_by_speed() -> void:
	var velocity := PlayerMotion.horizontal_velocity(Vector3(0.0, 0.0, -1.0), 4.0)
	assert_eq(velocity, Vector3(0.0, 0.0, -4.0))


func test_gravity_accumulates() -> void:
	assert_almost_eq(PlayerMotion.apply_gravity(0.0, 9.8, 0.5), -4.9, 0.001)


func test_jump_allowed_only_on_floor_and_just_pressed() -> void:
	assert_true(PlayerMotion.is_jump_allowed(true, true))
	assert_false(PlayerMotion.is_jump_allowed(true, false))
	assert_false(PlayerMotion.is_jump_allowed(false, true))
	assert_false(PlayerMotion.is_jump_allowed(false, false))
```

- [ ] **Step 2: Run the motion tests to verify they fail**

Run: `./tools/test.sh -gtest=res://tests/unit/test_player_motion.gd`

Expected: FAIL because `PlayerMotion` does not exist yet.

- [ ] **Step 3: Implement `PlayerMotion`**

Write `game/player/player_motion.gd` with the four static methods. Use `Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw).normalized()` for the direction, `Vector3(direction.x * speed, 0.0, direction.z * speed)` for horizontal velocity, `current_vertical_speed - gravity * delta` for gravity, and `on_floor and just_pressed` for the jump gate.

- [ ] **Step 4: Run the motion tests to verify they pass**

Run: `./tools/test.sh -gtest=res://tests/unit/test_player_motion.gd`

Expected: all motion tests pass.

- [ ] **Step 5: Write the failing player integration tests**

`tests/integration/test_player_scene.gd`:

```gdscript
extends GutTest

const PlayerScene := preload("res://game/player/player.tscn")


func before_each() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")


func after_each() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")


func _add_box(size: Vector3, position: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = position
	add_child_autofree(body)


func _spawn_player(position: Vector3) -> PlayerController:
	var player: PlayerController = PlayerScene.instantiate()
	player.position = position
	add_child_autofree(player)
	return player


func test_player_lands_on_floor() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var player := _spawn_player(Vector3(0.0, 1.5, 0.0))
	await wait_physics_frames(60)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_player_climbs_low_step() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	_add_box(Vector3(20.0, 0.2, 10.0), Vector3(0.0, 0.1, -4.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 2.0))
	Input.action_press("move_forward")
	await wait_physics_frames(60)
	Input.action_release("move_forward")
	assert_almost_eq(player.global_position.y, 0.2, 0.05)
	assert_lt(player.global_position.z, 1.0)


func test_player_does_not_climb_tall_step() -> void:
	_add_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	_add_box(Vector3(20.0, 0.5, 10.0), Vector3(0.0, 0.25, -4.0))
	var player := _spawn_player(Vector3(0.0, 0.05, 2.0))
	Input.action_press("move_forward")
	await wait_physics_frames(60)
	Input.action_release("move_forward")
	assert_lt(player.global_position.y, 0.1)
	assert_gt(player.global_position.z, 0.9)
```

- [ ] **Step 6: Run the integration tests to verify they fail**

Run: `./tools/test.sh -gtest=res://tests/integration/test_player_scene.gd`

Expected: FAIL because `player.tscn` and `PlayerController` do not exist yet.

- [ ] **Step 7: Implement the player controller and scene**

Write `game/player/player_controller.gd` with the exact behavior from the Interfaces block, including `_try_step_up`. Create `game/player/player.tscn` with the node tree and properties above. Use a gray `StandardMaterial3D` for the body mesh; no textures.

- [ ] **Step 8: Run the integration tests to verify they pass**

Run: `./tools/test.sh -gtest=res://tests/integration/test_player_scene.gd`

Expected: all three integration tests pass. If `test_player_climbs_low_step` fails by a small margin, inspect `step_height`/`step_forward` and the geometry before changing values; report the failure instead of loosening the assertion silently.

- [ ] **Step 9: Run the full suite and commit**

Run: `./.venv/bin/gdformat game tests`
Run: `./tools/check.sh`
Expected: clean and all tests pass.

```bash
git add game/player/player_motion.gd game/player/player_controller.gd game/player/player.tscn tests/unit/test_player_motion.gd tests/integration/test_player_scene.gd
git commit -m "feat(player): add movement, jumping and step-up"
```

---

### Task 5: Graybox room and playable main scene

**Files:**
- Create: `game/levels/graybox_room.tscn`
- Replace: `game/main.tscn`
- Modify: `README.md`

**Interfaces:**
- Consumes: Task 2's `GameClock` script, Task 4's `player.tscn`.
- Produces: `game/levels/graybox_room.tscn` (geometry only), `game/main.tscn` (world + player + clock + environment), and README run/test instructions.

Graybox geometry, all `CSGBox3D` with `use_collision = true`, `collision_layer = 2`, `collision_mask = 0`, shared gray `StandardMaterial3D`:

| Node | Size (x, y, z) | Position (x, y, z) |
|---|---|---|
| Floor | 24, 1, 24 | 0, -0.5, 0 |
| WallNorth | 24, 4, 0.5 | 0, 2, -12 |
| WallSouth | 24, 4, 0.5 | 0, 2, 12 |
| WallEast | 0.5, 4, 24 | 12, 2, 0 |
| WallWest | 0.5, 4, 24 | -12, 2, 0 |
| Step1 | 4, 0.2, 1 | 0, 0.1, 3 |
| Step2 | 4, 0.4, 1 | 0, 0.2, 2 |
| Step3 | 4, 0.6, 1 | 0, 0.3, 1 |
| Platform | 4, 0.8, 4 | 0, 0.4, -1 |
| PillarEast | 1, 4, 1 | 6, 2, 2 |
| PillarWest | 1, 4, 1 | -6, 2, 2 |
| CrateLow | 1, 1, 1 | 5, 0.5, 6 |
| CrateHigh | 1, 1, 1 | 5, 1.5, 6 |

La escalera sube 0,2 m por escalón hasta una plataforma de 0,8 m; cada contrahuella queda por debajo de `step_height = 0.25`. El jugador arranca en `(0, 0.1, 8)` mirando hacia `-Z`, con la escalera delante.

`game/main.tscn` node tree:

```text
Main (Node3D)
├─ WorldEnvironment (Environment with ProceduralSkyMaterial; ambient_light_source = Sky, ambient_light_energy = 0.6)
├─ DirectionalLight3D (rotation = Vector3(-0.785398, -0.523599, 0), shadow_enabled = true)
├─ GrayboxRoom (instance of graybox_room.tscn)
├─ Player (instance of player.tscn, position 0,0.1,8)
└─ Clock (Node, game_clock.gd)
```

The player's `Camera3D` is the current camera. No extra camera in the main scene.

README updates:
- Status: “Base jugable en construcción. Primer corte: movimiento y cámara en sala graybox.”
- “Cómo correr”: `./tools/bootstrap.sh`, `./tools/test.sh`, `./tools/check.sh`, and how to open the project in the Godot 4.8 editor (Linux: `./.tools/godot/godot --path . --editor`; Windows: open the folder with the Godot 4.8 editor).
- Controls: WASD, Shift, Space, V, Esc/click for mouse capture.
- Note that the Linux binary in `.tools/` is for headless tests; the Windows editor is the one used for manual playtesting.

- [ ] **Step 1: Create `game/levels/graybox_room.tscn`**

Build the floor, four walls, three steps, platform, two pillars and two crates from the table. Use one shared gray `StandardMaterial3D` (`albedo_color = Color(0.45, 0.45, 0.45)`, `roughness = 0.9`). Verify the scene loads headless with no errors.

- [ ] **Step 2: Replace `game/main.tscn`**

Add the world environment, directional light, graybox room instance, player instance at `(0, 0.1, 8)`, and the `Clock` node with `game_clock.gd`. Keep the main scene's root as `Node3D`.

- [ ] **Step 3: Run the headless boot**

Run: `./.tools/godot/godot --headless --path . --quit-after 120`

Expected: exit 0 with no `SCRIPT ERROR`. The headless run is a smoke test; it does not validate the feel.

- [ ] **Step 4: Update `README.md`**

Add the status, commands, controls and the note about Linux headless vs. Windows editor. Keep the existing links to intent, capability map, spec and ADRs.

- [ ] **Step 5: Run the full check and commit**

Run: `./tools/check.sh`
Expected: clean and all tests pass.

```bash
git add game/levels/graybox_room.tscn game/main.tscn README.md
git commit -m "feat(level): add graybox room and playable main scene"
```

---

### Task 6: Final verification and playtest gate

**Files:**
- Create: `docs/playtests/2026-12-11-graybox-movement.md`

**Interfaces:**
- Consumes: all previous tasks.
- Produces: a written manual playtest checklist and a verified, clean branch ready for the next plan.

- [ ] **Step 1: Run the full automated check**

Run: `./tools/check.sh`

Expected: `gdformat` reports 0 changes, `gdlint` reports no problems, and GUT reports all tests passing with exit 0.

- [ ] **Step 2: Run the headless boot one more time**

Run: `./.tools/godot/godot --headless --path . --quit-after 120`

Expected: exit 0 with no `SCRIPT ERROR`.

- [ ] **Step 3: Create the playtest checklist**

`docs/playtests/2026-12-11-graybox-movement.md`:

```markdown
# Playtest — Graybox movement (2026-12-11)

- **Build:** <commit hash>
- **Tester:** <name>
- **Godot:** 4.8 stable, Forward+
- **Duración:** <minutos>

## Qué se probó

- Movimiento con WASD, carrera con Shift y salto con Space.
- Escalera de tres escalones y plataforma de 0,8 m.
- Cámara en primera y tercera persona con V.
- Cámara en tercera persona contra paredes y pilares.
- Captura y liberación del ratón con Esc/clic.

## Checklist

- [ ] El jugador aparece en la sala y no atraviesa el suelo.
- [ ] WASD mueve en la dirección de la cámara.
- [ ] Shift corre y se nota la diferencia.
- [ ] Space salta; mantenerlo pulsado no produce saltos repetidos.
- [ ] La escalera se sube sin atravesar geometría ni teletransportarse.
- [ ] La plataforma de 0,8 m se alcanza caminando.
- [ ] V alterna primera/tercera persona sin perder la dirección de la mirada.
- [ ] En tercera persona, la cámara se acerca en vez de atravesar una pared.
- [ ] Esc libera el ratón; hacer clic lo recaptura.
- [ ] El movimiento se siente estable a 60 FPS (o al menos 30 FPS).

## Resultado

- **Funcionó:**
- **Confundió:**
- **Rompió:**
- **Se corta / se cambia:**
- **Nota de feel (1–5):**
```

- [ ] **Step 4: Commit the checklist**

```bash
git add docs/playtests/2026-12-11-graybox-movement.md
git commit -m "docs: add graybox movement playtest checklist"
```

- [ ] **Step 5: Manual playtest (user)**

Abrir el proyecto en Godot 4.8 en Windows, ejecutar la escena principal y completar el checklist. No avanzar al siguiente módulo (stats/combate/zombies) hasta tener esta nota de playtest.

Expected: el usuario confirma que el movimiento y la cámara se sienten utilizables, o deja una lista concreta de ajustes. Si algo del checklist falla, se corrige en este plan antes de cerrarlo.

---

## Self-Review Notes

- **Cobertura del spec en este corte:** entorno (Task 1), `core-runtime`/reloj (Task 2), `player-controller`/cámara 1ª-3ª/escalones (Tasks 3–4), sala graybox (Task 5), tests y playtest (Tasks 1–6). El resto del MVP queda explícitamente fuera y se planifica después.
- **Dependencias:** Task 2 es independiente; Task 3 no depende de Task 4; Task 4 consume Task 3; Task 5 consume Tasks 2 y 4; Task 6 consume todo.
- **Contratos:** `PlayerCameraRig.add_look(Vector2)`, `get_yaw()`, `set_mode(Mode)`, `toggle_mode()`; `PlayerMotion.direction_from_input(Vector2, float)`, `horizontal_velocity(Vector3, float)`, `apply_gravity(float, float, float)`, `is_jump_allowed(bool, bool)`; `GameClock.tick(float)`, `set_time(float)`, `reset()`, `get_time_string()`. Los nombres se usan igual en tests y en las tareas posteriores.
- **Review Focus:** las cinco líneas tienen un test concreto en la tarea que posee el código.
