# Guía — Armas

- **Carpeta de salida:** `assets/models/weapons/`
- **Uso:** armas de MVP-2 en primera persona y como pickups en el mundo.
- **Convenciones generales:** ver [README.md](README.md).

## Set de armas de MVP-2

| Archivo | Arma | Rol en combate |
|---|---|---|
| `bat.glb` | Bate | Melee de cleave amplio, knockback y stagger; gasta más stamina cuantos más objetivos golpea. |
| `blade.glb` | Arma filosa (hacha o machete) | Melee de desmembramiento: corta brazos, piernas y cabeza con más facilidad. |
| `spear.glb` | Lanza / palo largo | Melee de alcance, un solo objetivo, bajo costo de stamina. |
| `shotgun.glb` | Escopeta | Disparo de dispersión a corta distancia; los perdigones pueden dar en zonas distintas. |
| `rifle.glb` | Rifle | Disparo preciso de largo alcance; la mira define exactamente la zona. |

No hace falta modelar manos ni brazos en primera persona para MVP-2. El arma se ancla al pivote de cámara por el agarre; si más adelante se agregan brazos, se modelan aparte.

## Convenciones de origen y ejes

- **Origen:** centro del agarre principal (la mano que sostiene el arma: empuñadura del bate, mango del hacha/machete, mano de la lanza, mano del gatillo en escopeta y rifle).
- **Dirección:** el arma se extiende hacia **`-Z`** en el GLB final (cañón, punta o cabeza del hacha hacia adelante). En Blender eso es hacia **`+Y`**.
- **Arriba:** `+Y` en el GLB (`+Z` en Blender). En el hacha, el filo mira hacia abajo (`-Y` en el GLB) en pose neutral.
- **Detrás del origen:** la culata o pomo queda hacia `+Z` (en Blender `-Y`). Las medidas de la tabla indican cuánto hay de cada lado del origen.
- **Sin armadura, sin animaciones y sin colliders.** Son mallas estáticas; el código agrega colisión, pivote de vista y animación procedural.
- **Un solo objeto de malla por arma** (o subobjetos claramente nombrados si hace falta).
- **Marcas opcionales:** podés agregar un empty llamado `Muzzle` en la boca del cañón de escopeta/rifle y `Tip` en la punta de la lanza. El código no depende de ellos, pero sirven para efectos futuros.

## Dimensiones de referencia

Son medidas iniciales; se pueden ajustar ±10 % manteniendo el origen, la orientación y la escala relativa al zombie de 1.80 m.

| Arma | Largo total | Desde el origen | Sección / detalles | Triángulos |
|---|---:|---|---|---:|
| Bate | 0.85 m | Pomo a `+Z 0.10`; punta a `-Z 0.75` | Mango Ø 0.030 m; barril hasta Ø 0.065 m; pomo simple | 500–900 |
| Hacha (recomendada) | 0.80 m | Pomo a `+Z 0.12`; cabeza a `-Z 0.68` | Mango Ø 0.032 m; cabezal de 0.20–0.22 m de alto y filo de 0.10–0.12 m, filo hacia `-Y` | 700–1,200 |
| Machete (alternativa) | 0.70 m | Pomo a `+Z 0.10`; punta a `-Z 0.60` | Mango Ø 0.030 m; hoja de 0.05–0.07 m de ancho, leve curvatura | 600–1,000 |
| Lanza | 2.10 m | Pomo a `+Z 0.95`; punta a `-Z 1.15` | Asta Ø 0.030 m; punta de hoja de 0.18–0.22 m | 500–900 |
| Escopeta | 1.00 m | Culata a `+Z 0.26`; boca a `-Z 0.74` | Caño Ø 0.028 m; cajón ≤ 0.06 m de ancho; corredera delantera; miras simples | 800–1,600 |
| Rifle | 1.10 m | Culata a `+Z 0.28`; boca a `-Z 0.82` | Caño Ø 0.025 m; culata de madera; mira abierta o mira telescópica simple opcional | 900–1,700 |

## Materiales y estilo

- Low-poly/semi-estilizado, silueta clara y legible en primera persona.
- Materiales simples: `Weapon_Wood` (marrón madera), `Weapon_Metal` (gris metálico, roughness media), opcional `Weapon_Grip` (goma/oscuro). Máximo 2–3 materiales por arma.
- Sin texturas fotorrealistas ni detalles que desaparezcan a 1 m; formas grandes y limpias.
- Evitá geometría enorme o muy cercana al origen: la cámara del jugador tiene `near = 0.05 m`, FOV 75° y está a 1.60 m del piso.

## Anclaje en primera persona y como pickup

- **Primera persona:** el arma se cuelga de un pivote de cámara por su origen (el agarre). El código aplica un desplazamiento por arma; mantener el origen en el centro del agarre hace que el arma rote de forma natural al hacer swing, retroceso o recarga.
- **Pickup en el mundo:** se usa la misma malla; el código la apoya o inclina y le agrega collider y prompt. No incluyas colliders en el GLB.
- **Sin manos:** no hace falta incluir dedos, manos ni mangas en el GLB. Si el modelo de arma se ve "flotando" en la primera pasada, es lo esperado.

## Exportación y validación

1. Modelá con el arma mirando a `+Y` en Blender, `+Z` arriba y el origen en el agarre.
2. Aplicá transformaciones (`Ctrl+A > All Transforms`).
3. Exportá como `glTF Binary (.glb)` con `+Y Up`, sin Draco, sin cámaras ni luces.
4. Guardá en `assets/models/weapons/<nombre>.glb`.
5. En Godot, colocá el GLB en el origen: la punta/cañón debe apuntar a `-Z` y el largo total debe coincidir con la tabla.

## Checklist de aceptación por arma

- [ ] Un solo objeto de malla (o subobjetos nombrados).
- [ ] Origen en el centro del agarre principal.
- [ ] Cañón/punta/cabeza hacia `-Z` en Godot (`+Y` en Blender); arriba en `+Y`.
- [ ] Largo y secciones dentro de la tabla.
- [ ] Transformaciones aplicadas; escala 1.
- [ ] Sin armadura, animaciones, colliders, luces ni cámaras.
- [ ] Materiales simples; presupuesto de triángulos respetado.
- [ ] Validado en Godot.

## Pendiente de decisión

El arquetipo `blade` puede ser **hacha** (recomendada para el primer modelo por su silueta de corte) o **machete**. Las dos medidas están en la tabla; se elige una para la primera entrega y la otra queda como variante. El código usa los mismos números de arquetipo para cualquiera de las dos.
