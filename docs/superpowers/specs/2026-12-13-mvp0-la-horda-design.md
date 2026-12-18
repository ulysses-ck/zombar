# Diseño — MVP-0 "La horda"

- **Estado:** aprobado
- **Fecha:** 2026-12-13
- **Aprobado:** 2026-12-13
- **Hito:** MVP-0, gate interno antes de MVP-1 "La casa"
- **Spec:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Capability map:** [`../../../spec/capability-map.md`](../../../spec/capability-map.md)
- **ADR de navegación:** [`../../../docs/decisions/0002-navigation-and-traversal.md`](../../../docs/decisions/0002-navigation-and-traversal.md)
- **Sensación elegida:** presión de masa (arcade)

## Intención

MVP-0 existe para responder una sola pregunta: **¿pegarle a una horda con un bate se siente bien?** La casa, las ventanas, la navegación y la destrucción son inversiones grandes; este corte las deja fuera y concentra el trabajo en el bucle de combate.

El jugador entra en una sala graybox, ve una horda que converge desde los bordes, administra stamina y espacio, y sobrevive (o muere) hasta el amanecer. No es una demo pública: es un gate interno para decidir si el combate merece MVP-1.

## Éxito

1. Un jugador externo juega 5 minutos en la máquina del desarrollador, sin explicación previa: la pista de controles está en pantalla.
2. El bate conecta con 1–3 zombies y se siente contundente: reacción visible, knockback y un golpe que se puede leer.
3. El empuje abre espacio de forma clara; la stamina limita el spam y el sprint.
4. La horda presiona sin formar un bloque ni trabarse en pilares.
5. La noche se oscurece de forma legible; el HUD muestra salud, stamina y reloj.
6. Muerte y amanecer terminan la partida y permiten reiniciar.
7. `./tools/check.sh` verde, con tests nuevos para la lógica.
8. Al terminar, el desarrollador quiere jugar otra noche y puede decidir: seguir a MVP-1 o iterar el combate.

## Alcance

### Dentro

- Noche de 5 minutos: 18:00 → 06:00 con el reloj actual (600 s por día).
- 10 zombies en 4 oleadas: 3 a las 18:00, 3 a las 20:00, 2 a las 22:00, 2 a las 00:00.
- Bate con arco amplio, hasta 3 objetivos, daño, knockback y stagger.
- Empuje con cono corto, knockback fuerte, stun y coste alto de stamina.
- Salud y stamina; el sprint drena stamina; no hay regeneración de salud.
- HUD con salud, stamina, reloj y punto de mira; flash al recibir daño.
- Pista de controles breve al inicio, que se oculta sola o con el primer input.
- Pantalla de fin: muerte o amanecer, con reinicio y salir.
- Iluminación día/noche conectada al reloj.
- Feedback de impacto: flash del zombie, knockback, stagger y hitstop corto.
- Tests unitarios y de integración de la lógica nueva.

### Fuera

- Casa, puertas, ventanas, cortinas, barricadas, soga, interacción.
- `NavigationService`, navmesh, links, regiones y rebake (MVP-1).
- Terreno voxel, destrucción, inventario, loot, armas a distancia, construcción.
- Hambre, sed, temperatura, sueño, guardado, stealth, multijugador.
- Audio: no hay pipeline todavía; se evalúa después del playtest.
- Menú de pausa y ajustes; solo fin de partida y salir.
- Export a Windows, preset de export y prueba en máquina limpia (MVP-1).
- Español: los textos van por `tr()` con claves en inglés; el CSV llega post-MVP.

### Anti-goals

- **Combate flotante:** wind-ups largos, golpes sin reacción, stamina decorativa.
- **Horda bloque:** zombies que se pisan, se apilan o se traban en un pilar.
- **Noche vacía:** minutos sin presión después de la última oleada.
- **Scope creep:** cualquier cosa fuera de esta lista se aparca en el spec, no se cuela.
- **Atravesar geometría:** el jugador no atraviesa zombies; los zombies no atraviesan la plataforma.

## Restricciones

- Godot 4.8, GDScript tipado, Forward+, graybox.
- ~10 h/semana; MVP-0 estimado en 2–3 meses según el spec.
- Sin addons nuevos.
- Texto visible solo por `tr()`; nada hardcodeado en labels.
- Tests verdes antes de commit; GUT headless con `./tools/check.sh`.
- Sensación por encima de realismo: números arcade, todos exportados y tuneables.

## Enfoques considerados

La sensación la eligió el usuario: **presión de masa arcade**. Sobre cómo mover a la horda sin casa ni navmesh, había tres caminos:

### 1. Steering directo + separación (elegido)

Cada zombie apunta al jugador, suma una repulsión suave de sus vecinos y se mueve con `move_and_slide`. Sube escalones con el mismo helper que el jugador. Sin navmesh.

- **A favor:** es el que más se parece a una marea; no hay paths "en rieles"; cero inversión en navegación; el feel se tunea en horas.
- **En contra:** puede engancharse en pilares o esquinas; se mitiga con slide, separación y una sala abierta. Si molesta, se añade un breadcrumb mínimo.

### 2. Navmesh estático + `NavigationAgent3D`

Hornear una región una vez y dejar que los agentes ruteen.

- **A favor:** rodea obstáculos sin engancharse.
- **En contra:** suma bake de CSG, avoidance y tuning de radios; los zombies pueden verse "en rieles"; no resuelve el feel de masa. Es trabajo que MVP-1 replanteará igual.

### 3. `NavigationService` completo

El contrato del ADR-002 con regiones, links y rebake.

- **A favor:** deja la arquitectura de la casa lista.
- **En contra:** es exactamente la inversión que MVP-0 debe evitar antes de saber si el combate funciona.

**Decisión:** steering directo. La navegación por capas entra en MVP-1, cuando haya casa, ventanas y links; el contrato `NavigationService` no se toca todavía.

## Diseño

### Flujo de la partida

- `Main` arranca en `PLAYING`: reloj a las 18:00, jugador en la sala, 3 zombies en la primera oleada.
- `GameSession` escucha `hour_changed` y `stats.died`.
- Amanecer (06:00) → resultado `SURVIVED`; salud a 0 → resultado `DIED`. El estado pasa a `ENDED` una sola vez.
- Al terminar: `Engine.time_scale = 1`, mouse visible, árbol pausado y panel de fin.
- **Reiniciar** despausa y recarga la escena actual. **Salir** cierra el juego. No hay guardado.
- El HUD y el panel de fin procesan durante la pausa; el resto del juego no.

### Reloj y noche

Se usa `GameClock` sin cambios: arranque 18:00, 600 s por día, amanecer a las 06:00. La noche dura 5 minutos reales. T2 (guard de `real_seconds_per_game_day <= 0`) sigue diferido; si se toca el rate, se añade en ese momento.

### Horda y oleadas

- `WavePlan` define la agenda: horas 18, 20, 22 y 00; tamaños 3, 3, 2 y 2; total 10. Es lógica pura y testeable.
- `HordeDirector` spawnea la oleada de las 18:00 al arrancar y escucha `hour_changed` para las siguientes.
- Seis puntos de spawn fijos en los bordes y esquinas de la sala, lejos del jugador. Las oleadas alternan puntos para que no aparezcan todos del mismo lado.
- Los zombies se agrupan en el grupo `zombies`; el combate y la separación los consultan desde ahí.
- La horda no tiene presupuesto de pathfinding: 10 cuerpos como máximo, iteración de vecinos O(n²) trivial.

### Zombie

`Zombie` es un `CharacterBody3D` con cápsula y material propio (verde graybox). Estados:

- **CHASE:** apunta al jugador, suma separación de otros zombies y avanza. Si está en pared y en piso, intenta subir escalón.
- **WINDUP:** al entrar en rango se detiene y se tiñe para avisar. Al terminar el windup, si el jugador sigue en rango, aplica daño.
- **RECOVER:** cooldown entre ataques; vuelve a CHASE.
- **STAGGER:** knockback con desaceleración; no ataca ni se mueve por IA.
- **DEAD:** sale del grupo, desactiva colisiones, se hunde y se libera.

El ataque se resuelve por distancia horizontal en el momento del golpe, con una tolerancia vertical de 1,2 m entre los pies de ambos: un zombie al pie de la plataforma puede atacar al jugador que está arriba, pero no a alguien a 2 m de altura. No hay hitbox de arma, línea de visión ni memoria: en una sala abierta es suficiente y fácil de testear.

### Combate del jugador

- `attack` (clic izquierdo) dispara un bate; `shove` (clic derecho) dispara un empuje. Sin buffering de input: cada click es un intento.
- `PlayerCombat` valida stamina y cooldown, anima el bate con un `Tween` y agenda el golpe activo.
- `MeleeArc` es lógica pura: recibe origen, forward, radio, semiángulo, máximo de objetivos y candidatos; devuelve los objetivos ordenados por distancia, solo dentro del arco. El bate golpea hasta 3; el empuje hasta 5.
- La selección usa distancia horizontal (XZ) y una tolerancia vertical de 1,2 m entre los pies del jugador y los del zombie. La altura de la cámara no cambia el alcance: el arco se calcula desde el jugador y el bate se dibuja a la altura del pecho. Así el bate llega a la plataforma de 0,8 m y no a una torre de 2 m.
- Se elimina `CrateHigh` del graybox: la caja baja queda como cobertura y la altura máxima jugable es la plataforma de 0,8 m. Evita un refugio inalcanzable que rompa la presión de la horda.
- El daño y el knockback se aplican en el instante activo del swing. Si el zombie murió antes, se ignora.
- Si no hay stamina suficiente, el golpe no sale y la barra de stamina parpadea.
- El bate se ve como una caja alargada en el hombro del jugador, visible en primera y tercera persona. No hay viewmodel separado en MVP-0.

### Stats del jugador

`SurvivalStats` es un nodo del jugador con salud, stamina y señales `health_changed`, `stamina_changed`, `damaged` y `died`.

- Salud 100, sin regeneración. Al llegar a 0 emite `died` una sola vez.
- Stamina 100, regeneración 20/s tras 0,8 s sin gastar.
- Sprint drena 12/s solo si el jugador corre y se mueve en piso; el controlador lo informa cada frame de física.
- El daño de zombie pasa por `damage(amount)`; el HUD escucha `damaged` para el flash rojo.

### Feedback de impacto

- **Flash del zombie:** el material se aclara 0,08 s al recibir un golpe.
- **Knockback + stagger:** el bate empuja 4,5 m/s y aturde 0,25 s; el empuje 8 m/s y 0,6 s.
- **Hitstop:** 0,04 s a `Engine.time_scale = 0.1` cuando el golpe conecta. Es un export que los tests desactivan.
- **Flash de daño:** overlay rojo breve en el HUD.
- **Sin audio en MVP-0:** se anota como carencia conocida y se evalúa tras el playtest.

### HUD y pantalla de fin

- Abajo a la izquierda: barras de salud y stamina con etiquetas.
- Arriba a la derecha: reloj `HH:MM` y `Night 1`.
- Centro: punto de mira pequeño.
- Overlay de daño a pantalla completa, breve y sutil.
- Pista de controles al inicio: WASD, Shift, clic izquierdo, clic derecho y C; se oculta a los 8 s o con el primer input.
- Panel de fin: título ("You died." / "You survived the night."), botón de reinicio, botón de salir. También reinicia con `R`.
- Todos los textos visibles, incluida la pista, pasan por `tr()` con claves en inglés.
- El HUD vive en un `CanvasLayer` con `process_mode = ALWAYS` para responder con el árbol pausado.

### Iluminación

`DayNightLighting` conecta el reloj con la `DirectionalLight3D` y el `Environment`:

- Factor de luz: 1 entre 08:00 y 17:00; baja de 17:00 a 20:00; 0 de 20:00 a 06:00; sube de 06:00 a 08:00.
- Energía del sol: 0,05 → 1,0. Ambiente: 0,12 → 0,6. Fondo del cielo: 0,05 → 1,0.
- Color del sol: cálido de día, azulado de noche.
- La partida arranca a las 18:00, en pleno oscurecer, así que la primera oleada ya se juega con luz cambiante.

### Sala

Se mantiene la geometría actual: escalones, plataforma de 0,8 m, pilares y caja baja. Se elimina `CrateHigh`, la caja que corona la pila a 2 m: sería un refugio fuera del alcance vertical y rompería la presión. Los seis puntos de spawn van en los bordes y esquinas, a más de 4 m del jugador.

### Colisiones y capas

| Capa | Uso |
|---|---|
| 1 | Jugador |
| 2 | Mundo (sala, props) |
| 4 | Zombies |

- Jugador: `collision_layer = 1`, `collision_mask = 6` (mundo + zombies).
- Zombie: `collision_layer = 4`, `collision_mask = 3` (mundo + jugador).
- Los zombies no colisionan entre sí; la separación evita que se apilen y el movimiento no se traba.
- El step-up se extrae a `StepClimber` y lo comparten jugador y zombie.

### Estructura de archivos

```
game/
  core/
    game_session.gd        (nuevo) estado PLAYING/ENDED, resultado
    day_night_lighting.gd  (nuevo) luz y ambiente por hora
    step_climber.gd        (nuevo) step-up compartido
  survival/
    survival_stats.gd      (nuevo) salud, stamina, señales
  combat/
    melee_arc.gd           (nuevo) selección pura de objetivos
    player_combat.gd       (nuevo) input, cooldown, stamina, golpes
  zombies/
    wave_plan.gd           (nuevo) agenda de oleadas
    horde_director.gd      (nuevo) spawns y oleadas
    zombie.gd              (nuevo) IA, ataque, daño, muerte
    zombie.tscn            (nuevo)
  ui/
    hud.gd / hud.tscn      (nuevos) barras, reloj, crosshair, fin
  main.gd                  (nuevo) composición y fin de partida
  main.tscn                (modificado)
  levels/
    graybox_room.tscn      (modificado: se quita CrateHigh)
  player/
    player.tscn            (modificado: stats, combate, bate)
    player_controller.gd   (modificado: máscara, sprint, step helper)
project.godot              (modificado: attack, shove, restart)
tests/
  unit/test_survival_stats.gd
  unit/test_melee_arc.gd
  unit/test_wave_plan.gd
  unit/test_game_session.gd
  unit/test_day_night_lighting.gd
  integration/test_combat_scene.gd
  integration/test_zombie_scene.gd
```

## Números de partida

Todos son exports; estos son los valores iniciales, no una verdad final.

| Parámetro | Valor |
|---|---|
| Salud del jugador | 100 |
| Stamina del jugador | 100 |
| Regeneración de stamina | 20/s tras 0,8 s sin gastar |
| Drenaje de sprint | 12/s |
| Daño del bate | 40 |
| Coste de stamina del bate | 16 |
| Alcance del bate | 2,4 m, ±65°, máx. 3 objetivos |
| Knockback / stagger del bate | 4,5 m/s / 0,25 s |
| Coste de stamina del empuje | 24 |
| Alcance del empuje | 2,6 m, ±55°, máx. 5 objetivos |
| Daño del empuje | 5 |
| Knockback / stagger del empuje | 8 m/s / 0,6 s |
| Hitstop | 0,04 s a time_scale 0,1 |
| Vida del zombie | 100 (3 golpes de bate) |
| Velocidad del zombie | 4,2 m/s ±8 % |
| Rango de ataque del zombie | 1,5 m |
| Windup del zombie | 0,5 s |
| Daño del zombie | 12 |
| Cooldown del zombie | 1,2 s |
| Separación entre zombies | radio 1,0 m, peso 1,5 |
| Noche | 18:00 → 06:00, 600 s/día = 5 min |
| Oleadas | 3/3/2/2 a las 18/20/22/00 |

El zombie es apenas más rápido que el paso del jugador (4,0 m/s) y mucho más lento que el sprint (7,0 m/s): caminar no alcanza para escapar, así que la stamina y el empuje son la herramienta real de espacio.

## Testing

### Unitarios

- `SurvivalStats`: valores iniciales, daño, muerte única, gasto de stamina, rechazo por stamina insuficiente, delay y regeneración, drenaje de sprint, reset.
- `MeleeArc`: objetivo al frente, objetivo detrás excluido, fuera de radio excluido, límite de objetivos y orden por distancia, ángulo límite, objetivo a 0,8 m de altura incluido y a 2 m excluido.
- `WavePlan`: tamaño por hora, total 10, horas sin oleada.
- `GameSession`: arranca en PLAYING; hora 5 no termina; hora 6 termina en SURVIVED; muerte termina en DIED; no hay doble emisión.
- `DayNightLighting`: factor 1 al mediodía, 0 de noche, valores intermedios en el crepúsculo y el amanecer.

### Integración

- `test_combat_scene`: jugador frente a un zombie; el bate baja la vida del zombie y gasta stamina; un zombie detrás no recibe daño.
- `test_zombie_scene`: el zombie reduce distancia con el jugador; con windup corto, le baja la salud; al morir sale del grupo y desactiva colisiones.
- El hitstop se desactiva en tests para no ensuciar `Engine.time_scale`.
- El árbol no se pausa dentro de GUT: `GameSession` se prueba como lógica pura; el pause real se verifica en playtest.

### Manual

Playtest de 5 minutos con checklist en `docs/playtests/`: legibilidad del golpe, cleave, empuje, stamina, presión de horda, legibilidad nocturna, muerte y reinicio. Se anotan qué funcionó, qué confundió y qué se corta.

## Riesgos

- **Sin navmesh, un zombie se traba en un pilar o en la plataforma.** Mitigación: sala abierta, slide, separación y step-up compartido. Si aparece en playtest, se añade un breadcrumb mínimo al jugador; no se adelanta navmesh.
- **Tuning eterno.** Los números son muchos; se ajustan de a pocos por sesión (máximo 3 knobs) y se prioriza el feel sobre el balance fino.
- **La noche queda vacía después de la última oleada.** Se puede mover la última oleada a las 02:00 o subir el total; es un knob del `WavePlan`.
- **Sin audio, los golpes pueden sentirse sordos.** Es una carencia aceptada de MVP-0; el playtest dirá si el feedback visual alcanza. El audio entra en MVP-1.
- **El hitstop ensucia tests o el fin de partida.** Es un export, se desactiva en tests y `Main` restaura `Engine.time_scale = 1` al terminar.
- **La pausa del árbol y GUT no se llevan bien.** La lógica de sesión se testea pura; el pause se valida a mano.

## Decisiones del builder (revisables)

- Noche de 5 minutos con el reloj actual, sin tocar `GameClock`.
- 10 zombies en 4 oleadas, no respawn infinito.
- Golpes y ataques por distancia horizontal con 1,2 m de tolerancia vertical; se quita `CrateHigh`.
- Pista de controles en pantalla, no solo barras.
- Playtest de MVP-0 local, en la máquina del desarrollador; export a Windows en MVP-1.
- Sin audio en MVP-0.
- Textos por `tr()` en inglés, sin CSV todavía.
- Steering directo, sin navmesh.
- Pausa del árbol para el fin de partida.
- Zombies sin colisión entre sí; separación por steering.
- Hitstop incluido pero desactivable.

## Lo que queda al builder

- Layout exacto del HUD y del panel de fin.
- Duración y copy de la pista de controles.
- Forma y animación graybox del bate y del zombie.
- Coordenadas finas de los seis puntos de spawn.
- Curvas de los tweens y tiempos de feedback.
- Organización y nombres finales de los tests.
- Ajuste de números tras el playtest.
