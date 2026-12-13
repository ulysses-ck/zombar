# Statement of Intent — Zombar

- **Estado:** confirmado
- **Fecha:** 2026-12-10
- **Actualizado:** 2026-12-12
- **Nombre:** Zombar

## Resultado

Survival 3D de zombies en un mundo continuo, con dos estilos de vida posibles: asentarte y fortificar, o ser nómada y migrar. Combate melee con empujones y gestión de hordas, con un enfoque arcade y directo, e interacción densa con el entorno: ventanas, puertas, cortinas, barricadas, escaleras y descenso con soga. Stats de supervivencia (salud, stamina, hambre, sed, temperatura, sueño), reloj y ciclo día/noche. Terreno y edificios deformables y destructibles. Armas a distancia (arcos, ballestas, fusiles) como capa eventual. Menos realista y más arcade.

## Usuario

Jugadores de survival 3D que quieren una experiencia menos simulacionista y más directa, y el propio desarrollador como jugador y autor del proyecto.

## Por qué ahora

Proyecto serio a largo plazo pensado como juego final para publicación abierta en itch.io, además de pieza de portfolio y aprendizaje. El objetivo de esta fase es empezar con orden: entorno, spec y ruta de MVP, en lugar de acumular prototipos sueltos.

## Éxito

Publicar en itch.io una build jugable para público abierto, con feedback real de jugadores. Idealmente, que el propio desarrollador quiera volver a jugarla. Steam queda fuera de momento.

## Restricciones

- Un solo desarrollador.
- ~10 horas por semana de forma sostenida.
- Sin experiencia previa en Godot ni en 3D serio; sí hay experiencia fuerte de programación (JS, Python, Go, Ruby, Java; backend, frontend, game dev, IA).
- Estética low-poly/semi-estilizada.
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
- Cortinas: mecánica de stealth (bloquean la línea de visión de los zombies).
- Destrucción: híbrido — terreno voxel (V1), edificios de malla modular con piezas destructibles y props pre-fracturados (MVP). Ver [ADR-001](../decisions/0001-terrain-and-destruction.md).
- Navegación: por capas — navmesh + links de traversal + movimiento local, con `NavigationService` como contrato para la IA; rebake por chunk con voxels en V1. Ver [ADR-002](../decisions/0002-navigation-and-traversal.md).
- Mundo: chunks + gramática de pueblos, con biomas/climas (frío, soleado, etc.) en V1.
- Arte: assets CC0 + arte propio, estética low-poly/semi-estilizada.
- Licencia: MIT para el código y los assets originales; los componentes de terceros conservan sus licencias.
- Idioma: inglés primero, español después; arquitectura i18n desde el inicio.
- Motor: Godot 4.8 estable, GDScript, renderer Forward+.
- Orden del MVP: MVP-0 "La horda" → MVP-1 "La casa".

## Fuera de alcance por ahora

- Multijugador.
- Steam.
- Fotorrealismo.
- Simulación realista profunda.
- Construir el juego completo antes de validar el bucle.
