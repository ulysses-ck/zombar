# Arte de Zombar — guías de modelado y rig

- **Estado:** guías de trabajo para MVP-2 (se ajustan si cambia el diseño aprobado)
- **Fecha:** 2026-12-18
- **Licencia:** los assets originales se publican bajo MIT (ver [`LICENSE`](../../LICENSE))
- **Guías:**
  - [Zombie modular](zombie-modular.md)
  - [Armas](armas.md)
  - [Rig y animaciones](rig-y-animaciones.md)

Estas guías fijan el contrato de arte para que el modelado en Blender pueda empezar en paralelo a la aprobación del diseño de MVP-2 y a la implementación. Si el diseño cambia, se actualizan estas guías antes de tocar los GLB.

## Quién hace qué

- **Desarrollador (arte):** modela en Blender el zombie modular y las armas, siguiendo estas guías, y exporta los GLB.
- **Código / agente:** mantiene placeholders modulares, integra los GLB, implementa el desmembramiento y las animaciones de respaldo, y escribe los tests.
- La casa y los props siguen en graybox/CC0 durante MVP-2; el arte final del entorno no es requisito.

## Por qué modular

El combate de MVP-2 necesita que la cabeza, el torso, los brazos y las piernas sean piezas separadas desde el primer día. El código desprende u oculta piezas cuando reciben daño y cambia el comportamiento del zombie: sin piernas se arrastra, sin brazos solo muerde, y un tullido hay que rematarlo en la cabeza. Si el modelo se hace como una sola malla, después hay que rehacerlo.

El modelo se construye en **T-pose** para que entre en Mixamo. Las animaciones de Mixamo son la primera etapa; más adelante se reemplazan por animaciones propias sin tocar el código, mientras se conserven los nombres de piezas y de clips.

## Convenciones globales

- **Unidades:** metros. En Blender, `Scene Properties > Units > Unit Scale = 1.0`, sistema métrico. 1 unidad = 1 m.
- **Tamaño de referencia:** el zombie mide **1.80 m** hasta la coronilla; el jugador también mide 1.80 m y la cámara está a 1.60 m.
- **Ejes en el GLB final (Godot):** `+Y` arriba, `-Z` adelante (hacia donde mira el personaje y hacia donde apuntan las armas), `+X` a la derecha del personaje.
- **Ejes en Blender:** `+Z` arriba. El exportador glTF con `+Y Up` convierte `(x, y, z)` de Blender en `(x, z, -y)` en Godot; por eso, para que el GLB quede mirando a `-Z`, en Blender el frente debe mirar hacia **`+Y`**.
- **Origen del zombie:** `(0, 0, 0)` en el piso, entre los pies.
- **Origen de las armas:** centro del agarre principal; el arma se extiende hacia `-Z` en Godot (`+Y` en Blender).
- **Izquierda y derecha:** `Left` / `L` es el lado izquierdo del personaje (`-X`), `Right` / `R` es el derecho (`+X`). No es la izquierda de la pantalla cuando lo mirás de frente.
- **Nombres:** en inglés y exactamente como figuran en las guías. El código busca mallas y clips por nombre; para colocar las hitboxes sobre el rig espera los huesos estándar de Mixamo (`Head`, `Spine2`, `LeftArm`, `LeftForeArm`, `LeftUpLeg`, `LeftLeg`, etc.).
- **Transformaciones:** antes de exportar, aplicá escala y rotación en mallas y armadura (`Ctrl+A > Scale` / `Rotation`), con transformaciones en `(1, 1, 1)` y rotación `(0, 0, 0)`. Sin padres con escala rara.
- **Formato:** glTF Binary (`.glb`), `+Y Up`, sin compresión Draco, sin cámaras, sin luces y sin colliders (el código los agrega).
- **Estilo y presupuesto:** low-poly/semi-estilizado, legible de noche. Zombie completo: **4,000–8,000 triángulos**; cada arma: **500–2,000 triángulos**. Sin subdivisión.
- **Materiales:** Principled BSDF simples (color base, roughness alta, metallic 0 salvo piezas metálicas). Máximo 2–3 materiales por asset. No hacen falta texturas; si usás una, que sea de 512–1024 px y un solo atlas.
- **Normales:** recalculadas hacia afuera, sin caras invertidas.
- **Fuentes:** los `.blend` son opcionales. Si pesan poco, guardalos en `assets/source/blender/`; si son pesados, no hace falta commitearlos.

## Estructura de salida

```
assets/models/zombies/zombie_modular.glb
assets/models/weapons/bat.glb
assets/models/weapons/blade.glb        (hacha o machete; ver guía de armas)
assets/models/weapons/spear.glb
assets/models/weapons/shotgun.glb
assets/models/weapons/rifle.glb
assets/source/blender/                 (opcional, fuentes .blend)
```

## Flujo de trabajo recomendado

1. Modelar el zombie por partes y las armas según sus guías.
2. **Primera entrega útil:** zombie modular con armadura en T-pose, sin animaciones; armas estáticas. Con eso se valida escala, orientación, nombres, pivotes y desprendimiento.
3. **Segunda entrega:** clips de Mixamo integrados en el mismo GLB del zombie (ver [rig-y-animaciones.md](rig-y-animaciones.md)).
4. Avisar al agente con la lista de archivos entregados. La integración reemplaza los placeholders sin cambiar la lógica.

## Validación en Godot

Antes de dar un GLB por terminado:

1. Copiarlo a la carpeta de salida e importarlo en una escena temporal de Godot.
2. **Zombie:** debe medir ~1.80 m en `Y`, tener los pies en `Y ≈ 0` y mirar hacia `-Z`. Colocá un `Marker3D` en `(0, 1.5, -1)`: debe quedar delante de la cara.
3. **Armas:** el origen debe quedar en el agarre y el cañón/punta hacia `-Z`. La longitud total debe coincidir con la tabla de la guía de armas.
4. Revisar en el árbol de escena que los nombres de mallas y huesos sean los esperados.
5. Si hay animaciones, comprobar que el `AnimationPlayer` lista los clips con los nombres exactos.

## Checklist de exportación

Para cualquier GLB:

- [ ] Escala y orientación correctas (validadas en Godot).
- [ ] Nombres exactos.
- [ ] Transformaciones aplicadas; sin escalas raras en padres.
- [ ] Sin cámaras, luces ni colliders.
- [ ] Sin Draco; sin texturas faltantes.
- [ ] Materiales Principled simples.
- [ ] Presupuesto de triángulos respetado.

Para el zombie, además:

- [ ] **10 mallas separadas:** `Head`, `Torso`, `ArmL_Upper`, `ArmL_Lower`, `ArmR_Upper`, `ArmR_Lower`, `LegL_Upper`, `LegL_Lower`, `LegR_Upper`, `LegR_Lower`.
- [ ] Tapas de corte en ambos lados de cada unión (cuello, hombros, codos, caderas y rodillas), con material `Stump`.
- [ ] T-pose, mirando a `+Y` en Blender (→ `-Z` en Godot), pies en `Y = 0`, altura 1.80 m.
- [ ] Una sola armadura; cada malla desprendible solo se mueve con los huesos de esa parte.
- [ ] Nombres de huesos Mixamo conservados.
- [ ] Pistas NLA con nombres de clips en `snake_case` (si ya hay animaciones).

Para las armas, además:

- [ ] Un solo objeto de malla por arma (o subobjetos claramente nombrados).
- [ ] Sin armadura, sin animaciones y sin colliders.
- [ ] Origen en el centro del agarre principal y largo total según la tabla.
