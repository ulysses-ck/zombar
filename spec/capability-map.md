# Capability Map — Zombar

- **Estado:** propuesto (pendiente de aprobación)
- **Fecha:** 2026-12-10
- **Spec del MVP:** [`SPEC-mvp.md`](SPEC-mvp.md)
- **ADR de terreno/destrucción:** [`../docs/decisions/0001-terrain-and-destruction.md`](../docs/decisions/0001-terrain-and-destruction.md)

El proyecto se construye como un conjunto de módulos independientes y testeables. El orden respeta las dependencias; cada módulo se implementa como una porción vertical y se integra antes de pasar al siguiente.

## Módulos

| Módulo | Responsabilidad | Depende de | Hito |
|---|---|---|---|
| `core-runtime` | Arranque, estado de partida, reloj día/noche, pausa, eventos de daño | — | MVP |
| `player-controller` | Movimiento, salto, escaleras, cámara 1ª/3ª persona, raycast de interacción | `core-runtime` | MVP |
| `survival-stats` | Salud, stamina; después hambre, sed, temperatura, sueño | `core-runtime` | MVP (salud/stamina) |
| `interaction-world` | Puertas, ventanas, cortinas, barricadas, soga, contenedores | `player-controller` | MVP |
| `melee-combat` | Ataques, detección de golpes, empujones, daño, coste de stamina | `player-controller`, `core-runtime` | MVP |
| `zombie-ai` | Percepción (incl. cortinas/stealth), navegación, persecución, ataque, entrada por ventanas, steering de horda | `core-runtime`, `interaction-world`, `survival-stats` | MVP |
| `hud-ui` | HUD, prompts de interacción, reloj, menús | `survival-stats`, `player-controller` | MVP |
| `fortification` | Barricadas en ventanas/puertas; después construcción de base | `interaction-world` | MVP (barricada); V1 (completo) |
| `destructible-props` | Props pre-fracturados; después catálogo ampliado | `melee-combat`, `core-runtime` | MVP (un prop); V1 (completo) |
| `inventory-loot` | Objetos, armas, consumibles, contenedores y loot | `core-runtime` | V1 |
| `terrain-voxel` | Terreno voxel por chunks, LOD, edición, colisión y guardado de deltas | `core-runtime` | V1 |
| `town-generation` | Gramática de pueblos, edificios y reglas de biomas/climas | `core-runtime`, `interaction-world`, `terrain-voxel` | V1 |
| `structural-destruction` | Daño estructural de edificios modulares y colapso | `interaction-world`, `destructible-props` | V1 |
| `persistence` | Guardado/carga de jugador, terreno y pueblos | `core-runtime`, `terrain-voxel`, `town-generation` | V1 |
| `ranged-combat` | Arcos, ballestas, fusiles, proyectiles y munición | `melee-combat`, `inventory-loot` | Futuro |

## Orden de construcción

**MVP (build para amigos):**
`core-runtime` → `player-controller` → `survival-stats` → `interaction-world` → `melee-combat` → `zombie-ai` → `hud-ui` → `fortification` (barricada) → `destructible-props` (un prop)

**V1 (demo en itch.io):**
`inventory-loot` → `terrain-voxel` (spike + implementación) → `town-generation` → `structural-destruction` → `fortification` (completo) → `persistence` → `survival-stats` (stats completas) → `destructible-props` (completo) → `ranged-combat`

**Futuro:**
Mundo infinito pulido, destrucción estructural avanzada, NPCs, vehículos, mods, etc.

## Preocupaciones transversales

- **Localización:** todo texto visible pasa por `tr()`; los strings viven en `localization/`. Inglés primero, español después, otros idiomas sin tocar código.
- **Audio:** SFX placeholder para golpes, zombies y pasos; música no es requisito del MVP.
- **Rendimiento:** 60 FPS objetivo en PC de gama media; el terreno voxel y la destrucción estructural se miden en un spike antes de comprometerse.

## Riesgos principales

- **Terreno voxel:** es la parte más cara y la mayor incógnita técnica. El spike de V1 debe medir FPS, tiempo de meshing, memoria, colisión y navegación antes de construir pueblos encima.
- **Navegación en terreno editable:** el navmesh dinámico es caro; hay que decidir entre rebake por chunk, grid A* o navegación restringida a zonas pobladas.
- **Dependencia de addons:** Voxel Tools o Terrain3D son GDExtensions de terceros; fijar versión y probar el export a Windows.
- **Alcance:** 10 h/semana y un solo dev; el MVP debe permanecer pequeño.

## Specs

- [`SPEC-mvp.md`](SPEC-mvp.md) — corte vertical del MVP y contrato de integración.
- Specs de módulo (`SPEC-<module-id>.md`): se escriben just-in-time antes de implementar cada módulo, empezando por `SPEC-core-runtime.md` y `SPEC-player-controller.md`. Los módulos pequeños pueden cubrirse con el plan del MVP, pero los riesgosos (`zombie-ai`, `terrain-voxel`, `structural-destruction`) requieren su propio spec antes de tocar código.

## Reglas

- Los ids de módulo son estables; no se renombran a mitad de iniciativa.
- Las dependencias solo apuntan en una dirección; no se permiten ciclos.
- Cada módulo debe poder probarse de forma aislada antes de integrarse.
- Un módulo no se da por terminado hasta que su porción del MVP se juega de principio a fin.
