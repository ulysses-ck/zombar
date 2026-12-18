# Guía — Zombie humano modular

- **Archivo de salida:** `assets/models/zombies/zombie_modular.glb`
- **Uso:** zombie común de MVP-2, con desmembramiento de cabeza, brazos y piernas.
- **Rig:** ver [rig-y-animaciones.md](rig-y-animaciones.md).
- **Convenciones generales:** ver [README.md](README.md).

## Objetivo

Modelar un zombie humano low-poly/semi-estilizado, de **1.80 m**, dividido en piezas que el código pueda ocultar o desprender:

- 1 cabeza
- 1 torso (pelvis, abdomen, pecho, cuello y hombros)
- 2 brazos, cada uno en 2 segmentos (`Upper` + `Lower` con mano incluida)
- 2 piernas, cada una en 2 segmentos (`Lower` con pie incluido)

Son **10 mallas**. El juego trata cada brazo y cada pierna como una extremidad completa: al perderse una extremidad se desprenden sus dos segmentos. La división en superior/inferior existe para que codo y rodilla se doblen con el rig, para que el desprendimiento se vea natural y para permitir cortes en el codo o la rodilla más adelante.

## Proporciones de referencia

Son medidas orientativas de un humano de 1.80 m; se pueden estilizar ±10 % sin cambiar la altura total ni el origen.

| Punto | Altura (m) | Notas |
|---|---:|---|
| Suelo / pies | 0.00 | Origen del objeto entre los pies |
| Tobillos | 0.08 | |
| Rodillas | 0.50 | |
| Cadera / entrepierna | 0.88 | Hueso `Hips` alrededor de 0.95–1.00 |
| Cintura | 1.05 | |
| Pecho | 1.30 | |
| Hombros | 1.48 | En T-pose los brazos salen horizontales a esta altura |
| Cuello / base de la cabeza | 1.55–1.58 | Pivote del hueso `Head` |
| Barbilla | 1.56 | |
| Coronilla | 1.80 | |

En **T-pose**, con el personaje mirando a `+Y` en Blender (allí la altura es el eje `Z`):

- Hombro: `x = ±0.20 m`, `z ≈ 1.47 m`
- Codo: `x = ±0.48 m`
- Muñeca: `x = ±0.75 m`
- Punta de los dedos: `x = ±0.90 m`
- Cadera: `x = ±0.10 m`
- Rodilla: `x = ±0.11 m`
- Tobillo: `x = ±0.11 m`, `z = 0.08 m`
- El pie mira hacia `+Y` (adelante), largo ≈ 0.25 m.

El zombie puede tener una silueta algo encorvada en personalidad, pero la **pose de reposo del modelo debe ser T-pose** para el auto-rig de Mixamo. La joroba se consigue con la animación, no deformando la pose de reposo.

## Piezas y nombres exactos

| Malla | Qué incluye | Huesos Mixamo | Se desprende | Notas |
|---|---|---|---|---|
| `Head` | Cráneo, cara, mandíbula y orejas. Sin cuello. | `Head` | Sí. Si se destruye, el zombie muere. | Tapa de corte en la base del cuello con material `Stump`. Ojos y boca pueden ser caras de color plano. |
| `Torso` | Pelvis, abdomen, pecho, cuello y zona de clavículas/hombros. | `Hips`, `Spine`, `Spine1`, `Spine2`, `Neck`, `LeftShoulder`, `RightShoulder` | No | Tiene tapas `Stump` en cuello, hombros y caderas (el lado del torso de cada unión). Puede usar pesos suaves entre los huesos del torso. |
| `ArmL_Upper` | Brazo superior izquierdo y hombro. | `LeftArm` | Sí, junto con `ArmL_Lower`. | Tapa proximal en el hombro (`Stump`); extremo distal redondeado para solapar el codo. |
| `ArmL_Lower` | Antebrazo izquierdo y mano. | `LeftForeArm`, `LeftHand` | Sí, junto con `ArmL_Upper`. | Tapa proximal en el codo (`Stump`). La mano se mueve con `LeftHand`. |
| `ArmR_Upper` | Brazo superior derecho. | `RightArm` | Sí, junto con `ArmR_Lower`. | Espejo de `ArmL_Upper`. |
| `ArmR_Lower` | Antebrazo derecho y mano. | `RightForeArm`, `RightHand` | Sí, junto con `ArmR_Upper`. | Espejo de `ArmL_Lower`. |
| `LegL_Upper` | Muslo izquierdo. | `LeftUpLeg` | Sí, junto con `LegL_Lower`. | Tapa proximal en la cadera (`Stump`). |
| `LegL_Lower` | Pierna inferior izquierda y pie. | `LeftLeg`, `LeftFoot`, `LeftToeBase` | Sí, junto con `LegL_Upper`. | Tapa proximal en la rodilla (`Stump`). El pie se mueve con `LeftFoot`. |
| `LegR_Upper` | Muslo derecho. | `RightUpLeg` | Sí, junto con `LegR_Lower`. | Espejo de `LegL_Upper`. |
| `LegR_Lower` | Pierna inferior derecha y pie. | `RightLeg`, `RightFoot`, `RightToeBase` | Sí, junto con `LegR_Upper`. | Espejo de `LegL_Lower`. |

## Juntas, tapas y desprendimiento

El desmembramiento se ve bien solo si las uniones están preparadas desde el modelado:

- **Tapas cerradas:** cada lado de una unión desprendible debe ser una malla cerrada. La cabeza tiene tapa abajo; el torso tiene una tapa en el cuello, una en cada hombro y una en cada cadera; cada brazo tiene tapa en hombro y codo; cada pierna tiene tapa en cadera y rodilla. Sin tapas, al desprender una parte se ve el interior hueco.
- **Material `Stump`:** asigná las caras de las tapas (y solo esas) a un material `Stump`, color rojo oscuro desaturado, roughness 1.0. Es el placeholder de gore del MVP-2; después se puede cambiar sin tocar el modelo.
- **Solape en las juntas:** las piezas se superponen 1–2 cm (o llevan una pequeña esfera de articulación) para que no se vea una luz entre partes cuando el hueso rota. Las tapas quedan ocultas dentro del solape mientras la pieza está unida.
- **Sin mezcla de pesos entre partes:** una malla desprendible no debe tener vértices con peso en huesos de otra parte. Por ejemplo, `ArmL_Upper` no debe seguir a `Spine2` ni `Torso` a `LeftArm`. Así, al desprender el brazo, el torso no se deforma.
- **Huesos mixtos dentro de una misma pieza:** está permitido que `ArmL_Lower` incluya antebrazo (peso en `LeftForeArm`) y mano (peso en `LeftHand`) porque la pieza se desprende entera. Lo mismo con el pie en `LegL_Lower`.

## Estilo y materiales

- Low-poly/semi-estilizado: formas grandes y legibles a distancia; cabeza y manos ligeramente exageradas ayudan a leer las zonas de golpe de noche.
- Ropa rasgada como geometría y bloques de color; evitá tarjetas de alfa, telas finas colgando o transparencias.
- Materiales sugeridos: `Zombie_Skin`, `Zombie_Clothes`, `Stump`. Colores apagados (grises, marrones, verdes enfermizos); el jugador debe distinguir el zombie del entorno nocturno.
- Sin texturas complejas ni nodos procedurales; color base y roughness en Principled BSDF.
- Presupuesto orientativo: 4,000–8,000 triángulos en total. Referencia: cabeza ≤ 800, torso ≤ 2,000, cada segmento de brazo ≤ 500, cada segmento de pierna ≤ 600. Revisá el contador de estadísticas de Blender antes de exportar.

## Pasos sugeridos en Blender

1. Escena nueva, unidades métricas, escala 1.0. Guardá el `.blend`.
2. Bloqueá la silueta humana de 1.80 m en T-pose con primitivos, ya separada en las 10 piezas y con los nombres definitivos.
3. Modelá la mitad izquierda y espejá para la derecha; recordá que `Left` es `-X` y que el frente es `+Y`.
4. Agregá ropa, rasgos de cara y detalles con bloques de color. No agregues subdivisiones.
5. Definí los tres materiales. Asigná `Stump` a las tapas de corte.
6. Revisá topología: sin caras internas innecesarias, sin huecos accidentales, normales hacia afuera. Las únicas caras internas son las tapas de corte.
7. Nombrá cada objeto exactamente como en la tabla. Opcional: poné el origen de cada pieza en su articulación, aunque el contrato real son el nombre y los pesos.
8. Pasá a [rig-y-animaciones.md](rig-y-animaciones.md) para armar la armadura y los clips.

## Exportación

1. Seleccioná la armadura y las 10 mallas (y las animaciones si ya las tenés).
2. Exportá como `glTF Binary (.glb)` con `+Y Up`, sin Draco, sin cámaras ni luces.
3. Activá el exportado de skinning/armadura y conservá el modificador `Armature` en las mallas.
4. Guardá en `assets/models/zombies/zombie_modular.glb`.

## Checklist de aceptación del zombie

- [ ] 10 mallas separadas con los nombres exactos.
- [ ] Altura total 1.80 m; pies en `Y = 0`; frente hacia `-Z` en Godot.
- [ ] T-pose; una sola armadura; pesos revisados sin contaminación entre piezas.
- [ ] Tapas `Stump` en ambos lados de cada unión: cuello (cabeza y torso), hombros (brazo y torso), codos, caderas (pierna y torso) y rodillas.
- [ ] Materiales simples; presupuesto de triángulos dentro del rango.
- [ ] Validado en Godot: se importa sin errores, se ve delante con el `Marker3D` de prueba y los nombres aparecen en el árbol.

## Errores comunes

- **Escala de Mixamo:** el FBX de Mixamo viene en centímetros y al importarlo el personaje queda 100 veces más chico o más grande. Verificá la altura en metros y aplicá escala antes de exportar.
- **Orientación invertida:** si en Godot el zombie mira a `+Z`, giró al revés. En Blender debe mirar a `+Y`.
- **Piezas sin skin:** si una malla no tiene modificador `Armature` o no está parentada a la armadura, se queda quieta mientras el resto se anima.
- **Piezas unidas por accidente:** si un brazo comparte vértices o pesos con el torso, no se puede desprender limpio.
- **Sin tapas:** al perder un brazo se ve el agujero del torso. Las tapas se modelan desde el principio.
