# ADR-002: Navegación y traversal

- **Estado:** Aceptado
- **Fecha:** 2026-12-10

## Contexto

Zombar necesita que los zombies persigan al jugador por un mundo continuo con casa de dos plantas, patio, ventanas, puertas, cortinas, barricadas, una soga y —en V1— terreno voxel deformable. La navegación tiene que resolver situaciones muy distintas:

- Persecución en áreas abiertas y pasillos.
- Entrada por ventanas y puertas.
- Barricadas que bloquean un paso y obligan al zombie a atacar.
- Pozos o trincheras donde la horda se agolpa y algunos caen.
- Rampas, escaleras y pisos construidos por el jugador.
- Descenso con soga (solo jugador).
- En V1, túneles y cuevas excavados en voxels.

El proyecto lo lleva un solo desarrollador con ~10 h/semana. El MVP debe validar el feel de combate e interacción sin depender del terreno voxel, pero la arquitectura debe permitir cambiar el backend de navegación en V1 sin reescribir la IA.

Godot 4 ofrece varias tecnologías que suelen confundirse:

- **Navmesh (`NavigationRegion3D`)**: superficie caminable horneada. Excelente para interiores y áreas abiertas; no ve la física ni los objetos, solo la geometría horneada.
- **`NavigationLink3D`**: conexión entre dos puntos del navmesh para traversal que no es caminar sobre la superficie (ventanas, sogas, saltos, teleports).
- **`AStar3D`**: grafo de puntos y segmentos. Útil para grillas, cuevas y túneles donde el navmesh no rinde.
- **`NavigationAgent3D`**: agente que sigue un camino y calcula avoidance local.
- **`NavigationObstacle3D`**: solo afecta avoidance; **no** afecta pathfinding. No sirve por sí solo para bloquear una ventana barricada.

La decisión clave es separar **pathfinding** (qué camino tomar), **traversal** (cómo atravesar una ventana o una soga) y **movimiento local** (empujones, caídas, física). Mezclar las tres cosas produce sistemas frágiles.

## Decisión

Adoptar un modelo de navegación por capas:

| Capa | Responsabilidad | Tecnología |
|---|---|---|
| **Superficie caminable** | Dónde se puede parar y caminar | `NavigationRegion3D` con navmesh por región; `AStar3D` como fallback para cuevas/túneles en V1 |
| **Traversal** | Cómo se pasa de una superficie a otra | `NavigationLink3D`: ventanas, puertas, sogas, saltos; one-way/bidireccional, enabled/disabled, navigation layers y coste |
| **Movimiento local** | Cómo se mueven de verdad | `NavigationAgent3D` + avoidance + física + empujones |
| **Comportamiento** | Qué hace el zombie | Estados: chase, attack, fall, trapped, climb, wander |
| **Actualización** | Qué pasa cuando el mundo cambia | Regiones sucias, rebake async y presupuesto por frame |

La IA de zombies habla **solo** con un `NavigationService` fino. El backend del MVP es navmesh + links; V1 puede añadir chunks con rebake async y `AStar3D` para cuevas sin cambiar la interfaz que consume `zombie-ai`.

### Contrato del `NavigationService`

API mínima, independiente del backend:

```gdscript
class_name NavigationService
extends Node

func get_path(from: Vector3, to: Vector3, layer: int = 1) -> PackedVector3Array
func is_reachable(from: Vector3, to: Vector3, layer: int = 1) -> bool
func register_region(region: NavigationRegion3D, region_id: StringName) -> void
func mark_region_dirty(region_id: StringName) -> void
func register_link(link: NavigationLink3D, link_id: StringName) -> void
func set_link_enabled(link_id: StringName, enabled: bool) -> void
func set_link_cost(link_id: StringName, cost: float) -> void
```

Reglas del contrato:

- `zombie-ai` no usa `NavigationServer3D` directamente ni conoce si el backend es navmesh o grid.
- Los links no mueven agentes por sí solos. El servicio expone el link y el agente emite `link_reached`; el traversal (trepar ventana, bajar soga) lo ejecuta un script de movimiento del zombie/jugador.
- Los cambios en el servidor de navegación se aplican en el siguiente frame de física. No se consulta `is_reachable` inmediatamente después de habilitar/deshabilitar un link; se espera al frame siguiente o se usa el estado lógico propio.
- `NavigationObstacle3D` puede usarse para avoidance local, nunca como único mecanismo para bloquear un paso.

### Escenarios de referencia

**Pozo o trinchera.** El navmesh termina en el borde. Los zombies caminan hasta ahí, se agolpan y la avoidance + la física hacen que algunos caigan. No hace falta navmesh dentro del pozo: se añade un estado `fall` y luego `trapped`. Si el pozo tiene una rampa, la rampa es geometría caminable horneada y pueden salir. Agolpamiento, caídas y recuperación son comportamiento emergente deseable, no un fallo del navmesh.

**Túnel con escalera o piso construido.** El piso del túnel es superficie caminable; las paredes son boundary. Cuando el jugador coloca una escalera, un piso o una rampa, esa geometría se marca como navigation geometry y la región se marca dirty. El navmesh se rebakea y los zombies pueden bajar y caminar. Si el piso se destruye, se vuelve a marcar dirty. Para superficies continuas se usa navmesh + rebake local; para traversal discreto (ventana, soga, salto) se usa link.

**Ventana, puerta y barricada.** La ventana abierta o rota tiene un link habilitado: el zombie lo usa para entrar y el script de movimiento ejecuta la trepada. La puerta abierta tiene un link; la puerta cerrada se ataca. Al barricar una ventana o puerta, `fortification` llama a `set_link_enabled(link_id, false)` y el zombie pasa a estado `attack` contra la barricada. Cuando la barricada se rompe, el link se vuelve a habilitar. Apilar obstáculos de navegación no bloquea el pathfinding; deshabilitar el link sí.

**Soga.** Es un link one-way (de arriba hacia abajo) restringido a la capa de navegación del jugador. El descenso es una interacción con animación scripteada; los zombies no la usan. Si el jugador quiere subir, necesita una escalera o una ruta caminable.

## Consecuencias

- El MVP valida navegación, traversal y actualización sin voxels: casa hecha a mano, regiones separadas (planta baja, planta alta, patio) y links para ventanas, puertas y soga.
- El MVP incluye un pozo/trinchera con rampa precolocada para validar aglomeración, caídas, recuperación y salida.
- El MVP incluye una pieza precolocada de escalera/piso que se puede habilitar/deshabilitar para probar el ciclo `mark_region_dirty` → rebake → nueva ruta. La construcción libre queda para V1.
- En V1, el backend de terreno usa navmesh por chunk con `filter_baking_aabb` y `border_size`, rebake async con presupuesto, y `AStar3D` como fallback para cuevas/túneles. Para voxels conviene generar `NavigationMeshSourceGeometryData3D` desde los datos del chunk y usar `NavigationServer3D.bake_from_source_geometry_data_async`: parsear el SceneTree corre en el hilo principal.
- Para hordas grandes no se hace un A* por zombie por frame: paths compartidos, consultas throttled y flow field alrededor del jugador.
- Todos los zombies del MVP comparten radio y altura, así que comparten un navmesh. Distintos tamaños de agente requieren navmeshes/mapas horneados con otro `agent_radius`.
- El coste nuevo está en el scripting de traversal y en el presupuesto de rebake; ambos se prueban en MVP-1 y se miden en el spike de V1.
- La API de navegación 3D de Godot está marcada como experimental en la documentación. El contrato `NavigationService` y los tests de navegación aíslan al gameplay de cambios futuros; al actualizar de versión, revisar las notas de migración.

## Alternativas consideradas

### Solo navmesh, sin links

**Pros:** simple; un solo mecanismo.

**Contras:** no modela ventanas, sogas ni saltos. El agente patharía alrededor de la casa o se quedaría atascado en el marco de la ventana. Rechazada.

### Solo `AStar3D`/grid desde el MVP

**Pros:** funciona bien en cuevas y voxels; control total del coste.

**Contras:** peor en interiores y áreas abiertas; obliga a mantener una grilla y a poblarla a mano; no aprovecha el navmesh de Godot. Es un backend válido para V1, no para empezar. Rechazada como única tecnología.

### `NavigationObstacle3D` para barricadas

**Pros:** trivial de añadir.

**Contras:** solo afecta avoidance, no pathfinding. Los zombies seguirían pathando a través de la ventana barricada. Rechazada como mecanismo de bloqueo.

### Steering físico sin pathfinding

**Pros:** sensación orgánica; barato.

**Contras:** no resuelve persecución a través de la casa ni hordas; los zombies se atascan en paredes. Rechazada.

### Fractura de mesh en runtime + rebake total

**Pros:** destrucción arbitraria.

**Contras:** picos de CPU/GPU; rompe el navmesh; ya descartada en ADR-001. Rechazada.

## Referencias

- Godot 4 — 3D navigation overview: https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_3d.html
- Godot 4 — Using NavigationLinks: https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationlinks.html
- Godot 4 — Using navigation meshes: https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationmeshes.html
- `NavigationRegion3D` (bake on thread, `bake_navigation_mesh`): https://docs.godotengine.org/en/stable/classes/class_navigationregion3d.html
- `NavigationServer3D` (`bake_from_source_geometry_data_async`, `parse_source_geometry_data`): https://docs.godotengine.org/en/stable/classes/class_navigationserver3d.html
- `NavigationLink3D` (`bidirectional`, `enabled`, `navigation_layers`, costes): https://docs.godotengine.org/en/stable/classes/class_navigationlink3d.html
- `NavigationAgent3D` (señal `link_reached`, avoidance): https://docs.godotengine.org/en/stable/classes/class_navigationagent3d.html
- `AStar3D`: https://docs.godotengine.org/en/stable/classes/class_astar3d.html
