# Capability Map — Zombie Survival 3D

**Estado:** propuesto (pendiente de aprobación)  
**Fecha:** 2026-12-10  
**Spec del MVP:** [`SPEC-mvp.md`](SPEC-mvp.md)

El proyecto se construye como un conjunto de módulos independientes y testeables. El orden respeta las dependencias; cada módulo se implementa como una porción vertical y se integra antes de pasar al siguiente.

## Módulos

| Módulo | Responsabilidad | Depende de | Hito |
|---|---|---|---|
| `core-runtime` | Arranque, estado de partida, reloj día/noche, pausa, eventos de daño | — | MVP |
| `player-controller` | Movimiento, salto, escaleras, cámara 1ª/3ª persona, raycast de interacción | `core-runtime` | MVP |
| `survival-stats` | Salud, stamina; después hambre, sed, temperatura, sueño | `core-runtime` | MVP (salud/stamina) |
| `interaction-world` | Puertas, ventanas, cortinas, barricadas, soga, contenedores | `player-controller` | MVP (subconjunto) |
| `melee-combat` | Ataques, detección de golpes, empujones, daño, coste de stamina | `player-controller`, `core-runtime` | MVP |
| `zombie-ai` | Percepción, navegación, persecución, ataque, entrada por ventanas, steering de horda | `core-runtime`, `interaction-world`, `survival-stats` | MVP |
| `hud-ui` | HUD, prompts de interacción, reloj, menús | `survival-stats`, `player-controller` | MVP |
| `fortification` | Barricadas en ventanas/puertas; después construcción de base | `interaction-world` | MVP (barricada); V1 (completo) |
| `destructible-props` | Props pre-fracturados; después destrucción estructural y deformación del terreno | `melee-combat`, `core-runtime` | MVP (un prop); V1 (completo) |
| `inventory-loot` | Objetos, armas, consumibles, contenedores y loot | `core-runtime` | V1 |
| `world-generation` | Nivel hecho a mano; después mundo por chunks infinito y generación de pueblos | `core-runtime`, `interaction-world` | V1 |
| `persistence` | Guardado/carga de jugador y estado del mundo | `core-runtime`, `world-generation` | V1 |
| `ranged-combat` | Arcos, ballestas, fusiles, proyectiles y munición | `melee-combat`, `inventory-loot` | Futuro |

## Orden de construcción

**MVP (build para amigos):**
`core-runtime` → `player-controller` → `survival-stats` → `interaction-world` → `melee-combat` → `zombie-ai` → `hud-ui` → `fortification` (barricada) → `destructible-props` (un prop)

**V1 (demo en itch.io):**
`inventory-loot` → `fortification` (completo) → `world-generation` → `persistence` → `destructible-props` (completo) → `survival-stats` (stats completas) → `ranged-combat`

**Futuro:**
Mundo infinito pulido, destrucción estructural avanzada, NPCs, vehículos, mods, etc.

## Specs

- [`SPEC-mvp.md`](SPEC-mvp.md) — corte vertical del MVP y contrato de integración.
- Specs de módulo (`SPEC-<module-id>.md`): se escriben just-in-time antes de implementar cada módulo, empezando por `SPEC-core-runtime.md` y `SPEC-player-controller.md`. Los módulos pequeños pueden cubrirse con el plan del MVP, pero los riesgosos (`zombie-ai`, `destructible-props`, `world-generation`) requieren su propio spec antes de tocar código.

## Reglas

- Los ids de módulo son estables; no se renombran a mitad de iniciativa.
- Las dependencias solo apuntan en una dirección; no se permiten ciclos.
- Cada módulo debe poder probarse de forma aislada antes de integrarse.
- Un módulo no se da por terminado hasta que su porción del MVP se juega de principio a fin.
