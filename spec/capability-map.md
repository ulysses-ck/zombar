# Capability Map — Zombar

- **Estado:** aprobado
- **Fecha:** 2026-12-10
- **Aprobado:** 2026-12-11
- **Spec del MVP:** [`SPEC-mvp.md`](SPEC-mvp.md)
- **ADR de terreno/destrucción:** [`../docs/decisions/0001-terrain-and-destruction.md`](../docs/decisions/0001-terrain-and-destruction.md)
- **ADR de navegación/traversal:** [`../docs/decisions/0002-navigation-and-traversal.md`](../docs/decisions/0002-navigation-and-traversal.md)

El proyecto se construye como un conjunto de módulos independientes y testeables. El orden respeta las dependencias; cada módulo se implementa como una porción vertical y se integra antes de pasar al siguiente.

## Módulos

| Módulo | Responsabilidad | Depende de | Hito |
|---|---|---|---|
| `core-runtime` | Arranque, estado de partida, reloj día/noche, pausa, eventos de daño | — | MVP |
| `player-controller` | Movimiento, salto, escaleras, cámara 1ª/3ª persona, raycast de interacción | `core-runtime` | MVP |
| `survival-stats` | Salud, stamina; después hambre, sed, temperatura, sueño | `core-runtime` | MVP (salud/stamina) |
| `interaction-world` | Puertas, ventanas, cortinas, barricadas, soga, contenedores | `player-controller` | MVP |
| `navigation-service` | Contrato de pathfinding y traversal: regiones, links, habilitar/deshabilitar pasos, rebake | `core-runtime` | MVP |
| `melee-combat` | Ataques, detección de golpes, empujones, daño, coste de stamina | `player-controller`, `core-runtime` | MVP |
| `zombie-ai` | Percepción (incl. cortinas/stealth), persecución, ataque, entrada por ventanas, steering de horda | `core-runtime`, `interaction-world`, `survival-stats`, `navigation-service` | MVP |
| `hud-ui` | HUD, prompts de interacción, reloj, menús | `survival-stats`, `player-controller` | MVP |
| `fortification` | Barricadas en ventanas/puertas; después construcción de base | `interaction-world`, `navigation-service` | MVP (barricada); V1 (completo) |
| `destructible-props` | Props pre-fracturados; después catálogo ampliado | `melee-combat`, `core-runtime` | MVP (un prop); V1 (completo) |
| `inventory-loot` | Objetos, armas, consumibles, contenedores y loot | `core-runtime` | V1 |
| `terrain-voxel` | Terreno voxel por chunks, LOD, edición, colisión y guardado de deltas | `core-runtime` | V1 |
| `town-generation` | Gramática de pueblos, edificios y reglas de biomas/climas | `core-runtime`, `interaction-world`, `terrain-voxel`, `navigation-service` | V1 |
| `structural-destruction` | Daño estructural de edificios modulares y colapso | `interaction-world`, `destructible-props`, `navigation-service` | V1 |
| `persistence` | Guardado/carga de jugador, terreno y pueblos | `core-runtime`, `terrain-voxel`, `town-generation` | V1 |
| `ranged-combat` | Arcos, ballestas, fusiles, proyectiles y munición | `melee-combat`, `inventory-loot` | Futuro |

## Orden de construcción

**MVP (build para itch.io):**
`core-runtime` → `player-controller` → `survival-stats` → `interaction-world` → `melee-combat` → `navigation-service` → `zombie-ai` → `hud-ui` → `fortification` (barricada) → `destructible-props` (un prop)

**V1 (demo en itch.io):**
`inventory-loot` → `terrain-voxel` (spike + implementación) → `town-generation` → `structural-destruction` → `fortification` (completo) → `persistence` → `survival-stats` (stats completas) → `destructible-props` (completo) → `ranged-combat`

**Futuro:**
Mundo infinito pulido, destrucción estructural avanzada, NPCs, vehículos, mods, etc.

## Navegación y traversal

Modelo por capas, decidido en [ADR-002](../docs/decisions/0002-navigation-and-traversal.md):

| Capa | Responsabilidad | Tecnología |
|---|---|---|
| Superficie caminable | Dónde se puede caminar | `NavigationRegion3D` + navmesh; `AStar3D` para cuevas/túneles en V1 |
| Traversal | Cómo se pasa de una superficie a otra | `NavigationLink3D` para ventanas, puertas, sogas y saltos |
| Movimiento local | Cómo se mueven de verdad | `NavigationAgent3D` + avoidance + física + empujones |
| Comportamiento | Qué hace el zombie | Estados: chase, attack, fall, trapped, climb, wander |
| Actualización | Qué pasa cuando el mundo cambia | Regiones sucias + rebake async con presupuesto |

`zombie-ai` consume solo el `NavigationService`; no conoce el backend. Contrato: `get_path`, `is_reachable`, `register_region`, `mark_region_dirty`, `register_link`, `set_link_enabled`, `set_link_cost`.

Reglas:

- Barricar una ventana o puerta deshabilita su link y el zombie ataca la barricada. `NavigationObstacle3D` no bloquea pathfinding.
- Las construcciones y destrucciones del jugador marcan la región dirty y disparan rebake.
- Los links no mueven agentes solos: el traversal se scriptea y se dispara con la señal `link_reached` del agente.
- Los cambios del servidor de navegación aplican en el siguiente frame de física.
- Hordas: paths compartidos y consultas throttled; nunca un A* por zombie por frame.
- Todos los zombies del MVP comparten radio y altura, así que comparten un navmesh.

Validación en MVP-1: regiones separadas (planta baja, planta alta, patio), links en ventanas/puertas, soga one-way para el jugador, pozo/trinchera con rampa precolocada, y una pieza precolocada de escalera/piso que se pueda habilitar/deshabilitar para probar el ciclo dirty → rebake → nueva ruta.

## Preocupaciones transversales

- **Localización:** todo texto visible pasa por `tr()`; los strings viven en `localization/`. Inglés primero, español después, otros idiomas sin tocar código.
- **Audio:** SFX placeholder para golpes, zombies y pasos; música no es requisito del MVP.
- **Rendimiento:** 60 FPS objetivo en PC de gama media; el terreno voxel y la destrucción estructural se miden en un spike antes de comprometerse.

## Riesgos principales

- **Terreno voxel:** es la parte más cara y la mayor incógnita técnica. El spike de V1 debe medir FPS, tiempo de meshing, memoria, colisión y navegación antes de construir pueblos encima.
- **Navegación en terreno editable:** mitigado por ADR-002 (navmesh + links, rebake por chunk y AStar3D como fallback). El coste real se mide en el spike de V1: tiempo de rebake por chunk, FPS y comportamiento de la horda cerca de geometría editada.
- **Traversal scripteado:** cada link (ventana, soga) necesita animación y estado propios; mal calibrado produce agentes temblando en el marco o atravesando geometría.
- **Dependencia de addons:** Voxel Tools o Terrain3D son GDExtensions de terceros; fijar versión y probar el export a Windows.
- **Alcance:** 10 h/semana y un solo dev; el MVP debe permanecer pequeño.

## Specs

- [`SPEC-mvp.md`](SPEC-mvp.md) — corte vertical del MVP y contrato de integración.
- Specs de módulo (`SPEC-<module-id>.md`): se escriben just-in-time antes de implementar cada módulo, empezando por `SPEC-core-runtime.md` y `SPEC-player-controller.md`. Los módulos pequeños pueden cubrirse con el plan del MVP, pero los riesgosos (`navigation-service`, `zombie-ai`, `terrain-voxel`, `structural-destruction`) requieren su propio spec antes de tocar código.

## Reglas

- Los ids de módulo son estables; no se renombran a mitad de iniciativa.
- Las dependencias solo apuntan en una dirección; no se permiten ciclos.
- Cada módulo debe poder probarse de forma aislada antes de integrarse.
- Un módulo no se da por terminado hasta que su porción del MVP se juega de principio a fin.
