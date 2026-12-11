# Statement of Intent — Zombar

- **Estado:** confirmado
- **Fecha:** 2026-12-10
- **Nombre:** Zombar

## Resultado

Survival 3D de zombies en un mundo continuo, con dos estilos de vida posibles: asentarte y fortificar, o ser nómada y migrar. Combate melee con empujones y gestión de hordas al estilo Project Zomboid, e interacción densa con el entorno: ventanas, puertas, cortinas, barricadas, escaleras y descenso con soga. Stats de supervivencia (salud, stamina, hambre, sed, temperatura, sueño), reloj y ciclo día/noche. Terreno y edificios deformables y destructibles. Armas a distancia (arcos, ballestas, fusiles) como capa eventual. Menos realista y más arcade que Project Zomboid.

## Usuario

Jugadores de Project Zomboid y Surroundead que quieren una experiencia 3D menos simulacionista, y el propio desarrollador como jugador y autor del proyecto.

## Por qué ahora

Proyecto serio a largo plazo que también sirve como pieza de portfolio y como aprendizaje. El objetivo de esta fase es empezar con orden: entorno, spec y ruta de MVP, en lugar de acumular prototipos sueltos.

## Éxito

Una build jugable que un par de amigos prueben y sobre la que den feedback. Idealmente, que el propio desarrollador quiera volver a jugarla. La publicación eventual será en itch.io; Steam queda fuera de momento.

## Restricciones

- Un solo desarrollador.
- ~10 horas por semana de forma sostenida.
- Sin experiencia previa en Godot ni en 3D serio; sí hay experiencia fuerte de programación (JS, Python, Go, Ruby, Java; backend, frontend, game dev, IA).
- Estética low-poly/semi-estilizada.
- Plataforma principal: PC Windows (itch.io).

## Decisiones de diseño confirmadas

- Nombre: **Zombar**.
- Cámara: primera persona por defecto; se puede alternar a tercera.
- Cortinas: mecánica de stealth (bloquean la línea de visión de los zombies).
- Destrucción: híbrido — terreno voxel (V1), edificios de malla modular con piezas destructibles y props pre-fracturados (MVP). Ver [ADR-001](../decisions/0001-terrain-and-destruction.md).
- Navegación: por capas — navmesh + links de traversal + movimiento local, con `NavigationService` como contrato para la IA; rebake por chunk con voxels en V1. Ver [ADR-002](../decisions/0002-navigation-and-traversal.md).
- Mundo: chunks + gramática de pueblos, con biomas/climas (frío, soleado, etc.) en V1.
- Arte: assets CC0 + arte propio, estética low-poly/semi-estilizada.
- Idioma: inglés primero, español después; arquitectura i18n desde el inicio.
- Motor: Godot 4.8 estable, GDScript, renderer Forward+.
- Orden del MVP: MVP-0 "La horda" → MVP-1 "La casa".

## Fuera de alcance por ahora

- Multijugador.
- Steam.
- Fotorrealismo.
- Simulación realista profunda.
- Construir el juego completo antes de validar el bucle.
