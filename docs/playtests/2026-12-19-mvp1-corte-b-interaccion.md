# Playtest — MVP-1 corte B "Interacción, stealth y soga" (2026-12-19)

- **Build:** 9221e04 (inicio en `db151a8`; luces interiores en `54b0157`, acceso a la soga en `9221e04`)
- **Tester:** Ulysses
- **Godot:** 4.8 stable, Forward+
- **Duración:** no cronometrada
- **Resultado:** no informado

## Qué se probó

- Puerta sur, puerta interior, ventana inferior, ventana superior, cortina superior y soga.
- Interacción con E desde ambas caras y prompt del HUD.
- Links dinámicos de puertas/ventanas y cruce TRAVERSE de la horda.
- Percepción (cono, línea de visión, memoria), SEARCH y SIEGE de la horda.
- Descenso por soga visible y vulnerable.
- Navegación, pozo, patio, escalera y combate de los cortes previos.
- Luces interiores agregadas durante el playtest (`Lights/LightGround`, `Lights/LightUpper`).

## Checklist

- [X] El prompt aparece al mirar un asa desde ambas caras y desaparece al no apuntar.
- [X] E abre/cierra puerta sur y puerta interior; la hoja y el link cambian a la vez.
- [X] La puerta cerrada bloquea zombies y visión; la abierta deja pasar a la horda con un paso legible (~0,4 s).
- [X] La ventana inferior funciona igual desde dentro y desde el patio.
- [X] La ventana superior y la cortina se operan desde el interior; la soga se ve y solo se usa con la ventana abierta.
- [X] La cortina cerrada corta la visión del zombie; al abrirla vuelve a detectar al jugador.
- [X] Un zombie que pierde al jugador va a la última posición, busca y luego merodea cerca de la casa/patio; no se congela ni se queda en el spawn.
- [X] Si una puerta/ventana se cierra mientras un zombie se acerca, no cruza y recalcula su ruta.
- [X] Durante el descenso por soga no se ataca/empuja/interactúa, pero el zombie puede ver y golpear al jugador.
- [X] La horda no atraviesa paredes cerradas ni umbrales sin link.
- [X] Navegación, pozo, patio, escalera y combate de cortes previos siguen funcionando.
- [X] 10 zombies a 60 FPS (o al menos 30).
- [X] Sin audio: se anota si el feedback visual (prompt, Gaze, puertas, cortina) alcanza.

## Resultado

- **Funcionó:** 1–8 y 10–13 en la primera pasada; 5 y 9 tras el fix de la soga. El feedback visual alcanza sin audio.
- **Confundió:** En la primera pasada la soga superior no respondía a E: el área de interacción a la altura del alféizar quedaba tapada por la hoja abierta y el cuerpo visible de la soga no tenía área. También se intentó subir por la soga; el diseño aprobado es one-way y el ascenso quedó como decisión abierta.
- **Rompió:** Nada tras los fixes.
- **Se corta / se cambia:** Se agregaron luces interiores (`54b0157`) y se extendió el área de la soga con guard de planta alta (`9221e04`).
- **Nota de feel (1–5):** 5
- **Decisión:** pasar al corte C; ascenso por soga a decidir antes de abrir el corte C.
