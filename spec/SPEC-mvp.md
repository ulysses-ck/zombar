# Spec: Zombie Survival 3D — MVP (V0.1)

**Estado:** propuesto (pendiente de aprobación)  
**Fecha:** 2026-12-10  
**Capability map:** [`capability-map.md`](capability-map.md)  
**Intent:** [`../docs/intent/survival-zombies-3d.md`](../docs/intent/survival-zombies-3d.md)

## Objetivo

Construir una build jugable para un par de amigos que valide el bucle central: **moverse por una casa en 3D, interactuar con su entorno, combatir una horda con melee y sobrevivir una noche**. No es una demo pública ni el juego completo: es el primer corte vertical que demuestra que la fantasía funciona.

El jugador debe poder:

- Alternar cámara en primera y tercera persona.
- Moverse, correr, saltar y subir escaleras.
- Abrir/cerrar puertas y ventanas, y abrir/cerrar cortinas.
- Barricar una ventana con tablones.
- Bajar del segundo piso con una soga.
- Golpear y empujar zombies con un arma melee.
- Recibir daño, morir y ver su salud/stamina.
- Ver el paso del tiempo con un reloj y sobrevivir una noche.
- Romper un prop destructible (por ejemplo, una puerta o una caja) para validar el pipeline de destrucción.
- Oír SFX placeholder de golpes, zombies y pasos.

## Hitos

- **MVP-0 — "La horda" (gate interno):** sala graybox, movimiento + cámara, bate, empuje, 8–10 zombies, salud/stamina. Valida el feel antes de invertir en la casa.
- **MVP-1 — "La casa" (build para amigos):** el alcance de este spec.

Horizonte orientativo, revisable tras MVP-0: MVP-0 ~2–3 meses; MVP-1 ~4–6 meses adicionales a 10 h/semana. Si el combate no convence en MVP-0, se itera ahí; no se avanza a la casa.

## Stack técnico

- **Motor:** Godot 4.x (versión exacta a fijar en la fase de entorno).
- **Lenguaje:** GDScript tipado. No C# en el MVP: prima la iteración y el ecosistema.
- **Render:** Forward+ (desktop). Objetivo 60 FPS en PC de gama media; mínimo aceptable 30 FPS.
- **Plataforma:** Windows desktop; build privada para amigos. itch.io más adelante.
- **Arte:** low-poly/semi-estilizado. El MVP permite graybox y assets CC0/placeholder; el arte final no bloquea el MVP.
- **Audio:** SFX placeholder; música no es requisito.
- **Tests:** GUT (Godot Unit Test) para lógica; playtest manual para el feel.
- **Control de versiones:** Git. Remoto GitHub más adelante.

## Comandos

> El proyecto Godot todavía no existe; estos son los comandos objetivo una vez creado el entorno. Se validan y ajustan en la fase de entorno.

```bash
# Abrir el editor
godot --path . --editor

# Correr el juego
godot --path .

# Tests (GUT, headless)
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit

# Formatear y lintear GDScript (requiere gdtoolkit)
gdformat .
gdlint .

# Exportar build de Windows (cuando exista el preset)
godot --headless --export-release "Windows Desktop" build/windows/zombie-survival-3d.exe
```

## Estructura del proyecto

```
project.godot      → configuración del proyecto Godot
game/
  core/            → arranque, estado de partida, reloj, eventos de daño
  player/          → escena y controlador del jugador, cámara 1ª/3ª persona
  survival/        → salud, stamina y futuras stats
  interaction/     → puertas, ventanas, cortinas, barricadas, soga
  combat/          → melee, daño, empujones
  zombies/         → IA, hordas, salud de zombies
  destruction/     → props destructibles
  ui/              → HUD, prompts, reloj, menús
  levels/          → mapa del MVP (casa + patio)
assets/            → arte, audio y materiales
resources/         → Resources personalizados (.tres)
tests/             → tests de GUT
docs/              → intent, decisiones y notas de playtest
spec/              → capability map y specs
```

Convención: cada carpeta de feature contiene sus escenas y scripts juntos; los recursos compartidos van en `resources/`.

## Estilo de código

- GDScript tipado siempre que sea posible.
- Indentación con tabs (estilo oficial de Godot).
- `snake_case` para archivos, funciones y variables; `PascalCase` para clases y nodos; `CONSTANT_CASE` para constantes.
- Composición y señales antes que herencia profunda.
- Nada de lógica de gameplay en `_process` si puede ir en `_physics_process` o en un sistema dedicado.
- Evitar rutas largas tipo `get_node("../../..")`; usar señales o exports.

Ejemplo:

```gdscript
class_name PlayerController
extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var gravity: float = 9.8

@onready var camera_rig: Node3D = $CameraRig

func _physics_process(delta: float) -> void:
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
    var speed := run_speed if Input.is_action_pressed("run") else walk_speed
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    velocity.y -= gravity * delta
    move_and_slide()
```

## Estrategia de pruebas

- **GUT** para lógica pura: daño, salud, stamina, estados de puertas/ventanas, condiciones de victoria.
- **Tests de integración de escena** solo para flujos críticos: golpear un zombie, barricar una ventana, entrar por ventana.
- **Playtest manual** con checklist: melee, empuje, horda, cámara 1ª/3ª, legibilidad nocturna.
- Sin porcentaje de cobertura obligatorio; la lógica de gameplay testeable debe tener tests y ningún test roto se silencia.
- Cada playtest con amigos deja notas en `docs/playtests/YYYY-MM-DD.md`: qué se probó, qué funcionó, qué confundió, qué se corta.

## Límites

- **Siempre:** correr tests antes de commitear; actualizar el spec si cambia una decisión; elegir el siguiente módulo según el mapa; jugar el build antes de declarar un módulo terminado.
- **Preguntar primero:** añadir un addon/dependencia; cambiar la versión de Godot o el renderer; cambiar el alcance del MVP; tocar `addons/` a mano; publicar una build.
- **Nunca:** commitear secretos o credenciales; borrar o desactivar tests para llegar a verde; usar assets con licencia incompatible; editar addons de terceros sin registrar el cambio; construir features fuera del spec sin aparcarlas en "Fuera de alcance".

## Criterios de éxito

El MVP está terminado cuando un amigo puede, sin ayuda del desarrollador:

1. Abrir la build en Windows y empezar a jugar.
2. Moverse, correr, saltar y subir escaleras sin atravesar geometría.
3. Alternar entre primera y tercera persona.
4. Abrir/cerrar una puerta, una ventana y sus cortinas.
5. Barricar una ventana y comprobar que los zombies no la atraviesan con facilidad.
6. Bajar del segundo piso con la soga.
7. Golpear, empujar y matar zombies; recibir daño y morir.
8. Ver salud, stamina y reloj en el HUD.
9. Sobrevivir una noche (o morir intentándolo) en una partida de 5–10 minutos.
10. Romper un prop destructible y ver que se fragmenta.
11. Dar feedback concreto sobre el feel del combate y la tensión de la horda.

Y cuando el desarrollador pueda decir: "quiero volver a jugar una noche más".

## Fuera de alcance (diferido)

- Mundo procedural infinito → V1. El MVP usa un mapa pequeño hecho a mano.
- Deformación del terreno y destrucción estructural completa → V1. El MVP solo rompe un prop pre-fracturado.
- Hambre, sed, temperatura y sueño → V1. El MVP solo tiene salud y stamina.
- Inventario, loot y armas a distancia → V1/futuro. El MVP empieza con el bate y tablones para la barricada.
- Construcción de base más allá de barricadas → V1.
- Guardado/carga → V1.
- Multijugador, Steam, fotorrealismo → fuera de la visión actual.
- Narrativa, NPCs, vehículos, mods → futuro.

## Preguntas abiertas

1. **Nombre del proyecto.** ¿Título provisional o nombre definitivo?
2. **Cámara principal para tunear el melee.** ¿Primera o tercera persona como predeterminada?
3. **Cortinas.** En el MVP son visuales (abrir/cerrar, bloquean la vista) sin stealth. ¿En V1 deben ocultarte de los zombies?
4. **Destrucción.** ¿Props pre-fracturados, fractura por mesh, voxels o CSG a largo plazo? El MVP solo valida props; la tecnología se decide en un spike de V1.
5. **Procgen.** ¿Chunks de altura + gramática de pueblos, o mapas por biomas? Decidir en V1.
6. **Arte.** ¿Assets CC0/comprados, Mixamo para animaciones, o arte propio? ¿Quién hace los modelos?
7. **Idioma del juego.** ¿Textos en español, inglés o ambos?
8. **Versión de Godot y renderer.** ¿Última estable 4.x? ¿Forward+ o Compatibility? Se fija en la fase de entorno.
9. **Alcance real del MVP.** Este spec propone MVP-0 antes de la casa interactiva. ¿Confirmas ese orden?
