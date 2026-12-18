# Guía — Rig y animaciones

- **Aplica a:** `assets/models/zombies/zombie_modular.glb`
- **Estrategia:** Mixamo primero; animaciones propias (handmade) después, sin tocar el código.
- **Guías relacionadas:** [README.md](README.md) · [zombie-modular.md](zombie-modular.md)

## Contrato con el código

- **Una sola armadura** para las 10 mallas del zombie.
- **Nombres de mallas exactos:** `Head`, `Torso`, `ArmL_Upper`, `ArmL_Lower`, `ArmR_Upper`, `ArmR_Lower`, `LegL_Upper`, `LegL_Lower`, `LegR_Upper`, `LegR_Lower`.
- **Pose de reposo:** T-pose, mirando a `+Y` en Blender (→ `-Z` en Godot), pies en `Y = 0`, altura 1.80 m.
- **El código usa los nombres de mallas, de clips y los huesos estándar de Mixamo para colocar las hitboxes de las zonas** (`Head`, `Spine2`, `LeftArm`, `LeftForeArm`, `LeftUpLeg`, `LeftLeg`, etc.). Si más adelante reemplazás el rig por uno propio, conservá esos nombres de huesos o acordá el mapeo con el agente antes de exportar.
- **Pesos recomendados:**

| Malla | Hueso(s) a los que sigue |
|---|---|
| `Head` | `Head` |
| `Torso` | `Hips`, `Spine`, `Spine1`, `Spine2`, `Neck`, `LeftShoulder`, `RightShoulder` |
| `ArmL_Upper` | `LeftArm` |
| `ArmL_Lower` | `LeftForeArm`, `LeftHand` |
| `ArmR_Upper` | `RightArm` |
| `ArmR_Lower` | `RightForeArm`, `RightHand` |
| `LegL_Upper` | `LeftUpLeg` |
| `LegL_Lower` | `LeftLeg`, `LeftFoot`, `LeftToeBase` |
| `LegR_Upper` | `RightUpLeg` |
| `LegR_Lower` | `RightLeg`, `RightFoot`, `RightToeBase` |

Las piezas desprendibles (`Head`, brazos y piernas) no deben compartir pesos con otra pieza: un brazo no puede tener vértices con peso en `Spine2`, ni el torso con peso en `LeftArm`. El torso sí puede mezclar pesos entre sus propios huesos.

## Nombres de clips

El `AnimationPlayer` de Godot debe exponer estos nombres en `snake_case`. Si un clip todavía no existe, el código usa una animación procedural de respaldo; no bloquea la integración.

| Clip | Uso en el juego | Tipo | Duración aproximada |
|---|---|---|---|
| `idle` | Zombie quieto o buscando | Loop | 1.5–3.0 s |
| `walk` | Persecución y deambular | Loop | 0.8–1.2 s |
| `attack_swipe` | Golpe con brazos | One-shot | 0.5–0.7 s |
| `attack_bite` | Mordida sin brazos, arrastrándose o tullido | One-shot | 0.4–0.6 s |
| `hit` | Stagger al recibir daño | One-shot | 0.3–0.5 s |
| `death` | Cabeza destruida | One-shot | 1.0–1.5 s |
| `crawl` | Sin piernas, arrastrándose | Loop | 1.0–1.5 s |
| `downed` | Tullido en el piso | Loop | 1.5–3.0 s |

Reglas de los clips:

- **Sin root motion:** el código mueve el `CharacterBody3D` por navegación. Si el clip desplaza la raíz, eliminalo o descargá la versión "In Place".
- **Loops sin salto:** en `idle`, `walk`, `crawl` y `downed`, el primer y el último frame deben coincidir.
- **30 FPS.**
- **Nombres exactos:** los nombres de las pistas NLA / acciones deben ser los de la tabla.

## Flujo con Mixamo (primera etapa)

Mixamo sirve para obtener un esqueleto humanoide y clips base rápido. El modelo final sigue siendo tuyo y modular.

### 1. Preparar una malla proxy para Mixamo

El auto-rigger de Mixamo trabaja mejor con un solo mesh humanoide en T-pose.

1. Guardá tu `.blend` modular original.
2. Hacé una copia temporal del archivo y uní una copia de las 10 mallas en una sola malla proxy (sin borrar el original).
3. Exportá esa malla proxy a FBX u OBJ, o subila según los formatos que acepte Mixamo.
4. Subila a Mixamo, elegí **Auto-Rigger**, marcá barbilla, muñecas, codos, rodillas e ingle, y generá el esqueleto.

### 2. Descargar rig y clips

- Descargá el rig en **T-pose** (FBX).
- Descargá los clips que hagan falta: `FBX Binary`, **30 FPS**, **In Place** activado, **Without Skin** si está disponible (si no, descargá con skin y descartá la malla de Mixamo).
- Para los clips que Mixamo no tenga (probablemente `crawl` o `downed`), usá primero el respaldo procedural del juego y agregalos después como animaciones propias.

### 3. Importar el rig en Blender

- Importá el FBX de Mixamo. Ojo con las unidades: Mixamo suele exportar en centímetros. Verificá que la armadura quede a **1.80 m** de altura; si aparece a 0.018 m o a 180 m, corregí la escala en la importación y aplicá escala (`Ctrl+A > Scale`) en Object Mode.
- Borrá u ocultá la malla proxy de Mixamo. Conservá la armadura.
- Asigná tus 10 mallas a la armadura de Mixamo:
  - Agregá un modificador `Armature` a cada malla apuntando al rig de Mixamo.
  - Asigná los pesos según la tabla de arriba. Para las piezas desprendibles, lo más simple es **100 % al hueso indicado** (Weight Paint o Vertex Groups). Para el torso, usá pesos suaves entre `Hips`, `Spine`, `Spine1`, `Spine2`, `Neck` y las clavículas.
  - Si el proxy ya tenía pesos, podés transferirlos y después corregir para que ninguna pieza desprendible comparta pesos con otra.
- Probá en Pose Mode: al rotar un brazo, el torso no debe deformarse; al rotar una rodilla, el pie y la pantorrilla deben seguir a la pierna.

### 4. Orientación

Los rigs de Mixamo suelen quedar mirando hacia `-Y` en Blender. El GLB final debe mirar a `-Z` en Godot, es decir, hacia `+Y` en Blender.

- Rotá 180° alrededor de `Z` la armadura y las mallas en Object Mode y aplicá la rotación.
- Probá un clip para confirmar que las acciones siguen animando bien después de rotar.
- Si algo queda al revés, avisá al agente: la integración puede compensar con un nodo wrapper, pero el contrato preferido es que el GLB ya salga mirando a `-Z`.

### 5. Clips en NLA y exportación

1. Para cada clip, importá el FBX de Mixamo, asigná la acción al armature y nombrala con el nombre final (`walk`, `attack_swipe`, etc.).
2. En el NLA Editor, hacé `Push Down` de cada acción a su propia pista NLA con el nombre exacto del clip. Todas las pistas van en la misma armadura.
3. Exportá `assets/models/zombies/zombie_modular.glb` con:
   - armadura + 10 mallas;
   - animaciones activadas en el exportador glTF (modo `NLA Tracks`, o `Actions` si tu versión de Blender exporta todas las acciones del armature con sus nombres);
   - `+Y Up`, sin Draco, sin cámaras ni luces.
4. En Godot, comprobá que el `AnimationPlayer` liste todos los clips con los nombres exactos y que al reproducirlos se muevan las piezas correctas.

## Después: animaciones propias (handmade)

El objetivo es dejar de depender de Mixamo sin tocar la lógica del juego:

- Mantené la **misma armadura** y los **mismos nombres de clips**; las animaciones se reemplazan de a una (por ejemplo, primero `idle` y `walk`, después ataque y muerte).
- Creá cada acción en el Action Editor de Blender sobre la armadura existente, con las mismas reglas: loop sin salto, sin root motion, 30 FPS, nombre exacto.
- Exportá el mismo `zombie_modular.glb` con las pistas NLA actualizadas. El código sigue funcionando porque solo lee los nombres de clips y de piezas.
- Cuando todas las animaciones sean propias, ya no queda ninguna animación de Mixamo en el proyecto.
- Si más adelante armás un rig propio desde cero, conservá los nombres de piezas y clips o acordá con el agente el mapeo de huesos antes de reemplazarlo.

## Licencias y archivos fuente

- Los clips y rigs descargados de Mixamo son componentes de terceros con su propia licencia; no se relicencian como MIT. Cuando se integren, anotalos en [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
- No subas los FBX crudos de Mixamo al repositorio: guardalos en una carpeta local fuera del repo o ignorada, y exportá solo el GLB final con las animaciones integradas.
- Las animaciones propias y el modelo del zombie son assets originales del proyecto (MIT).

## Checklist de rig y animaciones

- [ ] Una sola armadura; T-pose; 1.80 m; pies en el origen; frente a `+Y` en Blender (→ `-Z` en Godot).
- [ ] 10 mallas con nombres exactos, cada una con modificador `Armature`.
- [ ] Piezas desprendibles con pesos solo en sus propios huesos; torso con pesos suaves.
- [ ] Acciones con nombres `snake_case` de la tabla; pistas NLA una por clip.
- [ ] Clips in-place, 30 FPS, loops sin salto.
- [ ] `crawl` y `downed` presentes o documentados como pendientes con respaldo procedural.
- [ ] Exportado a `assets/models/zombies/zombie_modular.glb` y validado en Godot (clips listados, piezas se mueven bien).
- [ ] Créditos de Mixamo anotados en `THIRD_PARTY_NOTICES.md` cuando corresponda.
