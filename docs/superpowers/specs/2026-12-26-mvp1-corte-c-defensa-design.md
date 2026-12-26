# Diseño — MVP-1, corte C: Defensa (barricadas y prop pre-fracturado)

- **Estado:** aprobado
- **Fecha:** 2026-12-26
- **Aprobado:** 2026-12-26
- **Aprobación de enfoques:** el desarrollador eligió A en las cinco decisiones el 2026-12-26
- **Hito:** MVP-1, corte C
- **Spec:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Capability map:** [`../../../spec/capability-map.md`](../../../spec/capability-map.md)
- **Diseño MVP-1:** [`2026-12-15-mvp1-la-casa-design.md`](2026-12-15-mvp1-la-casa-design.md)
- **Diseño corte B:** [`2026-12-18-mvp1-corte-b-interaccion-design.md`](2026-12-18-mvp1-corte-b-interaccion-design.md)
- **Diseño MVP-2:** [`2026-12-18-mvp2-combate-simcade-design.md`](2026-12-18-mvp2-combate-simcade-design.md)
- **ADR de destrucción:** [`../../../docs/decisions/0001-terrain-and-destruction.md`](../../../docs/decisions/0001-terrain-and-destruction.md)
- **ADR de navegación:** [`../../../docs/decisions/0002-navigation-and-traversal.md`](../../../docs/decisions/0002-navigation-and-traversal.md)
- **Playtest anterior:** [`../../../docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md`](../../../docs/playtests/2026-12-19-mvp1-corte-b-interaccion.md)
- **Corte anterior:** B — Interacción, stealth y soga (aprobado; revisión final limpia el 2026-12-26)
- **Aprobación:** aprobado por el desarrollador el 2026-12-26

## Intención

El corte B convirtió la casa en un refugio con decisiones: abrir para entrar, cerrar para bloquear, cortinas para cortar la visión y una soga para bajar al patio. Pero todas las barreras son de papel: una puerta o ventana cerrada detiene a la horda para siempre y no hay nada que defender ni nada que romper.

El corte C agrega la capa de **defensa**: el jugador barrica una abertura con tablones, los zombies que lo persiguen atacan la barricada en vez de atravesarla, y cuando la barricada cede la abertura queda forzada y el link se habilita. Además agrega un **prop pre-fracturado** (una caja de madera) que el bate rompe y muestra sus piezas, validando el pipeline de destrucción del MVP.

La pregunta del corte es: **¿defender la casa se siente como una decisión con coste y no como una pared invisible?**

## Objetivos

- Barricadas en la puerta sur, la puerta interior y la ventana inferior, con prompt, tablones visibles, vida y opción de quitarla.
- Barricar cierra la abertura si estaba abierta, deshabilita su link y bloquea el asa mientras dura.
- Zombies en `CHASE` o `SEARCH` atacan una barricada que les bloquea el paso; en `SIEGE` no la atacan (respetan el stealth).
- Al romperse la barricada, la abertura queda forzada abierta y su link se habilita; los zombies cruzan con `TRAVERSE`.
- Un prop pre-fracturado en el mundo (caja de madera) que el melee del jugador daña, rompe y fragmenta en piezas `RigidBody3D`.
- La caja pertenece al navmesh del patio; al romperse marca la región dirty y dispara el rebake existente.
- Tests nuevos y adaptación de los existentes; `./tools/check.sh` verde.

## No objetivos

- Inventario, tablones contados, coste de recursos o tiempo de construcción: no hay inventario hasta MVP-2.
- Zombies que abren puertas/ventanas cerradas o que atacan aberturas sin barricada.
- Zombies que construyen o reparan barricadas; barricadas colocables en cualquier hueco.
- Catálogo de props, loot, físicas de fractura en runtime o destrucción estructural (V1).
- Cambios de balance de combate: los números de daño de jugador y zombies se conservan.
- SFX, export a Windows, playtest formal con jugadores y pulido de arte (corte D).
- Cambios a la percepción, al stealth o al contrato de `NavigationService`.

## Anti-goals

- Barricada que sea solo visual y deje el link habilitado o el hueco practicable.
- Zombie que atraviese la barricada, la ignore eternamente o se teletransporte al romperla.
- Barricada que delate al jugador escondido: la horda en asedio no ataca barricadas.
- Fragmentos que atrapen o empujen al jugador o a los zombies, o que contaminen el navmesh.
- Barricada infinitamente reconstruida sin feedback: los tablones parpadean/sacuden al recibir golpes y se ve el desgaste.
- Scope creep: inventario de tablones, fractura procedural, múltiples props, zombies constructores.

## Alcance

### Dentro

- `game/interaction/barricade.gd` y `barricade.tscn`: componente `Barricade` reutilizable, hijo de puertas y ventanas.
- `game/interaction/door.gd`, `door.tscn`, `house_window.gd`, `window.tscn`: integración de barricada, cierre al barricar, abertura forzada al romperse, bloqueo del asa.
- `game/zombies/zombie.gd`: estado `BARRICADE`, detección de barricada bloqueante, ataque con windup/cooldown y daño a la barricada.
- `game/destruction/destructible_prop.gd`, `game/destruction/crate.tscn`: prop genérico pre-fracturado y la caja de madera concreta.
- `game/combat/player_combat.gd`: el arco melee existente también selecciona y daña props del grupo `destructibles`.
- `game/levels/house.gd`, `house.tscn`: `Props/Crate`, `WindowUpper.allows_barricade = false`, conexión de la caja rota con `_request_rebake(&"patio")`.
- `project.godot`: nombre de la capa 7 (`debris`) en `layer_names/3d_physics/`.
- Tests unitarios, de integración y adaptaciones.

### Fuera

- Recursos/tablones, inventario, tiempo de barricado, reparación.
- Cambios a los links, bloqueadores de navmesh o `NavigationService` (solo se usa su API actual).
- Cualquier otro prop destructible fuera de la caja.
- Daño de zombies a props, armas a distancia o proyectiles.
- Ajustes de arte final o animaciones propias.
- SFX placeholder, export Windows, playtest formal con jugadores (corte D).

### Criterios del spec que desbloquea

| Criterio | Cómo lo cubre C |
|---|---|
| 7. Barricar una ventana y comprobar que los zombies atacan la barricada en vez de atravesarla | Barricada en `WindowLower`; link deshabilitado; zombie en `CHASE`/`SEARCH` entra en `BARRICADE`, golpea hasta romper, la ventana queda abierta, el link se habilita y cruza con `TRAVERSE` |
| 13. Romper un prop destructible y ver que se fragmenta | `Crate` pre-fracturada en el jardín sur; 3 golpes de bate (100 HP, 40 de daño) la rompen en 8 fragmentos `RigidBody3D` visibles que caen |

## Approaches

Se evaluaron cinco decisiones. El desarrollador eligió **A en todas** el 2026-12-26. Las alternativas quedan registradas para que el builder entienda por qué no se eligieron.

### 1. Cómo barrica el jugador

- **A (elegida) — Segundo punto de interacción en la abertura.** Un `Barricade` (hijo `Interactable` de la puerta/ventana) con áreas en ambas caras, separado del asa. `E` en el asa abre/cierra; `E` en el marco/tablones barrica (cierra la hoja si estaba abierta) o quita la barricada. Sin teclas nuevas ni cambios de HUD. El asa no responde mientras hay barricada.
- **B — Una sola área y tecla aparte** (`F` o mantener `E`). Añade input, pista de HUD y un caso de hold; más superficie de UI para dos acciones.
- **C — `E` en ventana cerrada barrica en vez de abrir.** Rompe el comportamiento aprobado del corte B (abrir/cerrar) y obliga a quitar la barricada para poder abrir.

### 2. Cuándo atacan la barricada los zombies

- **A (elegida) — Solo cuando van tras el jugador.** El ataque se dispara en `CHASE` o `SEARCH` cuando el path al objetivo es parcial/inalcanzable y hay una barricada activa dentro de alcance. En `SIEGE` no atacan: la horda no rompe barricadas al azar ni delata que hay alguien dentro.
- **B — También en `SIEGE` si la barricada cae dentro del radio de asedio.** Hace más fácil de ver el criterio 7, pero la horda rompe barricadas sin haber visto al jugador y el stealth de cortinas pierde sentido.

### 3. Alcance de barricadas

- **A (elegida) — Puerta sur, puerta interior y ventana inferior.** Son las tres aberturas con link de zombies. La ventana superior tiene cortina y soga y no es paso de la horda, así que su punto de barricada se deshabilita (`allows_barricade = false`).
- **B — También la ventana superior.** No aporta a la defensa, suma un cuarto punto de interacción junto a pestillo, cortina y soga y invita a solapamientos.

### 4. Prop pre-fracturado

- **A (elegida) — `DestructibleProp` genérico + caja con piezas precolocadas.** `StaticBody3D` en el grupo `destructibles` con malla intacta y 8 fragmentos `RigidBody3D` precolocados y ocultos. El bate/empuje aplica el mismo daño que a zombies (40/5); a 100 HP se oculta la malla intacta, se desactiva su colisión y las piezas caen con impulso. La caja está en el navmesh del patio y su rotura dispara el rebake existente. Solo el jugador la rompe.
- **B — También los zombies rompen el prop.** Suma daño de zombies a props, targeting y casos borde; no lo pide ningún criterio del MVP.
- **C — Fractura de malla en runtime.** Descartada por ADR-001 para el MVP.

### 5. Números iniciales

Aprobados como punto de partida ajustable en playtest: barricada 100 HP; golpe de zombie 20 con su windup/cooldown actuales (0,5 s / 1,2 s); 3 tablones por barricada; caja de 0,9 m con 100 HP y 8 fragmentos; bate 40 y empuje 5 (números actuales de `PlayerCombat`).

## Diseño

### Capas y convenciones

| Capa | Bit | Uso |
|---|---|---|
| 1 | 1 | Jugador |
| 2 | 2 | Mundo (casa, hojas, props, caja intacta) |
| 3 | 4 | Zombies |
| 4 | 8 | Bloqueador de navmesh (solo bake) |
| 5 | 16 | Interactuables (asas, cortina, soga, barricada) |
| 6 | 32 | Bloqueador de visión (cortinas) |
| 7 | 64 | Escombros (`debris`): fragmentos del prop |

- La capa 7 es nueva y solo la usan los fragmentos: `collision_layer = 64`, `collision_mask = 2`. Chocan contra el mundo (suelo, paredes) y no contra jugador (1), zombies (4), otros fragmentos ni interactuables.
- Los nombres de capas se agregan en `project.godot` (`layer_names/3d_physics/layer_7 = "debris"`). No cambia la física existente.
- Los tablones de la barricada son mallas sin colisión: la hoja/sash cerrada (capa 2) sigue siendo el bloqueo físico y de visión. La barricada no se añade al navmesh ni a sus grupos.
- Siguen sin cambios las capas de los links (1 para zombies, 2 para la soga) y los bloqueadores de navmesh.

### `Barricade` (componente de abertura)

`game/interaction/barricade.gd`, `class_name Barricade extends Interactable`:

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
func apply_damage(amount: float) -> bool   # true si esta llamada la rompe
func get_attack_position() -> Vector3
func set_enabled(value: bool) -> void
```

- Nodos: `Barricade` (Area3D capa 16, `collision_mask = 0`, `monitoring = false`, `monitorable = true`, grupo `barricades`), `Planks` (Node3D con 3 `MeshInstance3D` de tablones de madera, ocultos por defecto), dos `CollisionShape3D` de interacción (hijas directas del `Area3D`, una por cara, que sobresalen de la pared/hoja) y un marcador o centro para `get_attack_position()`.
- `set_enabled(false)` (lo usa `WindowUpper`): pone `collision_layer = 0`, no se puede interactuar y `get_prompt()` devuelve `""`. La instancia sigue existiendo en la escena para no cambiar el árbol.
- `get_prompt()`: `""` si está deshabilitada; `tr("Remove barricade")` si `is_built`; si no, `tr(build_prompt_key)`. En `door.tscn` el `build_prompt_key` es `"Barricade door"`; en `window.tscn`, `"Barricade window"`.
- `can_interact(player)` devuelve `true` si está habilitada. El sensor del jugador ya está desactivado durante la soga y exige distancia/raycast.
- `interact(player)`: si está construida, llama a `remove_barricade()`; si no, a `build()`.
- `build()`: solo si está habilitada y no construida. Pone `is_built = true`, `health = max_health`, muestra `Planks`, emite `built` y `state_changed`.
- `remove_barricade()`: solo si está construida. Pone `is_built = false`, `health = 0`, oculta `Planks`, emite `removed` y `state_changed`.
- `apply_damage(amount)`: si no está construida o `amount <= 0`, no hace nada y devuelve `false`. Resta vida con mínimo 0, da feedback visual (flash/ sacudida corta de los tablones) y emite `damaged(health)`. Si la vida llega a 0: `is_built = false`, oculta `Planks`, emite `broken` y `state_changed`, y devuelve `true`. Llamadas posteriores no hacen nada (idempotente).
- `get_attack_position()` devuelve la posición global del centro de la abertura (el nodo `Barricade` se coloca en el centro local del hueco: `(0, 1.1, 0)` en puerta, `(0, 1.5, 0)` en ventana).
- Los tablones cruzan el hueco con profundidad suficiente para verse desde ambas caras (la hoja/sash gris es opaca). En `door.tscn` y `window.tscn` el nodo se instancia una vez; `Planks` es visual, sin colisión.

### Puertas y ventanas con barricada

`door.gd` y `house_window.gd` (contrato común):

- Export nuevo `allows_barricade: bool = true`. En `_ready()`: `barricade.set_enabled(allows_barricade)` y conexión de señales del hijo `Barricade`.
- Nodo hijo `Barricade` en `door.tscn` y `window.tscn` (instancia de `barricade.tscn`), con su punto de interacción separado del asa: en local `x ≈ -0.2` (lado de la bisagra) frente al asa en `x ≈ 0.45` (borde libre), a la altura del centro de la abertura y con una forma por cara. Las áreas no deben solaparse con las asas; en la ventana superior el punto queda deshabilitado.
- Señal `built`: si la hoja estaba abierta, se cierra (`is_open = false`), se aplica el estado del link (deshabilitado), se anima el giro a cerrada y se emite `state_changed`. Si ya estaba cerrada, no hay cambio de hoja.
- Señal `removed`: no cambia `is_open`; la abertura queda cerrada como cualquier abertura cerrada (link deshabilitado, asa disponible con "Open door"/"Open window").
- Señal `broken`: la abertura queda forzada abierta (`is_open = true`), se habilita el link, se anima el giro a abierta y se emite `state_changed`. El link aplica en el servidor de navegación el siguiente frame de física (contrato existente).
- Mientras `barricade.is_built`: `can_interact(player)` del asa devuelve `false` y `toggle()` no hace nada (defensa contra llamadas directas). El sensor no puede apuntar al asa (el área existe pero `can_interact` la descarta) y ve la barricada en su lugar.
- `HouseWindow` con `allows_barricade = false` (WindowUpper): barricada deshabilitada, sin prompt, sin cambios en cortina ni soga. La soga sigue dependiendo de `window.is_open`: cerrar la ventana al barricar deshabilita la soga; romper la barricada abre la ventana y la soga vuelve a estar disponible.
- Los prompts nuevos son `"Barricade door"`, `"Barricade window"` y `"Remove barricade"`, todos con `tr()`. No hay traducciones CSV nuevas en el MVP (inglés primero, claves literales como el resto).
- `house.tscn`: `WindowUpper` exporta `allows_barricade = false`. Las otras tres aberturas usan el valor por defecto `true`.

### Zombie: estado `BARRICADE`

`game/zombies/zombie.gd`:

- `enum State` agrega `BARRICADE` al final (no cambia los valores existentes).
- Exports nuevos: `barricade_damage: float = 20.0`, `barricade_attack_range: float = 1.8`. Reusa `windup_duration` (0,5 s) y `attack_cooldown` (1,2 s) y `vertical_tolerance` no aplica (los umbrales están a nivel de suelo).
- Estados `CHASE` y `SEARCH` intentan entrar en `BARRICADE` después de navegar (`_navigate_toward`): si `_has_path` es verdadero y `not _agent.is_target_reachable()` (el path es parcial porque la abertura cerrada/barricada bloquea el destino), y hay una `Barricade` activa (`is_built`) en el grupo `barricades` dentro de `barricade_attack_range` medida en distancia horizontal, entra en `BARRICADE`. Si el objetivo es alcanzable por otra ruta (por ejemplo, una puerta abierta), no ataca barricadas aunque pase cerca. `SIEGE`, `FALL`, `TRAPPED`, `WINDUP`, `RECOVER`, `STAGGER`, `TRAVERSE` y `DEAD` nunca entran en `BARRICADE`.
- En `SEARCH`, la comprobación ocurre después del intento de navegación y también cuando ya está cerca del último punto visto (girando): si el último punto visto está al otro lado de una barricada, ataca la barricada.
- `_enter_barricade(barricade)`: guarda el objetivo, detiene el agente/velocidad horizontal, cancela `_search_turning`, arranca windup (`_state_time = windup_duration`) y marca aviso visual (`_set_warning(true)`, el mismo tinte del WINDUP al jugador).
- `_tick_barricade(delta)`: velocidad horizontal 0. Si el objetivo ya no es válido o `not is_built` (la rompieron, se rompió o el jugador la quitó): apaga el aviso y vuelve a `_enter_state_from_perception()` (CHASE si ve o recuerda, SEARCH si recuerda sin memoria, SIEGE si no). Tras el windup aplica `_barricade_target.apply_damage(barricade_damage)` y pasa a cooldown `attack_cooldown`; al terminar el cooldown empieza otro windup. La barricada rota sale del estado en el siguiente tick (la señal `broken` de la abertura ya dejó la ventana/puerta abierta y el link habilitado en el mismo frame del golpe).
- Si la percepción está habilitada y `can_see` vuelve a ser verdadero mientras ataca (el jugador se muestra en el mismo lado), sale a `CHASE` para perseguirlo; con percepción desactivada (tests) este atajo no se evalúa y el zombie sigue atacando la barricada.
- `_update_facing`: en `BARRICADE` mira hacia `_barricade_target.get_attack_position()`.
- `take_damage` (bate/empuje del jugador) interrumpe con `STAGGER` como siempre, apaga el aviso y limpia el objetivo; al recuperarse reevalúa y, si sigue bloqueado y cerca, vuelve a atacar la barricada.
- Los estados de salida limpian `_barricade_target` y `_barricade_winding_up` para no arrastrar referencias. `_die()` ya no es problema.
- No cambian `TRAVERSE`, `FALL`, `TRAPPED`, la percepción, los links ni el ataque al jugador. Cuando la barricada se rompe, el camino se recalcula por el flujo existente (`_enter_chase`/`_enter_search`/`_enter_siege` resetean el timer de path) y el zombie cruza con `TRAVERSE` como en el corte B.

### Prop pre-fracturado

`game/destruction/destructible_prop.gd` (`class_name DestructibleProp extends StaticBody3D`) y `game/destruction/crate.tscn`:

```
Crate (StaticBody3D, layer 2, mask 0, grupo "destructibles", script)
  IntactShape (CollisionShape3D, caja 0,9 m)
  Intact (Node3D)
    Mesh (MeshInstance3D, caja 0,9 m, material madera graybox)
  Fragments (Node3D)
    Fragment1..8 (RigidBody3D, layer 64, mask 2, freeze=true, visible=false)
      CollisionShape3D (caja ~0,42 m)
      MeshInstance3D (caja ~0,42 m, mismo material)
```

Contrato de `DestructibleProp`:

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

- En `_ready()`: `health = max_health`; los fragmentos quedan ocultos, congelados, en capa 64 y máscara 2; la malla intacta duplica su material para el flash.
- `take_damage(amount, impulse)`: no hace nada si ya está roto o `amount <= 0`. Resta vida con mínimo 0, emite `damaged(health)` y da feedback breve en la malla intacta (flash blanco que vuelve a su color). Si la vida llega a 0, llama a `_break(impulse)` (emitiendo `broken` una sola vez); llamadas posteriores no hacen nada.
- `_break(impulse)`: marca roto, sale del grupo `destructibles`, sale de `nav_patio` si estaba, pone `collision_layer = 0` y desactiva `IntactShape` (deferred), oculta `Intact`, muestra `Fragments`, descongela (`freeze = false`, `sleeping = false`) cada `RigidBody3D` y les aplica un impulso: dirección del golpe recibido (`impulse`) escalada, componente radial hacia afuera desde el centro de la caja y componente hacia arriba, con variación leve por índice de fragmento (determinista o jitter acotado). Con `impulse = Vector3.ZERO` igual se separan por el radial y el componente hacia arriba.
- Los fragmentos no dañan ni colisionan con jugador/zombies (capa 64, máscara 2), no se pueden romper de nuevo y no se añaden al navmesh. No hace falta fade ni recogida.
- `crate.tscn`: 8 fragmentos precolocados en una grilla 2×2×2 de ~0,42 m que reconstruyen la caja de 0,9 m; la malla intacta es el bloque gris/madera visible antes de romperse. El prop es genérico: cualquier escena futura con la misma estructura `Intact`/`Fragments` sirve.

### `PlayerCombat` y la caja

`game/combat/player_combat.gd`:

- `_resolve_hit(is_shove)` conserva la selección de zombies actual y agrega una selección separada de props del grupo `destructibles` (excluyendo los ya rotos) con los mismos `origin`, `forward`, radio, semiángulo y `vertical_tolerance` de `MeleeArc.select_targets`, con el mismo tope de objetivos del golpe (3 ataque / 5 empuje). Un prop y un zombie pueden recibir el mismo golpe.
- A cada prop seleccionado se le llama `take_damage(damage, impulse)` con `damage = attack_damage` (40) o `shove_damage` (5) e `impulse` = dirección horizontal desde el jugador al prop multiplicada por `attack_knockback` (4,5) o `shove_knockback` (8,0).
- El hitstop se dispara si golpeó al menos un zombie o un prop. Los números de combate existentes no cambian.
- La caja requiere 3 golpes de bate (40 × 3 = 120 ≥ 100) o 20 empujones para romperse; el resto de números son los actuales.

### Casa, navegación y rebake

- `house.tscn` agrega `Props` (Node3D) con `Crate` (instancia de `crate.tscn`) en el jardín sur, cerca del spawn del jugador y fuera del pozo (posición inicial orientativa `(-2.0, 0, 4.8)`, con el origen en el suelo; se puede ajustar en el plan sin cambiar el diseño). `Crate` está en los grupos `destructibles` y `nav_patio` para que el bake de `PatioRegion` lo incluya como obstáculo.
- `House._ready()` conecta la señal `broken` de la caja con `_request_rebake(&"patio")`. Al romperse, la caja ya salió de `nav_patio` y su colisión está en capa 0; el rebake del patio (API existente `mark_region_dirty` → `region_rebaked`) deja el espacio libre para los zombies. Si no hay `NavigationService` (tests aislados), `_request_rebake` no hace nada, como hoy.
- Los bloqueadores de navmesh, links, regiones y `NavigationService` no cambian. Los fragmentos no entran en ningún grupo de navegación y no alteran el bake.
- El toggle F3 de `RebakePiece` se conserva sin cambios.

### HUD e interacción

- No hay widgets, teclas ni textos de pista nuevos: el HUD ya muestra `[E] <prompt>` desde `InteractionSensor.prompt_changed`. Los prompts nuevos salen por el mismo canal: `Barricade door`, `Barricade window`, `Remove barricade`.
- El asa de la abertura y el punto de la barricada conviven como áreas separadas de capa 16, igual que el pestillo y el tirador de cortina: el rayo elige el primer impacto; no hay prioridad oculta.
- El jugador no cambia: sigue interactuando con `E`, atacando/empujando con clic y bloqueado durante la soga.

### Números de partida

| Parámetro | Valor |
|---|---|
| Vida de barricada | 100 |
| Daño de zombie a barricada | 20 por golpe |
| Windup / cooldown de ataque a barricada | 0,5 s / 1,2 s (reusa `windup_duration` / `attack_cooldown`) |
| Alcance horizontal a barricada | 1,8 m |
| Tablones visuales | 3 |
| Vida de la caja | 100 |
| Daño de bate / empuje a prop | 40 / 5 |
| Fragmentos de la caja | 8 (2×2×2, ~0,42 m cada uno) |
| Tamaño de la caja | 0,9 × 0,9 × 0,9 m |
| Capa de escombros | 7 (bit 64) |
| Golpes de bate para romper la caja | 3 |

## Testing

### Unitarios

- `test_barricade.gd`: estado inicial no construida y habilitada; prompt de construir/quitar; `build()` pone vida máxima, muestra tablones y emite señales; `apply_damage` resta vida, emite `damaged` y no rompe antes de tiempo; 5 golpes de 20 rompen, emiten `broken` una vez, ocultan tablones y las llamadas posteriores no hacen nada; `remove_barricade()` limpia sin emitir `broken`; `set_enabled(false)` deja capa 0, prompt vacío y sin interacción.
- `test_door.gd` / `test_house_window.gd` (adaptados): tienen hija `Barricade`; `allows_barricade`; barricar una hoja abierta la cierra, deshabilita el link y emite `state_changed`; con barricada el asa no es interactuable y `toggle()` no cambia el estado; romper la barricada abre la hoja, habilita el link y emite `state_changed`; quitar la barricada deja la hoja cerrada; `allows_barricade = false` deshabilita el punto.
- `test_destructible_prop.gd`: estado inicial intacto, vida 100, fragmentos ocultos/congelados; daño parcial resta vida, emite `damaged` y no rompe; el golpe letal oculta `Intact`, desactiva colisión, sale de los grupos, muestra y descongela los 8 fragmentos con capa 64/máscara 2 y emite `broken` una vez; daño posterior es no-op; con impulso los fragmentos adquieren velocidad y se separan físicamente.
- `test_zombie_barricade.gd` (unitario o integración liviana): `Barricade` activa en alcance + path bloqueado lleva a `BARRICADE` desde `CHASE` y `SEARCH`; sin path bloqueado (objetivo alcanzable) no ataca; el ataque aplica daño tras windup y respeta cooldown; al romperse o quitarse la barricada sale del estado; `STAGGER` interrumpe; con percepción habilitada y jugador visible sale a `CHASE`.

### Integración

- `test_zombie_barricade.gd`: mundo de casa con `NavigationService`; ventana inferior barricada (link deshabilitado, interior inalcanzable); zombie exterior en `CHASE` hacia el jugador interior entra en `BARRICADE`, golpea, la barricada se rompe con daño de test, la ventana queda abierta, el link se habilita y el zombie cruza con `TRAVERSE` hasta dentro. Igual para `DoorSouth` barricada. Un zombie en `SIEGE` (percepción habilitada, jugador oculto, ancla cerca de la barricada) no ataca ni daña la barricada. Una puerta/ventana cerrada sin barricada no recibe ataque. El jugador puede quitar la barricada antes de que se rompa y la abertura queda cerrada.
- `test_combat_scene.gd` / `test_player_combat.gd` (adaptados o test nuevo): un golpe de bate en arco daña la caja en rango; fuera de arco o detrás no; el empuje resta 5; 3 golpes la rompen y los fragmentos quedan visibles y activos; golpear zombie y caja en el mismo swing daña a ambos.
- `test_house_interactions.gd` (adaptado): la caja existe en `Props/Crate`; `WindowUpper` tiene `allows_barricade = false`; las tres aberturas con link tienen barricada habilitada; aiming real con `InteractionSensor` distingue asa y barricada desde ambas caras; prompt cambia entre "Barricade door/window", "Remove barricade" y "Open/Close ...".
- `test_house_scene.gd` (adaptado): la caja está en los grupos `destructibles` y `nav_patio`; los conteos de `Geometry` (39 estáticos, 10 mallas) no cambian; tras romper la caja, esperar `region_rebaked` y comprobar que el path entre dos puntos a ambos lados de la caja se acorta (el hueco deja de estar bloqueado en el navmesh).
- `test_house_scene`/`test_zombie_thresholds` existentes: sin cambios de comportamiento cuando no hay barricadas; si algún conteo de nodos cambia por el hijo `Barricade`, se adapta la aserción sin borrarla.

### Manual (checklist de playtest del corte C)

- Barricar la ventana inferior desde dentro y desde el patio; se ve el tablero y el prompt cambia.
- Un zombie que persigue al jugador ataca la barricada; se ve el windup y el flash de los tablones.
- La barricada se rompe tras varios golpes; la ventana queda abierta y los zombies entran.
- Un zombie que nunca vio al jugador merodea el patio sin atacar barricadas.
- Quitar una barricada antes de que se rompa deja la ventana cerrada y normal.
- La puerta sur y la interior se barrican igual; la ventana superior no ofrece barricada.
- La caja de madera se rompe con 3 golpes de bate y saltan 8 fragmentos; los zombies y el jugador no se traban con los escombros.
- Los zombies rodean la caja mientras está intacta y el hueco queda libre tras romperla.
- 60 FPS estables con la horda y los fragmentos.

## Riesgos y mitigaciones

- **El punto de barricada no se distingue del asa o una pared lo tapa.** Posición separada del asa, dos formas que sobresalen de la pared (una por cara) y tests de sensor reales desde ambas caras; el playtest ajusta tamaños.
- **El zombie no entra en `BARRICADE` por un desajuste de path.** Condición explícita (`_has_path` y `not is_target_reachable()`), alcance de 1,8 m y test de integración con casa y navmesh reales; el playtest ajusta el alcance.
- **El ataque a la barricada es demasiado lento o rápido.** 100 HP y 20 de daño son exports/constantes; 5 golpes por zombie (≈7 s) se ajusta tras el playtest.
- **Romper la barricada deja el link deshabilitado o la hoja cerrada.** `broken` abre la hoja y habilita el link en el mismo frame; los tests esperan el frame de física y comprueban `TRAVERSE`.
- **La barricada delata al jugador escondido.** `SIEGE` nunca ataca barricadas; test de integración con percepción activa.
- **La caja bloquea a la horda antes de romperse o deja un hueco fantasma.** La caja está en `nav_patio` y su rotura dispara rebake de la región; test de path antes/después.
- **Los fragmentos estorban al jugador/zombies o al navmesh.** Capa 64/máscara 2, fuera de grupos de navegación, sin colisión con actores.
- **Rebake asíncrono y tests flaky.** Se espera `region_rebaked` con timeout, como el test de `RebakePiece`.
- **Doble daño o doble rotura con varios zombies.** `apply_damage`/`take_damage` son idempotentes tras romper; tests unitarios de señales únicas.

## Decisiones tras la revisión del diseño

Las cinco decisiones de enfoque fueron aprobadas por el desarrollador el 2026-12-26 (A en todas). Quedan como decisiones del builder, revisables:

- `Barricade` como componente `Interactable` hijo (composición) en vez de subclases de puerta/ventana.
- El punto de barricada va en el lado de la bisagra y el asa en el borde libre; formas de interacción separadas por cara.
- La caja se coloca en el jardín sur cerca del spawn (región `patio`), con 8 fragmentos 2×2×2.
- El prop sale de `destructibles` y `nav_patio` al romperse; los fragmentos van a la capa nueva `debris`.
- El empuje también daña props (5) y el hitstop cubre props y zombies.
- Sin coste de recursos ni tiempo de construcción para barricar en el MVP.

## Lo que queda al builder

- Tamaños, colores y offsets exactos de los 3 tablones y de las dos formas de interacción de `Barricade`.
- Tamaño/forma exacta de los 8 fragmentos y de sus cajas de colisión; constantes de impulso radial/arriba y jitter.
- Coordenadas exactas de `Props/Crate` y de los puntos de test de rebake.
- Estructura exacta de los nodos de test y de los stubs de jugador/zombie.
- Ajuste de `barricade_attack_range`, `windup`/cooldown percibido y daño tras el playtest.
- Redacción final del plan y actualización de enlaces en `spec/SPEC-mvp.md`, `spec/capability-map.md` y el diseño de MVP-1 cuando se apruebe este documento.

## Aprobación

Aprobado por el desarrollador el 2026-12-26. El enfoque A de las cinco decisiones fue aprobado el mismo día. El plan del corte C se escribe contra este documento aprobado.
