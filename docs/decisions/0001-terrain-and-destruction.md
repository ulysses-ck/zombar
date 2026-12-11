# ADR-001: Terreno deformable y destrucción

## Estado

Aceptado — con spike técnico pendiente para V1.

## Fecha

2026-12-10

## Contexto

Zombar necesita un mundo continuo y alterable: el jugador debe poder deformar el terreno y destruir edificios. El proyecto lo lleva un solo desarrollador, ~10 h/semana, sin experiencia previa en Godot/3D, con estética low-poly, objetivo inicial de una build para amigos (MVP) y luego una demo en itch.io (V1).

La visión mezcla tres referencias que suelen confundirse:

- **Astroneer:** terreno voxel verdadero; se cava en cualquier dirección, con túneles y cuevas.
- **Valheim:** terreno heightmap 2.5D; se cava hacia abajo y se levanta terreno, pero no hay túneles ni overhangs; las cuevas son instancias aparte.
- **Project Zomboid:** edificios y props de malla/tiles con cámara isométrica; la destrucción es mayormente por estados (ventanas/puertas) y props, no fractura de mesh.

## Decisión

Adoptar una estrategia híbrida:

1. **Terreno:** voxel por chunks para V1, con edición en tiempo real. Implementación preferida: Voxel Tools 1.7 de Zylann en su edición GDExtension (Godot 4.5+), con la edición Module (build propio de Godot) como fallback si GDExtension no rinde o no es compatible con la versión fijada.
2. **Edificios:** mallas modulares (paredes, pisos, puertas, ventanas) con piezas destructibles; no voxelizar los edificios. La destrucción estructural se resuelve por piezas y estados, con piezas pre-fracturadas donde haga falta.
3. **Props:** mallas pre-fracturadas para el MVP (puerta/caja), y un catálogo mayor en V1.
4. **CSG:** solo para blockout/prototipado de niveles; no para destrucción en runtime.
5. **Fractura de mesh en runtime:** se descarta para el MVP y no es la dirección principal; se reevalúa solo si una pieza concreta lo justifica.

El MVP no implementa terreno voxel ni generación procedural: usa una casa hecha a mano y un prop pre-fracturado. El terreno voxel y la generación de pueblos son V1, precedidos por un spike de rendimiento.

## Alternativas consideradas

### Voxel terrain (Astroneer-like)

**Pros**

- Deformación real en cualquier dirección: túneles, cuevas, overhangs, cráteres.
- Encaja con un mundo infinito por chunks y con guardar solo los deltas de edición.
- Un solo modelo de datos para terreno y excavación.
- Voxel Tools ya ofrece chunks, LOD, Transvoxel, colisión y paging infinito.

**Contras**

- Es la opción más cara: meshing, LOD, memoria, colisión y edición en tiempo real.
- En Godot no es nativo: depende de Voxel Tools (GDExtension más reciente y menos testeada que la edición Module, o build propio del engine).
- Texturizado y arte más difíciles (materiales triplanar, transiciones).
- Navegación de zombies sobre terreno editable: hornear navmesh por chunk es caro; hay que evaluar grid/A* o restringir la IA.
- Curva de aprendizaje alta; riesgo de que el proyecto se convierta en "hacer un motor voxel" en vez de un juego.

### Heightmap terrain (Valheim-like, Terrain3D)

**Pros**

- Mucho más simple y barato: una altura por celda, mesh por región, LOD.
- Terrain3D es un GDExtension C++ maduro y popular para Godot 4, con escultura, agujeros, pintado y follaje.
- Colisión y navmesh más fáciles; pipeline de arte más predecible.
- Permite trincheras, cráteres y montículos (suficiente para muchos juegos de supervivencia).

**Contras**

- No hay túneles, cuevas ni overhangs reales.
- La deformación es 2.5D; no es "cavar como Astroneer".
- Las cuevas, si se quieren, hay que resolverlas como escenas/instancias aparte.

### Mallas modulares + props pre-fracturados (PZ-like)

**Pros**

- Barato en runtime y fácil de testear.
- Control artístico total; piezas hechas a mano.
- Compatible con navmesh, interiores, UVs y colisión.
- Ideal para el MVP y para edificios.

**Contras**

- Solo se destruye lo que se modeló para destruirse.
- Memoria y cantidad de assets crecen con la variedad.
- No permite cortes arbitrarios.
- Los edificios no se deforman como el terreno; se rompen por piezas.

### Fractura de mesh en runtime

**Pros**

- Destrucción arbitraria y muy vistosa.
- Buena para paredes u objetos especiales.

**Contras**

- Coste de CPU/GPU y picos de frame.
- Geometría robusta (manifold, UVs, normales, colisión) es difícil.
- En GDScript es inviable a escala; requeriría C++/GDExtension.
- Rompe navmesh y complica la integridad estructural.
- No es necesario para validar la fantasía.

### CSG

**Pros**

- Nativo de Godot; rápido para blockout y cortes simples.
- Útil para prototipar la casa.

**Contras**

- La documentación de Godot lo marca como herramienta de prototipado.
- Sin UV mapping; rendimiento y topología limitados.
- No es un sistema de destrucción para shipping.

## Consecuencias

- El MVP queda aislado de la parte más riesgosa: se valida el feel de combate/interacción sin depender del voxel.
- V1 empieza con un spike de terreno voxel con métricas explícitas: tamaño de chunk, FPS, tiempo de meshing, memoria, colisión y navegación.
- Si el spike falla, el fallback es Terrain3D (heightmap): se pierden túneles/overhangs, pero se gana viabilidad.
- Los edificios se mantienen como mallas modulares; la destrucción estructural se hace por piezas, no por voxelización.
- La IA de zombies sobre terreno deformable es un riesgo abierto: se decide en el spike si se usa navmesh dinámico, grid A* o navegación restringida a zonas pobladas.
- El proyecto asume una dependencia de terceros (Voxel Tools o Terrain3D); hay que fijar versión y probar el export a Windows.

## Referencias

- Godot 4.8 estable (10 dic 2026); 4.7 sigue soportado.
- Voxel Tools (Zylann): https://github.com/Zylann/godot_voxel — edición Module y GDExtension; GDExtension para Godot 4.4.1+ (release 1.7 orientada a 4.5+). Validar compatibilidad con 4.8 en el spike de V1.
- Terrain3D: https://github.com/TokisanGames/Terrain3D — heightmap, GDExtension C++, LOD, escultura, pintado.
- Godot CSG: https://docs.godotengine.org/en/stable/tutorials/3d/csg_tools.html — herramienta de prototipado, sin UV mapping.
