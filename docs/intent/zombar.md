# Statement of Intent — Zombar

- **Estado:** confirmado
- **Fecha:** 2026-12-10
- **Actualizado:** 2026-12-18
- **Nombre:** Zombar

## Resultado

Survival 3D de zombies en un mundo continuo, con dos estilos de vida posibles: asentarte y fortificar, o ser nómada y migrar. Combate simcade: más físico y táctico que arcade, sin llegar a simulación profunda. La economía de stamina, el alcance y la zona de golpe importan; los zombies son cuerpos modulares que se desmembran y cada pieza perdida cambia la amenaza. Set de armas con roles distintos y un inventario restringido para MVP-2 (un arma melee, un arma a distancia y munición). Interacción densa con el entorno: ventanas, puertas, cortinas, barricadas, escaleras y descenso con soga. Stats de supervivencia (salud, stamina, hambre, sed, temperatura, sueño), reloj y ciclo día/noche. Terreno y edificios deformables y destructibles. Mundo abierto y supervivencia completa en V1; el MVP valida el bucle en una casa.

## Usuario

Jugadores de survival 3D que quieren una experiencia con peso físico y lectura táctica —armas con roles, zonas de golpe, desmembramiento y economía de stamina— sin la lentitud de un simulador, y el propio desarrollador como jugador y autor del proyecto.

## Por qué ahora

Proyecto serio a largo plazo pensado como juego final para publicación abierta en itch.io, además de pieza de portfolio y aprendizaje. El objetivo de esta fase es empezar con orden: entorno, spec y ruta de MVP, en lugar de acumular prototipos sueltos.

## Éxito

Publicar en itch.io una build jugable para público abierto, con feedback real de jugadores. Idealmente, que el propio desarrollador quiera volver a jugarla. Steam queda fuera de momento.

## Restricciones

- Un solo desarrollador.
- ~10 horas por semana de forma sostenida.
- Sin experiencia previa en Godot ni en 3D serio; sí hay experiencia fuerte de programación (JS, Python, Go, Ruby, Java; backend, frontend, game dev, IA).
- Estética low-poly/semi-estilizada.
- El zombie modular y las armas los modela el desarrollador en Blender; el agente aporta guías, placeholders, integración y lógica. Las animaciones propias reemplazan a Mixamo más adelante.
- Plataforma principal: PC Windows (itch.io).

## Publicación

- Destino: itch.io, build pública para PC Windows.
- El proyecto se plantea como un juego completo para público abierto, no solo como una demo técnica.
- Código y assets originales bajo licencia MIT; los componentes de terceros conservan sus licencias.
- Inglés primero; español después.

## Originalidad y referencias

Zombar se inspira en el género survival 3D, no en la expresión concreta de ninguna obra: el código, el arte, el audio, los textos y los niveles son originales o de licencia compatible. Las mecánicas de género no se copian de un juego concreto; las decisiones de diseño se documentan en los ADRs. La marca y la futura página de tienda no usarán nombres, logos ni assets de otros juegos.

## Decisiones de diseño confirmadas

- Nombre: **Zombar**.
- Cámara: primera persona por defecto; se puede alternar a tercera.
- Combate simcade:
  - Economía de stamina: acertar a un zombie hace daño completo; acertar a más aplica caída porcentual de daño por objetivo extra y sube el coste de stamina según cuántos objetivos golpee el arco (3 vs 5 importa).
  - Daño por zona según la puntería: la mira en primera persona define la zona. Rifle con ray exacto; escopeta con cono de perdigones que pueden dar en zonas distintas; melee a la altura del swing; cleave con caída de daño.
  - Zombie modular con cabeza, torso, brazos y piernas separables.
    - Sin piernas: se arrastra hacia el jugador y muerde si lo alcanza.
    - Sin brazos: solo puede morder con la cabeza cuando está cerca.
    - Salud a 0 con cabeza intacta: no muere; queda tullido, lento/inmóvil, muerde si el jugador pasa cerca y hay que rematarlo. Cabeza destruida: muerte segura.
    - Los tullidos no desaparecen solos; rematarlos cuesta tiempo, stamina o munición.
  - Armas de MVP-2: bate, arma filosa (hacha o machete), lanza o palo largo, escopeta y rifle. Los roles se diferencian por alcance y cantidad de objetivos, no solo por daño.
  - Inventario restringido de MVP-2: un arma melee, un arma a distancia y munición contada en el HUD, con recarga y recogida de armas y munición.
- Arte de MVP-2: zombie modular y armas modelados en Blender según las guías de `docs/art/`; rig compatible con Mixamo primero, animaciones propias después. La casa y los props siguen en graybox/CC0 durante MVP-2.
- Cortinas: mecánica de stealth (bloquean la línea de visión de los zombies).
- Destrucción: híbrido — terreno voxel (V1), edificios de malla modular con piezas destructibles y props pre-fracturados (MVP). Ver [ADR-001](../decisions/0001-terrain-and-destruction.md).
- Navegación: por capas — navmesh + links de traversal + movimiento local, con `NavigationService` como contrato para la IA; rebake por chunk con voxels en V1. Ver [ADR-002](../decisions/0002-navigation-and-traversal.md).
- Mundo: chunks + gramática de pueblos, con biomas/climas (frío, soleado, etc.) en V1.
- Arte: assets CC0 + arte propio, estética low-poly/semi-estilizada.
- Licencia: MIT para el código y los assets originales; los componentes de terceros conservan sus licencias.
- Idioma: inglés primero, español después; arquitectura i18n desde el inicio.
- Motor: Godot 4.8 estable, GDScript, renderer Forward+.
- Orden de hitos: MVP-0 "La horda" → MVP-1 "La casa" → MVP-2 "Combate simcade y desmembramiento".

## Fuera de alcance por ahora

- Multijugador.
- Steam.
- Fotorrealismo.
- Simulación realista profunda.
- MVP-2: crafting, inventario ampliado (mochilas, fundas, bolsas de munición, riñonera), más armas, arte final del entorno y animaciones propias en la primera pasada.
- Construir el juego completo antes de validar el bucle.
