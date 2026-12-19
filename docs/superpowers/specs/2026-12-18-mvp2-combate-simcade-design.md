# Diseño — MVP-2 "Combate simcade y desmembramiento"

- **Estado:** aprobado
- **Fecha:** 2026-12-18
- **Aprobado:** 2026-12-18
- **Hito:** MVP-2
- **Intent:** [`../../../docs/intent/zombar.md`](../../../docs/intent/zombar.md)
- **Spec del MVP:** [`../../../spec/SPEC-mvp.md`](../../../spec/SPEC-mvp.md)
- **Capability map:** [`../../../spec/capability-map.md`](../../../spec/capability-map.md)
- **Guías de arte:** [`../../../docs/art/README.md`](../../../docs/art/README.md)
- **Base:** MVP-0 "La horda" + MVP-1 corte A "La casa navegable" (aprobados)

## Intención

MVP-0 respondió que pegarle a una horda con un bate se siente bien dentro de un enfoque arcade. MVP-2 cambia la pregunta: **¿el combate puede ser más físico y táctico sin volverse un simulador?** El jugador debe leer cada zombie, elegir dónde y con qué golpear, administrar stamina y munición, y aceptar que un cuerpo roto sigue siendo una amenaza hasta que se remata la cabeza.

El desmembramiento no es un efecto cosmético: cambia la amenaza. Un zombie sin piernas se arrastra; uno sin brazos solo muerde cuando lo tenés encima; uno con la cabeza intacta y la salud agotada queda tullido, no desaparece y obliga a gastar tiempo, stamina o munición en rematarlo. La puntería define la zona del cuerpo, las armas tienen roles distintos por alcance y cantidad de objetivos, y el inventario es mínimo: un arma melee, un arma a distancia y munición contada.

MVP-2 también es el hito donde entra el arte modular propio: el desarrollador modela en Blender el zombie desmembrable y las cinco armas; el agente aporta placeholders, integración GLB y guías en `docs/art/`. Las guías ya permiten empezar a modelar en paralelo a la aprobación de este documento.

## Éxito

1. Un golpe de bate a un solo zombie hace daño completo; al golpear varios, el daño cae por objetivo extra y el coste de stamina sube con la cantidad de objetivos golpeados (golpear 5 cuesta y rinde distinto que golpear 3).
2. La mira decide la zona: el rifle con un ray exacto, la escopeta con un cono de perdigones que pueden dar en zonas distintas, el melee a la altura del swing, y el cleave aplica la caída de daño por objetivo.
3. Perder ambas piernas deja al zombie arrastrándose y mordiendo al llegar; perder ambos brazos lo deja mordiendo solo de cerca; la salud a 0 con cabeza intacta lo deja tullido, persistente y peligroso si el jugador se acerca; destruir la cabeza lo mata seguro.
4. El remate de un tullido cuesta tiempo, stamina o munición: una vez en el suelo no desaparece solo y hay que ir a la cabeza.
5. Las cinco armas (bate, arma filosa, lanza, escopeta y rifle) se sienten y se usan distinto por alcance, objetivos y zona, no solo por daño.
6. El inventario restringido funciona: un arma melee, un arma a distancia y munición contada en el HUD, con recarga, intercambio y recogida de armas y munición.
7. El combate funciona con el zombie modular placeholder (10 piezas y hitboxes por zona) y con los GLB del usuario cuando estén disponibles, sin reescribir lógica.
8. `./tools/check.sh` verde, con tests nuevos de zonas, desmembramiento, cleave, armas, inventario, recarga y proyectiles.
9. El desarrollador quiere jugar otra noche y puede explicar qué arma/zona usó y por qué.
10. Los cortes B–D de MVP-1 siguen su curso: MVP-2 no implementa puertas, ventanas, cortinas, barricadas, soga ni prop destructible.

## Alcance

### Dentro

- **Cuerpo modular y zonas:** 6 zonas (`HEAD`, `TORSO`, `ARM_L`, `ARM_R`, `LEG_L`, `LEG_R`) con hitboxes propias separadas de la cápsula física; cabeza, torso, brazos y piernas como piezas separadas; desprendimiento de brazos, piernas y cabeza.
- **Daño por zona:** multiplicadores vitales por zona, vida de pieza y multiplicador de desmembramiento por arma.
- **Estados y amenaza:** sin piernas se arrastra; sin brazos muerde de cerca; salud a 0 con cabeza intacta queda tullido; cabeza destruida muere; tullidos persistentes que muerden al pasar cerca.
- **Combate melee:** `MeleeArc` con arco, alcance, línea de visión y altura de swing; cleave con caída de daño y coste de stamina por objetivo extra.
- **Armas:** bate, arma filosa (hacha o machete), lanza, escopeta y rifle, con datos por arquetipo y roles diferenciados.
- **Armas a distancia:** ray exacto del rifle; cono de perdigones de la escopeta; dispersión y caída por distancia; recarga; cargador y reserva.
- **Inventario restringido:** slot melee, slot a distancia, munición por tipo con topes, arma activa, recogida e intercambio (el arma vieja queda en el piso), munición en pickups.
- **HUD:** armas equipadas, arma activa, munición `cargador / reserva`, estado de recarga, prompt de recogida, pista de controles actualizada.
- **Arte placeholder modular:** zombie placeholder con esqueleto de huesos estándar Mixamo, 10 mallas nombradas y hitboxes por zona; armas placeholder con dimensiones de las guías.
- **Integración GLB:** contrato para reemplazar placeholders por `zombie_modular.glb` y las cinco armas cuando el usuario los entregue; Mixamo primero, animaciones propias después; clips faltantes usan respaldo procedural.
- **Ubicación de pickups:** las cinco armas y cajas de munición son obtenibles en una noche en la casa/patio.
- **Tests y playtest:** unitarios de lógica pura, integración de zonas/desmembramiento/inventario/HUD, playtest manual con checklist.

### Fuera

- Crafting, construcción, mejora de armas, durabilidad.
- Inventario ampliado: mochilas, fundas, bolsas de munición, riñonera, rejilla, peso.
- Más armas que las cinco listadas; arcos, ballestas, armas arrojadizas.
- Arte final del entorno; la casa y los props siguen en graybox/CC0.
- Animaciones propias en la primera pasada; Mixamo es la primera etapa. El modelo handmade del zombie y las armas sí entra cuando el usuario lo entregue.
- Ragdoll completo; los despojos son piezas simples sin colisión que bloqueen.
- Gore realista, sangre líquida, decals, desmembramiento parcial por segmento (codo/rodilla).
- Puertas, ventanas, cortinas, barricadas, soga, prop destructible (MVP-1 B/C).
- Guardado, hambre/sed/sueño, mundo abierto, multijugador.
- SFX nuevos: se reutiliza lo que exista de MVP-1; no bloquea MVP-2.

### Anti-goals

- **Zonas decorativas:** que pegarle a la cabeza o a una pierna dé igual que pegarle al torso.
- **Desmembrar es cosmético:** que perder brazos o piernas no cambie la amenaza.
- **Tullidos que se esfuman:** tullidos que desaparecen solos o dejan de ser peligrosos sin remate.
- **Arma dominante:** una sola arma que sirva para todo (alcance, multitudes y desmembramiento).
- **Inventario RPG:** mochilas, rejillas, peso o crafting colándose en MVP-2.
- **Simulador:** heridas localizadas médicas, balística real, física de telas o ragdoll completo.
- **Scope creep:** features de MVP-1 B/C o armas extra dentro de MVP-2.

## Restricciones

- Godot 4.8 estable, GDScript tipado, tabs, renderer Forward+; sin addons ni dependencias nuevas.
- ~10 h/semana; MVP-2 se divide en cortes pequeños (ver roadmap) y cada uno necesita su plan y playtest.
- Texto visible solo por `tr()`, claves en inglés; documentación en español.
- Tests GUT verdes antes de cada commit; `./tools/check.sh` es el gate. Ningún test se borra o silencia para llegar a verde: los tests existentes se adaptan a las reglas nuevas.
- La IA de zombie sigue usando `NavigationAgent3D`/`NavigationService` como hoy; el cuerpo modular no rompe navegación, pozo, links ni `TRAPPED`/`FALL`/`TRAVERSE`.
- Los GLB propios son assets originales (MIT). Los rigs/clips de Mixamo son de terceros: se anotan en `THIRD_PARTY_NOTICES.md` y no se relicencian como MIT.
- MVP-2 se implementa sobre `main` cuando el usuario lo decida; el orden recomendado es terminar MVP-1 B → C → D y después MVP-2 A → B → C. El modelado en Blender puede empezar ya con las guías de `docs/art/`.

## Enfoques considerados

### Detección de zonas y cuerpo modular

#### 1. Hitboxes por pieza sobre huesos + cápsula física separada (elegido)

El `CharacterBody3D` conserva su cápsula para choques y navegación. La malla modular y las hitboxes por zona (`Area3D` en una capa propia) cuelgan de los huesos del esqueleto (huesos estándar Mixamo). Las armas consultan el espacio físico con rayos para las zonas; el melee elige zona por altura de swing y arco.

- **A favor:** zonas precisas aunque el zombie esté en T-pose, caminando, arrastrándose o tullido; no rompe navegación ni colisiones existentes; el mismo contrato sirve para el placeholder y para el GLB de Mixamo; el desprendimiento es desactivar hitboxes y ocultar mallas.
- **En contra:** hay que atar hitboxes a huesos y calibrar formas; los nombres de huesos Mixamo pasan a ser parte del contrato de arte (ya documentado en `docs/art/`).

#### 2. Una cápsula y zonas por altura del impacto

Estimar la zona con el `y` del impacto contra una única cápsula.

- **A favor:** casi cero trabajo de rig.
- **En contra:** no distingue brazos extendidos, no funciona bien con cuerpos arrastrándose o tullidos, no permite desprender piezas reales. Se descarta.

#### 3. Ragdoll con `PhysicalBone3D` y desmembramiento físico

Física completa en cada pieza al morir o desprender.

- **A favor:** vistoso.
- **En contra:** inestable con agentes de navegación, coste de tuning alto y fuera de presupuesto; los despojos simples alcanzan para leer el desmembramiento. Se descarta para MVP-2.

### Armas y resolución de combate

#### 1. Catálogo de datos + resolvedor por tipo + `Loadout` puro (elegido)

`WeaponCatalog` define los cinco arquetipos con datos; `MeleeArc`/resolvedor de swing y `SpreadCone`/rayos cubren melee y distancia; `Loadout` es lógica pura de slots y munición; `PlayerCombat` orquesta input, cooldowns, stamina, recarga y presentación.

- **A favor:** números tuneables en un lugar; lógica pura testeable sin escena; añadir variantes futuras es barato; mantiene el patrón de `WavePlan`/`MeleeArc`.
- **En contra:** una capa de indentación más entre input y aplicación de daño.

#### 2. Una subclase/escena por arma

Cada arma es un nodo con su propio script.

- **A favor:** comportamiento muy específico por arma.
- **En contra:** cinco scripts con duplicación de cooldown, stamina, swing y recarga; más scenes y tests repetidos. Se descarta.

#### 3. Extender los números actuales sin zonas

Reutilizar el arco actual y solo cambiar daño y coste.

- **En contra:** no cumple la intención confirmada (zonas, sniper/escopeta, desmembramiento). Se descarta.

### Inventario

#### 1. Loadout de dos ranuras + munición por tipo (elegido)

Un slot melee, un slot a distancia y contadores de munición con tope. Recoger un arma con slot ocupado intercambia y deja la vieja en el piso.

- **A favor:** es exactamente el alcance confirmado; simple de entender y de testear; no cierra la puerta a un inventario ampliado en V1.
- **En contra:** menos “coleccionable”; aceptado.

#### 2. Inventario de rejilla o mochila

- **En contra:** el usuario lo dejó explícitamente fuera de MVP-2. Se descarta.

### Arte

#### 1. Placeholder modular primero + GLB como reemplazo visual (elegido)

La lógica depende de nombres lógicos de piezas, huesos y clips. El placeholder replica ese contrato desde el día uno; cuando llegan los GLB se cambia la parte visual sin tocar reglas.

- **A favor:** desbloquea código y arte en paralelo; el contrato se valida antes de que existan los modelos; la integración es un reemplazo controlado.
- **En contra:** hay que mantener dos visuales (placeholder y GLB) durante la transición; el contrato debe estar bien documentado.

#### 2. Esperar los GLB para implementar

- **En contra:** frena el código a la velocidad del modelado. Se descarta.

**Decisiones:** hitboxes sobre huesos + cápsula separada; catálogo de datos + resolvedores + `Loadout`; loadout de dos ranuras; placeholder modular primero con integración GLB posterior.

## Diseño

### Capas y colisiones

Se conservan las capas actuales y se agregan dos capas por bit:

| Bit (valor) | Uso |
|---|---|
| 1 | Jugador |
| 2 | Mundo (casa, patio, props) |
| 4 | Cuerpo de zombie (`CharacterBody3D`, cápsula) |
| 8 | Pickups interactuables |
| 16 | Hitboxes de piezas de zombie (`Area3D`) |

- **Jugador:** `collision_layer = 1`, `collision_mask = 6` (sin cambios).
- **Zombie:** `collision_layer = 4`, `collision_mask = 3` (sin cambios). La cápsula sigue siendo la que choca con jugador/mundo y la que usan `StepClimber` y `NavigationAgent3D`.
- **Hitboxes:** `Area3D` con `collision_layer = 16`, `collision_mask = 0`; no bloquean movimiento ni se detectan entre sí. Los rayos de arma usan máscara `2 | 16 = 18` con `collide_with_areas = true` (mundo + hitboxes; nunca la cápsula del zombie).
- **Pickups:** `Area3D` (o cuerpo interactuable) en capa 8; el rayo de interacción usa máscara `2 | 8 = 10` y `collide_with_areas = true`; las paredes bloquean la recogida.
- **Línea de visión melee:** rayo contra capa 2 desde la cámara al torso del objetivo; el mundo bloquea el golpe, las hitboxes no.
- **Despojos:** sin capa que bloquee jugador o zombies; como mucho colisionan con el mundo (capa 2) para caer al piso.

### Zonas, piezas y vida

Cada zona lógica mapea a una o más hitboxes y a una o más mallas:

| Zona | Mallas | Huesos de referencia (hitbox) | Vida de pieza | Multiplicador vital | Al agotarse |
|---|---|---|---:|---:|---|
| `HEAD` | `Head` | `Head` | 75 | ×1.25 | Cabeza destruida → muerte |
| `TORSO` | `Torso` | `Spine2` (pecho), `Hips` (pelvis) | — | ×1.00 | No se desprende |
| `ARM_L` | `ArmL_Upper`, `ArmL_Lower` | `LeftArm`, `LeftForeArm` | 45 | ×0.60 | Se desprende el brazo izquierdo |
| `ARM_R` | `ArmR_Upper`, `ArmR_Lower` | `RightArm`, `RightForeArm` | 45 | ×0.60 | Se desprende el brazo derecho |
| `LEG_L` | `LegL_Upper`, `LegL_Lower` | `LeftUpLeg`, `LeftLeg` | 60 | ×0.70 | Se desprende la pierna izquierda |
| `LEG_R` | `LegR_Upper`, `LegR_Lower` | `RightUpLeg`, `RightLeg` | 60 | ×0.70 | Se desprende la pierna derecha |

- **Unidad de extremidad:** cada brazo y cada pierna es una unidad funcional; al agotarse su vida se desprenden sus dos mallas y se desactivan todas las hitboxes de esa zona. La división superior/inferior existe para el rig (codo/rodilla) y para el despojo.
- **Hitboxes:** 11 formas iniciales: 1 cabeza (cápsula/esfera), 2 torso (pecho y pelvis), 4 brazos (superior e inferior por lado) y 4 piernas (muslo y pantorrilla/pie por lado). Tamaños iniciales aproximados: cabeza radio 0,13 m; torso 0,42 × 0,34 × 0,26 m (pecho) y 0,36 × 0,28 × 0,26 m (pelvis); brazos cápsula radio 0,075 m y piernas radio 0,10 m, largos 0,40–0,46 m. Se calibran contra el GLB y el placeholder; no son números de balance.
- **Zombie sin piezas:** las hitboxes de zonas desprendidas se desactivan (no se puede volver a cortar lo que ya no está). El torso y las zonas restantes siguen siendo golpeables.
- **Zombie tullido:** la vida de la cabeza se limita a **20** al entrar en `DOWNED` (ver más abajo).

### Resolución de un impacto

Un impacto llega con: zona, daño base (ya con caída de cleave o de distancia aplicada), multiplicador de pieza del arma, knockback y stagger.

1. Si el zombie está `DEAD`, se ignora.
2. **Daño vital:** `vital = daño_base × multiplicador_vital(zona)` se resta de la salud del cuerpo (100).
3. **Daño de pieza:** si la zona tiene vida de pieza (cabeza, brazos o piernas), `pieza = daño_base × multiplicador_pieza(arma)` se resta de la vida de esa pieza.
4. **Cabeza:** si la zona es `HEAD` y su vida llega a 0, la cabeza se destruye y el zombie muere en el acto, sin importar la salud del cuerpo.
5. **Extremidad:** si la zona es un brazo/pierna y su vida llega a 0, la extremidad se desprende (aunque el cuerpo también haya llegado a 0 en el mismo golpe).
6. **Salud a 0 con cabeza intacta:** si el cuerpo llega a 0 y la cabeza sigue viva, el zombie pasa a `DOWNED` (tullido), no muere. Al entrar, su vida de cabeza se limita a `min(vida actual, 20)`.
7. **Stagger/knockback:** se aplica si el zombie sigue de pie o gateando; los tullidos no reciben knockback (solo flash); los muertos nada.
8. La resolución devuelve un resultado (muerto, tullido, extremidad desprendida, golpe normal) para feedback, tests y HUD.

Un mismo golpe puede desprender una extremidad y dejar tullido al zombie; el orden de arriba garantiza que la cabeza destruida siempre gane a todo lo demás.

### Estados y amenaza del zombie

Se conserva la FSM actual (`CHASE`, `WINDUP`, `RECOVER`, `STAGGER`, `FALL`, `TRAPPED`, `TRAVERSE`, `DEAD`) y se agrega un estado `DOWNED`. La pérdida de extremidades no crea estados nuevos de movimiento: modifica capacidades y parámetros del zombie.

| Situación | Movimiento | Ataque | Notas |
|---|---|---|---|
| Piernas 2, brazos ≥ 1 | Camina (4,2 m/s) | Barrido (`SWIPE`): rango 1,5 m, windup 0,5 s, daño 12, cooldown 1,2 s | Comportamiento actual |
| Piernas 2, brazos 0 | Camina (4,2 m/s) | Mordida (`BITE`): rango 1,0 m, windup 0,35 s, daño 12, cooldown 1,0 s | Solo muerde de cerca |
| Piernas 1 | Cojea: velocidad ×0,45 | El que corresponda por brazos | No usa links de traversal (ventanas) |
| Piernas 0 | Se arrastra: 1,0 m/s | Mordida (`BITE`): rango 1,0 m, windup 0,35 s, daño 12, cooldown 1,0 s | No usa links; sí puede caer al pozo y salir por la rampa (`TRAPPED`) |
| `DOWNED` (tullido) | Inmóvil, sin navegación | Mordida solo si el jugador está a ≤ 1,0 m: windup 0,35 s, daño 12, cooldown 1,0 s | Persistente: no se hunde ni se libera solo; no recibe knockback; su cabeza tiene 20 de vida |

- **Cambios a mitad de estado:** si se desprende una extremidad durante `WINDUP` o `STAGGER`, el estado actual se reevalúa con las capacidades nuevas; si estaba en `TRAVERSE`, se cancela con la misma lógica segura actual (`_cancel_traverse`). Si se desprende una pierna mientras camina, ajusta velocidad y deja de usar links; si se desprenden ambas, la velocidad pasa a la de arrastre y el ataque pasa a `BITE`.
- **Tullido (`DOWNED`):** al entrar se cancela cualquier tween/traverse, se detiene el agente, se desactiva la cápsula física (el cuerpo ya no bloquea como si estuviera de pie) y se conservan sus hitboxes para poder golpearlo. Si entra en `DOWNED` en el aire (por ejemplo durante `FALL`), primero cae al piso con gravedad simple (raycast hacia abajo) y recién ahí se asienta; nunca queda flotando. No usa separación ni cuenta para empujar a otros; sigue en el grupo `zombies` para que lo encuentren los ataques y el filtrado de navegación/separación lo excluye por estado. Permanece en el mundo indefinidamente (la noche tiene 10 zombies, así que el coste está acotado).
- **Remate:** cualquier golpe en `HEAD` sobre un tullido resta a su vida de cabeza (20). Con los números iniciales: bate (24) mata de un golpe; arma filosa (63), lanza (27) y rifle (78) también; un perdigón de escopeta hace 14 a bocajarro (menos con la distancia), así que hacen falta dos perdigones en la cabeza y a corta distancia. Si el tullido recibe golpes en torso o extremidades, no muere.
- **Muerte (`DEAD`):** se desactivan cápsula y hitboxes, sale del grupo `zombies`, se hunde y se libera como hoy.
- **Desmembramiento visual:** al desprender una extremidad o destruir la cabeza se ocultan las mallas correspondientes y se genera un despojo (malla o proxy de la pieza) con caída física simple, sin colisión que bloquee jugador o zombies, con limpieza diferida (por tiempo o tope de despojos activos). Los detalles de snapshot/limpieza quedan al builder.
- **Alineación con navegación:** un zombi que se arrastra mantiene la misma cápsula y agente (radio 0,4, altura 1,8) para no tocar el navmesh; el coste es que su colisión física sigue siendo alta, aceptable en MVP-2. Un tullido no se mueve, así que no necesita agente.

### Daño por zona: melee, rifle y escopeta

#### Regla común de puntería

- La dirección de mira es la de la cámara activa (`-basis.z`), la misma para primera y tercera persona; el ray de arma nace en la cámara y no incluye al jugador (capa 1 fuera de la máscara).
- **Altura de swing melee:** la altura donde la mira cruza la distancia horizontal del objetivo, proyectada desde la altura de ojos del jugador (1,6 m) con el pitch de la cámara, limitada a `[pies + 0,1 m, pies + 2,2 m]`. En tercera persona se usa el pitch de la cámara y la posición del jugador.
- **Selección de zona melee:** para cada zombie dentro de alcance y ángulo, se elige la hitbox activa cuyo centro vertical esté más cerca de la altura de swing, con tolerancia `swing_height_tolerance = 0,35 m`; si ninguna entra en la tolerancia, el swing pasa de largo. El orden de objetivos es por distancia al jugador (el más cercano es el primario). El daño al objetivo `i` (0-based) es `daño_arma × max(1 - caída_por_extra × i, multiplicador_mínimo)`, y la vida de pieza usa ese daño ya reducido. La línea de visión se comprueba contra el mundo (capa 2) desde la cámara al torso del objetivo.
- **Rifle:** un solo ray desde la cámara en la dirección de mira, alcance 60 m; impacta la primera hitbox o pared. Zona = zona de la hitbox golpeada.
- **Escopeta:** `SpreadCone` genera 8 direcciones dentro de un cono de semiángulo 10° alrededor de la mira; cada perdigón hace su propio ray (máscara mundo + hitboxes) y resuelve zona y daño de forma independiente, así que perdigones del mismo disparo pueden dar en zonas distintas o en zombies distintos. El daño de cada perdigón cae con la distancia (100 % hasta 5 m, lineal hasta 35 % a 12 m, piso 35 % hasta 18 m). El knockback y stagger de los perdigones se acumulan por zombie con topes y se aplican una vez al final del disparo.
- **Escopeta y cabeza:** un perdigón que destruye la cabeza mata en el acto; si un perdigón deja tullido al zombie, los perdigones restantes pueden rematarlo si dan en la cabeza (vida de cabeza 20; a bocajarro cada perdigón hace 14, así que hacen falta 2).

#### Cleave, stamina y empujón

- **Inicio del ataque melee:** se exige stamina ≥ coste base del arma; si no, se rechaza y la barra de stamina parpadea (como hoy). El coste base se gasta al iniciar el swing, acierte o falle (como hoy).
- **Coste por objetivos extra:** al resolver el impacto, si el arma golpeó `n` zombies, se drena `coste_extra_por_objetivo × (n - 1)` de stamina, con piso 0 (se usa `drain_stamina`, que además reinicia el delay de regeneración). El daño de cada objetivo usa la caída por índice. Así, un bate que golpea a 5 zombies cuesta 14 + 6×4 = 38 de stamina y reparte 40/30/20/10/8 de daño (multiplicadores 1,00/0,75/0,50/0,25/0,20); a 1 zombie cuesta 14 y hace 40.
- **Empuje (`shove`):** conserva sus números de MVP-0 (daño 5, coste 24, cooldown 0,7 s, radio 2,6 m, ±55°, máx. 5, knockback 8, stagger 0,6) y pasa por `apply_hit` con zona `TORSO` y multiplicador de pieza 0: no desmiembra. Sobre tullidos no aplica knockback ni stagger, solo flash.
- **Hitstop:** se mantiene el hitstop actual para golpes melee que conectan; para escopeta/rifle, el golpe fuerte (rifle o varios perdigones) puede dispararlo con la misma lógica, sin bloquear tests (export desactivable como hoy).

### Catálogo de armas

Datos iniciales, todos tuneables por exports/catálogo:

| Arquetipo | Tipo | Daño | Mult. pieza | Alcance | Ángulo / dispersión | Máx. objetivos | Caída por extra | Coste stamina | Cadencia / cooldown | Cargador | Recarga | Notas |
|---|---|---|---:|---|---|---|---|---|---:|---|---:|---:|---|
| `bat` (bate) | melee | 40 | ×0.6 | 2,4 m | ±65° | 5 | −25 % / extra, piso 20 % | 14 + 6 / extra | 0,45 s | — | — | Cleave amplio, knockback 4,5, stagger 0,25, hit delay 0,08 |
| `blade` (arma filosa) | melee | 35 | ×1.8 | 2,2 m | ±45° | 2 | −40 % / extra, piso 40 % | 14 + 6 / extra | 0,55 s | — | — | Brazo (63 ≥ 45) o pierna (63 ≥ 60) de un golpe; la cabeza en pie requiere 2 (75 > 63). Knockback 3,0, stagger 0,20, hit delay 0,09 |
| `spear` (lanza) | melee | 30 | ×0.9 | 3,4 m | ±18° | 1 | — | 10 | 0,50 s | — | — | Alcance y objetivo único; knockback 2,0, stagger 0,12, hit delay 0,10 |
| `shotgun` (escopeta) | distancia | 14 × 8 perdigones | ×1.0 | 18 m | cono ±10° | — | — | — | 0,85 s | 4 | 2,2 s | Caída 100 %→35 % entre 5 y 12 m; knockback 0,8/perdigón (tope 5,0), stagger 0,08/perdigón (tope 0,30) |
| `rifle` (rifle) | distancia | 65 | ×1.2 | 60 m | exacto (0°) | — | — | — | 0,90 s | 5 | 1,9 s | Ray único; knockback 3,0, stagger 0,20; un disparo a la cabeza destruye la cabeza (78 ≥ 75) |

- **Disparo a distancia:** el gatillo (clic izquierdo con el slot a distancia activo) es hitscan inmediato; consume 1 bala del cargador, aplica cooldown y feedback visual (retroceso/animación procedural). Con cargador vacío no dispara (la munición del HUD parpadea); no recarga sola.
- **Recarga:** `R` con el slot a distancia activo inicia la recarga si hay arma a distancia, bala en reserva y el cargador no está lleno; con el slot melee activo no hace nada. Dura el tiempo del arma y bloquea nuevos disparos mientras tanto; al terminar pasa `min(capacidad - cargador, reserva)` de reserva al cargador. Cambiar de arma cancela la recarga. El estado de cargador vive en el arma del slot; la reserva es por tipo de munición (`shells`, `rounds`) con topes 24 y 30.
- **Cooldown compartido y cambio de arma:** hay un solo enfriamiento de ataque (como hoy), compartido por melee, distancia y empujón; al atacar queda en el cooldown del arma usada (0,7 s para el empujón). Cambiar de arma con `1`/`2` no reinicia ni acorta ese enfriamiento y no tiene cooldown propio, así que alternar armas no permite saltarse la cadencia. Cambiar de arma también cancela la recarga en curso y cualquier golpe melee pendiente de resolverse (el coste base de stamina ya gastado no se devuelve).
- **Roles buscados:** bate = multitudes y control (cleave amplio, knockback, coste creciente); arma filosa = desmembrar y rematar (corta extremidades y cabeza); lanza = alcance seguro y bajo coste a un solo objetivo; escopeta = ráfaga cercana que reparte zonas y desmiembra a bocajarro; rifle = precisión letal a distancia con munición escasa.

### Inventario restringido y pickups

- **Loadout puro:** dos slots (`MELEE`, `RANGED`) con `weapon_id` (vacío permitido) y, para el arma a distancia, su munición en cargador; contadores de reserva `shells` (tope 24) y `rounds` (tope 30); slot activo. Empieza con **bate** en melee (activo), slot a distancia vacío, sin munición.
- **Recoger un arma:** encaja en su slot; si el slot está vacío, entra; si está ocupado, la vieja se intercambia y se deja en el piso, en la posición del pickup recogido, como pickup con la munición que tuviera en su cargador. El arma nueva entra con la munición que traiga el pickup (los pickups colocados en la casa traen cargador lleno). Recoger un arma nunca cambia el slot activo: el jugador equipa el slot nuevo con `1`/`2`.
- **Recoger munición:** suma cantidad a la reserva con tope; si sobra por el tope, el pickup queda en el piso con el resto (no se desperdicia).
- **Cambiar de arma:** `1` equipa melee, `2` equipa a distancia; si el slot destino está vacío, no hace nada. Cambiar cancela una recarga en curso.
- **Interacción:** `E` (acción `interact` existente) con un rayo desde la cámara de hasta 2,5 m (máscara mundo + pickups) recoge el pickup apuntado y muestra el prompt `tr("Pick up %s")` con el nombre del arma/munición. Si dos pickups están apilados, se recoge el más cercano.
- **Armas y munición iniciales en el mundo:** todas las armas son obtenibles en una noche. Ubicación propuesta (el graybox no tiene habitaciones rotuladas; el plan fija coordenadas concretas en zonas equivalentes): arma filosa en la cocina/planta baja; lanza en el patio; escopeta en el dormitorio de planta alta; rifle en el estudio; cajas de munición junto a escopeta/rifle y en el recibidor (una de `shells` y una de `rounds` al menos; cantidades iniciales: +6 `shells` y +10 `rounds` por caja). El bate inicial ya lo tiene el jugador; puede haber un segundo bate como pickup si sirve al testeo.
- **Pickups del mundo:** escena reutilizable con tipo (arma/munición), id, cantidad y cargador; malla placeholder o GLB; sin colisión física que bloquee (capa 8, máscara 0); se orientan/balancean suavemente para ser legibles.

### HUD y controles

- **HUD de loadout:** muestra el arma melee y el arma a distancia del jugador, marca cuál está activa y, si hay arma a distancia, `cargador / reserva` (por ejemplo `4 / 12`). Si no hay arma a distancia, muestra un guion o “—”. Durante la recarga se indica `tr("Reloading…")` o equivalente; con cargador vacío se distingue visualmente. Los nombres visibles de armas salen del catálogo y pasan por `tr()` (`Bat`, `Blade`, `Spear`, `Shotgun`, `Rifle`; si el modelo final es hacha o machete se ajusta la clave visible sin tocar el arquetipo `blade`).
- **Prompt de recogida:** línea breve sobre el crosshair con el nombre del pickup apuntado.
- **Pista de controles:** `tr("WASD move · Shift sprint · LMB attack/shoot · RMB shove · R reload · 1/2 weapon · E pick up · C camera")` (se oculta sola como hoy).
- **Nuevas acciones de input:** `reload` (R), `weapon_melee` (1), `weapon_ranged` (2). `restart` sigue en R para el panel de fin: no colisionan porque el árbol está pausado cuando el panel está visible y HUD escucha `restart` solo con el panel activo. `attack` (clic izquierdo), `shove` (clic derecho), `interact` (E) y `toggle_camera` (C) se reutilizan.
- **Avisos:** sin stamina para el golpe base o cargador vacío → flash en el HUD; recogida → actualización inmediata de armas/munición.

### Cuerpo modular: placeholder, GLB y animaciones

- **Contrato de piezas y huesos:** las 10 mallas (`Head`, `Torso`, `ArmL_Upper`, `ArmL_Lower`, `ArmR_Upper`, `ArmR_Lower`, `LegL_Upper`, `LegL_Lower`, `LegR_Upper`, `LegR_Lower`), la T-pose, escala 1,80 m, ejes y huesos estándar Mixamo están fijados en [`docs/art/`](../../../docs/art/README.md). Las hitboxes se cuelgan de huesos por la tabla de zonas (`Head`, `Spine2`, `Hips`, `LeftArm`, `LeftForeArm`, etc.).
- **Placeholder modular:** un `Skeleton3D` placeholder con huesos estándar Mixamo en T-pose, mallas primitivas nombradas como las definitivas (adjuntas rígidamente a los huesos) y las 11 hitboxes en las mismas zonas. Así el juego valida nombres, zonas, pivotes y desprendimiento antes de que exista el GLB. Posturas procedurales simples para caminar, atacar, gatear (`crawl`), tullido (`downed`) y golpe; sin animación esquelética compleja.
- **Adaptador GLB:** cuando el usuario entregue `assets/models/zombies/zombie_modular.glb`, se instancia bajo el nodo visual del zombie; se localizan las mallas por nombre, el `Skeleton3D` y las hitboxes se cuelgan de los huesos estándar Mixamo. Si el GLB trae `AnimationPlayer` con los clips nombrados de `rig-y-animaciones.md`, se reproducen; si falta un clip, sigue el respaldo procedural. Desprender una zona oculta las mallas de esa zona; el despojo usa la malla/snapshot o un proxy si no hay snapshot.
- **Armas:** cada arquetipo tiene un visual placeholder con las dimensiones aproximadas de `docs/art/armas.md` y un visual GLB cuando exista. El arma activa se ancla al pivote de la cámara (agarre en el origen); los placeholders reproducen swing melee, retroceso de rifle/escopeta y recarga con tweens procedurales. Sin manos/brazos en primera persona.
- **Contrato de visual de zombie:** el nodo de lógica no conoce mallas concretas; habla con un `ZombieVisual` que expone: zonas/huesos para hitboxes, ocultar una zona, soltar despojo, teñir/flash para feedback, y reproducir clip con retorno booleano (si no existe, respaldo procedural).
- **Validación:** al integrar cada GLB se valida en Godot escala, orientación, nombres y clips, y se prueba en el juego que las hitboxes coinciden con las piezas y que el desprendimiento no deja restos visibles. Los assets de Mixamo se anotan en `THIRD_PARTY_NOTICES.md`.

### Flujo de una noche con MVP-2

- `Main` arranca como hoy: reloj a las 18:00, jugador con bate y loadout inicial, oleadas 3/3/2/2, casa y navegación intactas.
- El jugador explora la casa/patio, recoge armas y munición, elige melee o a distancia con `1`/`2`, recarga con `R` y dispara/golpea con clic izquierdo; clic derecho sigue siendo empujón.
- Los zombies caminan, atacan, caen al pozo, salen por la rampa y usan la ventana como hoy; al recibir daño por zona pierden extremidades o quedan tullidos según las reglas; los tullidos quedan en el mundo hasta que se los remata.
- El fin de noche (amanecer) y la muerte del jugador se conservan. Al reiniciar se recarga la escena: loadout, pickups, zombies y reloj vuelven al estado inicial.

### Estructura de archivos propuesta

```
game/
  combat/
    weapon_catalog.gd         (nuevo) datos de los 5 arquetipos
    cleave.gd / hit_math.gd   (nuevo, puro) caída de daño, coste extra, altura de swing
    spread_cone.gd            (nuevo, puro) direcciones de perdigones
    melee_arc.gd              (modificado) selección con zona por altura y LOS
    loadout.gd                (nuevo, puro) slots, arma activa, munición, recarga
    player_combat.gd          (modificado) input, stamina, armas, recarga, aim ray
    pickup_interactor.gd      (nuevo, o dentro de PlayerCombat) rayo de interacción
  pickups/
    pickup.gd                 (nuevo) datos y recogida
    pickup.tscn               (nuevo) escena reutilizable
  zombies/
    zombie.gd                 (modificado) apply_hit, zonas, DOWNED, capacidades
    zombie.tscn               (modificado) skeleton placeholder + visual + hitboxes
    zombie_visual.gd          (nuevo) contrato visual / adaptador placeholder-GLB
    zombie_hitbox.gd          (nuevo) zona por hitbox
    limb_chunk.gd             (nuevo) despojo con caída y limpieza
  player/
    player.tscn               (modificado) pivote de arma/visual
  ui/
    hud.gd / hud.tscn         (modificado) loadout, munición, recarga, prompt
  main.gd / main.tscn         (modificado) pickups en casa/patio, bind del HUD
assets/
  models/zombies/zombie_modular.glb   (cuando el usuario lo entregue)
  models/weapons/{bat,blade,spear,shotgun,rifle}.glb
project.godot                 (modificado) acciones reload, weapon_melee, weapon_ranged
tests/
  unit/test_weapon_catalog.gd, test_cleave.gd, test_spread_cone.gd, test_loadout.gd,
       test_melee_arc.gd (adaptado), test_hit_zones.gd
  integration/test_combat_zones.gd, test_dismemberment.gd, test_pickups.gd,
       test_combat_scene.gd, test_zombie_scene.gd, test_zombie_navigation.gd,
       test_main_scene.gd, test_house_scene.gd, test_player_scene.gd (adaptados)
docs/playtests/2026-...-mvp2-...md  (plantilla y resultado del playtest)
```

Los nombres exactos de archivos y helpers son propuesta del builder; el contrato de datos y comportamiento es el de este documento.

## Números de partida

| Parámetro | Valor |
|---|---|
| Salud del cuerpo de zombie | 100 |
| Vida de pieza | Cabeza 75 · brazos 45 · piernas 60 · torso — |
| Multiplicador vital | Cabeza ×1.25 · torso ×1.0 · brazos ×0.6 · piernas ×0.7 |
| Vida de cabeza al quedar tullido | 20 |
| Velocidad zombie | 4,2 m/s (cojera ×0,45; arrastre 1,0 m/s) |
| Barrido zombie | rango 1,5 m, windup 0,5 s, daño 12, cooldown 1,2 s |
| Mordida zombie | rango 1,0 m, windup 0,35 s, daño 12, cooldown 1,0 s |
| Separación entre zombies | radio 1,0 m, peso 1,5 (tullidos excluidos) |
| Bate | 40 daño, pieza ×0.6, 2,4 m, ±65°, 5 objetivos, caída 25 %/extra piso 20 %, stamina 14 + 6/extra, cooldown 0,45 s |
| Arma filosa | 35 daño, pieza ×1.8, 2,2 m, ±45°, 2 objetivos, caída 40 %/extra piso 40 %, stamina 14 + 6/extra, cooldown 0,55 s |
| Lanza | 30 daño, pieza ×0.9, 3,4 m, ±18°, 1 objetivo, stamina 10, cooldown 0,50 s |
| Escopeta | 8 perdigones × 14, pieza ×1.0, 18 m, cono ±10°, caída 100 %→35 % entre 5 y 12 m, cooldown 0,85 s, cargador 4, recarga 2,2 s |
| Rifle | 65 daño, pieza ×1.2, 60 m, exacto, cooldown 0,90 s, cargador 5, recarga 1,9 s |
| Empujón | 5 daño, pieza ×0, coste 24, cooldown 0,7 s, 2,6 m, ±55°, máx. 5, knockback 8, stagger 0,6 |
| Tolerancia de altura melee | 0,35 m |
| Munición máxima | `shells` 24 · `rounds` 30 |
| Cajas de munición | +6 `shells` · +10 `rounds` |
| Distancia de interacción | 2,5 m |
| Capas | 1 jugador · 2 mundo · 4 cuerpo zombie · 8 pickups · 16 hitboxes |
| Horda y noche | Sin cambios: 10 zombies, oleadas 3/3/2/2, 18:00→06:00 en 5 min |

## Testing

### Unitarios

- **Catálogo y matemática de armas:** daño por índice de cleave (1 a 5 objetivos de bate: 40/30/20/10/8), coste total por cantidad de objetivos (14/20/26/32/38), piso de daño, valores de cada arquetipo.
- **Altura de swing:** la altura proyectada desde la mira elige la zona esperada según distancia y pitch; clamping a límites del cuerpo; sin zona dentro de tolerancia → fallo.
- **`MeleeArc`:** objetivos dentro/fuera de arco, alcance y LOS; orden por distancia; límite de objetivos; adaptación de los tests actuales sin perder cobertura.
- **`SpreadCone`:** 8 direcciones dentro del semiángulo, distribución reproducible con RNG sembrado, direcciones no nulas; caída de daño por distancia (100 % a 5 m, 35 % a 12 m y más).
- **`Loadout`:** carga inicial; recoger arma en slot vacío; recoger arma no cambia el slot activo; intercambio devuelve el arma vieja con su cargador; munición con topes y resto; cambio de slot y slot vacío; recarga solo con el slot a distancia activo, completa/parcial/sin reserva/cargador lleno; consumo de bala y recarga bloqueada durante el proceso.
- **Reglas de daño puras (si se extraen a helper):** multiplicadores vitales, vida de pieza, orden cabeza→cuerpo→extremidad, tope de cabeza del tullido.

### Integración

- **Zonas con rifle/escopeta:** jugador y zombie placeholder en un escenario de prueba; el rifle apuntado a cabeza, torso, brazo y pierna golpea la zona correcta; una pared bloquea el ray; una escopeta con semilla fija reparte perdigones en más de una zona de un mismo zombie (o en zonas distintas según geometría).
- **Melee por zonas:** con el pitch apuntando a cabeza/torso/piernas, el golpe elige la zona correspondiente; el arco golpea a varios y aplica caída y coste extra de stamina; una pared bloquea el golpe; sin stamina base se rechaza.
- **Desmembramiento:** el arma filosa desprende un brazo/pierna de un golpe y oculta sus mallas/hitboxes; perder ambas piernas pasa a arrastre (velocidad y mordida, sin links); perder ambos brazos pasa a mordida (rango y windup); el tullido se queda inmóvil y no se libera tras esperar; muerde al jugador cerca; un golpe de bate en la cabeza lo remata; dos perdigones de escopeta en la cabeza lo rematan; cabeza destruida por rifle mata al instante; daño al torso hasta 0 deja tullido, no muerto.
- **Armas y munición:** disparar consume bala y respeta cooldown; cargador vacío no dispara; recargar pasa reserva a cargador y bloquea disparo; recargar con el slot melee activo no hace nada; cambiar de arma cancela recarga y golpe pendiente pero no reinicia el cooldown compartido; recoger arma con slot ocupado deja pickup con el cargador viejo; recoger munición respeta tope y deja resto.
- **Presentación:** HUD refleja armas, activa, `cargador / reserva` y recarga; el prompt aparece al apuntar a un pickup; el rayo de interacción respeta distancia y paredes.
- **Regresiones:** zombis siguen cayendo al pozo, saliendo por la rampa, subiendo escaleras, usando la ventana (si tienen piernas) y cruzando `TRAVERSE`; un zombie sin piernas no atraviesa links; el flujo de fin de noche/muerte y reinicio sigue funcionando; `main.tscn` arranca con pickups y HUD actualizado.
- Los tests que hoy asumen “salud 0 = muerte” o “muerte al tercer golpe de bate” se actualizan a las reglas nuevas; no se elimina cobertura.

### Manual

Playtest de una noche completa (5 min) con checklist en `docs/playtests/`:

- Se distingue golpear cabeza/torso/brazos/piernas con rifle, escopeta, bate, arma filosa y lanza.
- El bate a 1 objetivo pega fuerte; a 3 y a 5 se nota la caída y el coste de stamina.
- Cortar brazos/piernas cambia la amenaza: se arrastra, muerde de cerca; sin brazos solo muerde.
- Un zombie con salud 0 queda tullido, no desaparece, muerde si pasás cerca y se remata en la cabeza (tiempo/stamina/munición).
- Cabeza destruida = muerte inmediata.
- Las cinco armas se usan para cosas distintas; no hay una que lo haga todo.
- Inventario: recoger/intercambiar armas, recoger munición, recargar con R, cambiar con 1/2, ver contadores en HUD.
- 10 zombies + perdigones + despojos mantienen 60 FPS objetivo (30 FPS mínimo).
- La noche se puede jugar y terminar; las interacciones de MVP-1 corte A siguen funcionando.
- Feedback libre: qué confundió, qué se corta, qué número se ajusta.

## Riesgos y mitigaciones

- **Hitboxes desalineadas con el rig/GLB:** contrato de nombres y huesos Mixamo en `docs/art/`, placeholder con el mismo esqueleto, hitboxes centralizadas en un helper, validación manual y test de integración con el placeholder; al integrar el GLB se recalibran formas/offsets.
- **Rayos de arma golpean la cápsula o el jugador:** capas separadas y máscara `2 | 16`; test de integración que dispara y comprueba que solo devuelve hitboxes/paredes.
- **Área no detectada por rayos:** `collide_with_areas = true` en las consultas; test temprano que falla si no se activa; queda en el plan.
- **Melee a través de paredes:** LOS contra capa 2 y test de pared.
- **Estados raros al desprender en medio de `WINDUP`/`TRAVERSE`/`FALL`:** capacidades derivadas en un solo lugar, cancelación segura y tests de transición; el navmesh no cambia.
- **Tullidos acumulados o sin fin:** la noche tiene 10 zombies como máximo; el tullido no usa navegación ni separación, así que el coste es bajo; test de persistencia con timeout.
- **Desequilibrio de armas:** tabla inicial explícita; tuning después del playtest con pocos knobs por sesión; el arma filosa no debe ser la respuesta a distancia y el rifle paga con munición escasa y cadencia.
- **Scope creep de inventario/crafting:** solo dos slots y munición por tipo; cualquier otra cosa va a “Fuera”.
- **Arte bloqueando código:** placeholder modular primero; GLB reemplaza visual sin tocar la lógica; las guías permiten modelar en paralelo.
- **Mixamo (escala/orientación/licencia):** trampas documentadas en las guías; créditos en `THIRD_PARTY_NOTICES.md`; animaciones propias reemplazan clips más adelante sin cambiar nombres.
- **Tests existentes rotos por el cambio de reglas:** se actualizan expectativas con TDD; nunca se silencia ni borra un test.

## Decisiones del builder (revisables)

- Tamaños, offsets y rotaciones exactos de las 11 hitboxes; tolerancia de altura 0,35 m y calibración tras playtest.
- Forma del esqueleto placeholder y posturas procedurales (caminar, ataque, arrastre, tullido, golpe).
- Mecanismo del despojo (snapshot de malla o proxy) y tope/tiempo de limpieza.
- Coordenadas exactas de pickups y su malla placeholder; cajas extra de munición si el playtest lo pide.
- Nombres de helpers/archivos y forma del catálogo (constantes o Resources).
- Layout exacto del panel de loadout y del prompt.
- Si el arma filosa final es hacha o machete: el arquetipo y los números son `blade`; la elección de modelo queda para el desarrollador y el nombre visible se ajusta por `tr()`.
- Respuesta exacta (visual) del HUD al cargador vacío y a la recarga.

## Lo que queda al builder

- Detalles de implementación de hitboxes sobre `BoneAttachment3D`, transforms locales y calibración con el GLB.
- Cómo extraer/snapshotear mallas para despojos cuando el GLB esté integrado.
- Cronograma fino de cortes y tareas (se hace en el plan de cada corte).
- Ajustes de números posteriores al playtest.

## Impacto en la documentación existente (al aprobar)

- Actualizar `spec/SPEC-mvp.md` para reflejar MVP-2: armas a distancia y inventario restringido pasan a MVP-2; el inventario ampliado y el mundo abierto siguen en V1/futuro; nuevos criterios de éxito de MVP-2.
- Actualizar `spec/capability-map.md` con los módulos de MVP-2 (`locational-damage`/dismemberment, `weapons`, `inventory-loot` restringido) y su orden.
- Las guías de arte ya están en `docs/art/` y se mantienen sincronizadas con el diseño aprobado.

## Roadmap de MVP-2

1. **MVP-2A — Cuerpo modular y desmembramiento:** placeholder modular, zonas/hitboxes, `apply_hit`, estados de amenaza (arrastre, sin brazos, tullido), desprendimiento y despojos, bate con altura de swing/cleave/caída/coste por objetivos. Playtest de feel con bate.
2. **MVP-2B — Armas e inventario restringido:** catálogo de 5 armas, arma filosa/lanza/escopeta/rifle, `Loadout`, pickups, intercambio, munición, recarga, HUD y controles nuevos. Playtest de roles de armas y economía de stamina/munición.
3. **MVP-2C — Integración de arte y cierre:** integración de los GLB entregados (zombie modular y armas), clips Mixamo o respaldo, ajustes de legibilidad, playtest final y tuning. Si el arte llega antes, se integra durante A/B sin bloquear.

Cada corte se planifica, aprueba y juega por separado; no se abre el siguiente sin cerrar el anterior. MVP-2 se implementa después de MVP-1 (o cuando el usuario lo decida) y no modifica el alcance de los cortes B–D de MVP-1. Cada plan de corte se escribe contra el `main` vigente en ese momento: con el orden por defecto, el plan de 2A arranca después de MVP-1 D; si el usuario decide adelantar MVP-2, 2A se planifica sobre el `main` actual (MVP-1 corte A) y los roces con B–D (escena de la casa, acción `interact`, raycast/prompt del HUD) se resuelven en los planes de esos cortes, sin duplicar features.

## Aprobación

Aprobado el 2026-12-18. Las cinco preguntas se respondieron afirmativamente; para la escopeta, dos perdigones en la cabeza a corta distancia rematan a un tullido.

1. ¿El marco y los cortes propuestos (2A cuerpo/desmembramiento, 2B armas/inventario, 2C integración de arte) van en ese orden?
2. ¿Los valores iniciales de la tabla —en especial bate con 5 objetivos y caída del 25 % por objetivo extra, coste 14 + 6/extra, y vida de cabeza de tullido 20 para que un bate lo remate de un golpe— sirven como punto de partida?
3. ¿Se aceptan las reglas de amenaza: una pierna = cojera sin links; ambas = arrastre con mordida; sin brazos = mordida de cerca; tullido inmóvil y persistente; una escopeta necesita dos perdigones en la cabeza a corta distancia para rematar?
4. ¿Se arranca con bate y sin arma a distancia —que se equipa con `2` al recogerla, sin cambio automático de slot—, con las cinco armas y cajas de munición repartidas en casa/patio?
5. ¿La recarga es de cargador completo (R, rifle 5 balas en 1,9 s; escopeta 4 cartuchos en 2,2 s) y la reserva es por tipo de munición?
