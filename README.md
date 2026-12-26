# Zombar

Survival 3D de zombies en un mundo continuo, con vida de base o nómada, combate simcade con desmembramiento y un entorno deformable y destructible. Estética low-poly/semi-estilizada.

## Estado

MVP-0 "La horda", el corte A de MVP-1 "La casa navegable" y el corte B de MVP-1 "Interacción, stealth y soga" están aprobados y jugados; los diseños del corte C de MVP-1 "Defensa" y de MVP-2 "Combate simcade y desmembramiento" también están aprobados. Siguiente paso: planificar e implementar el corte C de MVP-1. El objetivo es publicar una build jugable en itch.io para público abierto.

## Publicación

- Destino principal: itch.io, build para PC Windows.
- Público abierto; inglés primero y español después.
- Steam queda fuera de momento.

## Documentación

- [Statement of Intent](docs/intent/zombar.md)
- [Capability Map](spec/capability-map.md)
- [Spec del MVP](spec/SPEC-mvp.md)
- [Diseño MVP-0: La horda](docs/superpowers/specs/2026-12-13-mvp0-la-horda-design.md)
- [Diseño MVP-1: La casa](docs/superpowers/specs/2026-12-15-mvp1-la-casa-design.md)
- [Diseño MVP-1 corte B: Interacción, stealth y soga](docs/superpowers/specs/2026-12-18-mvp1-corte-b-interaccion-design.md)
- [Diseño MVP-1 corte C: Defensa](docs/superpowers/specs/2026-12-26-mvp1-corte-c-defensa-design.md)
- [Diseño MVP-2: Combate simcade](docs/superpowers/specs/2026-12-18-mvp2-combate-simcade-design.md)
- [Guías de arte](docs/art/README.md)
- [ADR-001: Terreno y destrucción](docs/decisions/0001-terrain-and-destruction.md)
- [ADR-002: Navegación y traversal](docs/decisions/0002-navigation-and-traversal.md)

## Stack previsto

- Godot 4.8 (estable) + GDScript
- Renderer Forward+
- GUT para tests de lógica
- Export principal: Windows (itch.io)
- i18n con el sistema de traducciones de Godot (inglés primero)

## Cómo correr

- `./tools/bootstrap.sh` — prepara el entorno: descarga Godot, GUT y gdtoolkit en `.tools/` y `.venv/`.
- `./tools/test.sh` — ejecuta la suite completa de tests GUT en headless.
- `./tools/test.sh -gtest=res://tests/unit/test_game_clock.gd` — ejecuta solo ese script.
- `./tools/test.sh -gdir=res://tests/unit` — ejecuta solo los tests de ese directorio.
- `./tools/check.sh` — formateo (`gdformat`), lint (`gdlint`) y tests.

Las ejecuciones enfocadas con `-gtest` o `-gdir` no ejecutan el resto de la suite.

Para abrir el proyecto en el editor de Godot 4.8:

- Linux: `./.tools/godot/godot --path . --editor` (requiere un entorno gráfico).
- Windows: abrir la carpeta del proyecto con el editor de Godot 4.8.

El binario Linux de `.tools/` se usa para los tests headless y, con un entorno gráfico, también puede abrir el editor; el editor de Windows es el que se usa para probar el juego manualmente.

## Controles

- WASD: mover.
- Ratón: mirar.
- Shift: correr.
- Space: saltar.
- Clic izquierdo: atacar (bate).
- Clic derecho: empujar.
- C: alternar primera/tercera persona.
- E: interactuar (reservado para el corte B).
- Esc: liberar o recapturar el ratón.
- R: reiniciar al terminar la partida.
- F3: toggle de rebake en debug (herramienta de desarrollo).

## Licencia

El código y los assets originales de Zombar se publican bajo la [licencia MIT](LICENSE). Los componentes de terceros conservan sus propias licencias; consulta [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
