# Spec: Zombar — MVP (V0.1)

- **Estado:** propuesto (pendiente de aprobación final)
- **Fecha:** 2026-12-10
- **Capability map:** [`capability-map.md`](capability-map.md)
- **Intent:** [`../docs/intent/zombar.md`](../docs/intent/zombar.md)
- **ADR de terreno/destrucción:** [`../docs/decisions/0001-terrain-and-destruction.md`](../docs/decisions/0001-terrain-and-destruction.md)

## Objetivo

Construir una build jugable para un par de amigos que valide el bucle central: **moverse por una casa en 3D, interactuar con su entorno, combatir una horda con melee y sobrevivir una noche**. No es una demo pública ni el juego completo: es el primer corte vertical que demuestra que la fantasía funciona.

El jugador debe poder:

- Alternar cámara en primera y tercera persona (primera por defecto).
- Moverse, correr, saltar y subir escaleras.
- Abrir/cerrar puertas y ventanas, y abrir/cerrar cortinas.
- Cerrar cortinas para bloquear la línea de visión de los zombies (stealth mínimo).
- Barricar una ventana con tablones.
- Bajar del segundo piso con una soga.
- Golpear y empujar zombies con un arma melee.
- Recibir daño, morir y ver su salud/stamina.
- Ver el paso del tiempo con un reloj y sobrevivir una noche.
- Romper un prop destructible (por ejemplo, una puerta o una caja) para validar el pipeline de destrucción.
- Oír SFX placeholder de golpes, zombies y pasos.

## Decisiones fijadas

- Nombre: **Zombar**.
- Cámara: primera persona por defecto; alternable a tercera.
- Cortinas: mecánica de stealth; el MVP implementa línea de visión simple.
- Destrucción: híbrido. MVP con prop pre-fracturado; V1 con terreno voxel y edificios modulares destructibles (ver ADR-001).
- Mundo: mapa pequeño hecho a mano en el MVP; V1 con chunks + gramática de pueblos y biomas/climas.
- Arte: CC0 + arte propio; graybox permitido en el MVP.
- Idioma: inglés primero, español después; i18n desde el inicio.
- Motor: Godot 4.7.2 estable, GDScript, Forward+.
- Orden: MVP-0 "La horda" → MVP-1 "La casa".

## Hitos

- **MVP-0 — "La horda" (gate interno):** sala graybox, movimiento + cámara, bate, empuje, 8–10 zombies, salud/stamina. Valida el feel antes de invertir en la casa.
- **MVP-1 — "La casa" (build para amigos):** el alcance de este spec.

Horizonte orientativo, revisable tras MVP-0: MVP-0 ~2–3 meses; MVP-1 ~4–6 meses adicionales a 10 h/semana. Si el combate no convence en MVP-0, se itera ahí; no se avanza a la casa.

## Stack técnico

- **Motor:** Godot 4.7.2 estable (18 ago 2026). Godot 4.8 todavía está en RC/beta a dic 2026; no se usa para el MVP.
- **Lenguaje:** GDScript tipado. No C# en el MVP: prima la iteración y el ecosistema.
- **Render:** Forward+ (desktop). Objetivo 60 FPS en PC de gama media; mínimo aceptable 30 FPS.
- **Plataforma:** Windows desktop; build privada para amigos. itch.io más adelante.
- **Arte:** low-poly/semi-estilizado. El MVP permite graybox y assets CC0/placeholder; el arte final no bloquea el MVP.
- **Audio:** SFX placeholder; música no es requisito.
- **Localización:** sistema de traducciones de Godot (`.csv`/`.po`), inglés primero; español y otros idiomas después sin tocar código.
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
godot --headless --export-release "Windows Desktop" build/windows/zombar.exe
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
  zombies/         → IA, hordas, percepción/stealth, salud de zombies
  destruction/     → props destructibles
  ui/              → HUD, prompts, reloj, menús
  levels/          → mapa del MVP (casa + patio)
assets/            → arte, audio y materiales
resources/         → Resources personalizados (.tres)
localization/      → archivos de traducción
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
- Todo texto visible usa `tr()`; no se hardcodean strings de UI.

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

- **GUT** para lógica pura: daño, salud, stamina, estados de puertas/ventanas, línea de visión, condiciones de victoria.
- **Tests de integración de escena** solo para flujos críticos: golpear un zombie, barricar una ventana, entrar por ventana, cortina bloqueando visión.
- **Playtest manual** con checklist: melee, empuje, horda, cámara 1ª/3ª, legibilidad nocturna, stealth con cortinas.
- Sin porcentaje de cobertura obligatorio; la lógica de gameplay testeable debe tener tests y ningún test roto se silencia.
- Cada playtest con amigos deja notas en `docs/playtests/YYYY-MM-DD.md`: qué se probó, qué funcionó, qué confundió, qué se corta.

## Límites

- **Siempre:** correr tests antes de commitear; actualizar el spec si cambia una decisión; elegir el siguiente módulo según el mapa; jugar el build antes de declarar un módulo terminado.
- **Preguntar primero:** añadir un addon/dependencia; cambiar la versión de Godot o el renderer; cambiar el alcance del MVP; tocar `addons/` a mano; publicar una build.
- **Nunca:** commitear secretos o credenciales; borrar o desactivar tests para llegar a verde; usar assets con licencia incompatible; hardcodear texto visible; editar addons de terceros sin registrar el cambio; construir features fuera del spec sin aparcarlas en "Fuera de alcance".

## Criterios de éxito

El MVP está terminado cuando un amigo puede, sin ayuda del desarrollador:

1. Abrir la build en Windows y empezar a jugar.
2. Moverse, correr, saltar y subir escaleras sin atravesar geometría.
3. Alternar entre primera y tercera persona.
4. Abrir/cerrar una puerta, una ventana y sus cortinas.
5. Cerrar las cortinas y comprobar que un zombie deja de verte por la ventana.
6. Barricar una ventana y comprobar que los zombies no la atraviesan con facilidad.
7. Bajar del segundo piso con la soga.
8. Golpear, empujar y matar zombies; recibir daño y morir.
9. Ver salud, stamina y reloj en el HUD.
10. Sobrevivir una noche (o morir intentándolo) en una partida de 5–10 minutos.
11. Romper un prop destructible y ver que se fragmenta.
12. Dar feedback concreto sobre el feel del combate y la tensión de la horda.

Y cuando el desarrollador pueda decir: "quiero volver a jugar una noche más".

## Fuera de alcance (diferido)

- Terreno voxel, deformación del terreno y mundo procedural infinito → V1. El MVP usa un mapa pequeño hecho a mano. Ver ADR-001.
- Destrucción estructural de edificios → V1. El MVP solo rompe un prop pre-fracturado.
- Hambre, sed, temperatura y sueño → V1. El MVP solo tiene salud y stamina.
- Inventario, loot y armas a distancia → V1/futuro. El MVP empieza con el bate y tablones para la barricada.
- Construcción de base más allá de barricadas → V1.
- Guardado/carga → V1.
- Stealth completo (ruido, luz, memoria) → V1. El MVP solo tiene línea de visión y cortinas.
- Localización a español/otros idiomas → post-MVP. El MVP sale en inglés con la arquitectura i18n lista.
- Multijugador, Steam, fotorrealismo → fuera de la visión actual.
- Narrativa, NPCs, vehículos, mods → futuro.

## Preguntas abiertas

1. **Spike de terreno voxel (V1).** ¿Voxel Tools 1.7 en GDExtension (Godot 4.5+) o edición Module con build propio? Métricas a medir: tamaño de chunk, FPS, tiempo de meshing, memoria, colisión y navegación. Fallback: Terrain3D (heightmap, sin túneles).
2. **Gramática de pueblos y biomas (V1).** ¿Tamaño de bloques, kits de edificios y lista de climas? ¿Cómo se combinan frío/soleado con la generación?
3. **Profundidad del stealth (V1).** ¿Solo línea de visión o también ruido, luz y memoria de los zombies?
4. **Pipeline de arte.** ¿Blender para props/edificios, Mixamo para animaciones, o arte propio? ¿Quién modela y anima?
5. **Nombre y marca.** ¿Zombar está disponible en itch.io, dominio y búsqueda de trademarks? Conviene comprobarlo antes de anunciar.
6. **Publicación.** ¿Build gratuita en itch.io, demo, o page privada para amigos? Se decide cerca del MVP-1.
