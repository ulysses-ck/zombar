# Zombar

Survival 3D de zombies en un mundo continuo, con vida de base o nómada, combate melee de hordas y un entorno deformable y destructible. Menos simulacionista y más arcade que Project Zomboid, con estética low-poly/semi-estilizada.

## Estado

Base jugable en construcción. Primer corte: movimiento y cámara en sala graybox.

- [Statement of Intent](docs/intent/zombar.md)
- [Capability Map](spec/capability-map.md)
- [Spec del MVP](spec/SPEC-mvp.md)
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
- V: alternar primera/tercera persona.
- Clic: capturar; Esc: liberar o recapturar (todavía no hay menú de pausa).

## Licencia

Por definir.
