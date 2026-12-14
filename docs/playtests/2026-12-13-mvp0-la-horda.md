# Playtest — MVP-0 "La horda" (2026-12-13)

- **Build:** 577d1ee
- **Tester:** Ulysses
- **Godot:** 4.8 stable, Forward+
- **Duración:** no cronometrada (dos partidas: muerte y amanecer)
- **Resultado:** muerte y amanecer

## Qué se probó

- Noche completa de 5 minutos, 10 zombies en 4 oleadas.
- Bate, empuje, stamina, sprint, salud y muerte.
- HUD, pista de controles, pantalla de fin y reinicio.
- Iluminación de 18:00 a 06:00.

## Checklist

- [X] La pista de controles se lee y desaparece sola o con el primer input.
- [X] El bate conecta con 1–3 zombies y el golpe se lee (flash, knockback, stagger).
- [X] Un zombie detrás del jugador no recibe daño.
- [X] El empuje abre espacio de forma clara y cuesta stamina.
- [X] La stamina limita el spam y el sprint; la barra parpadea al rechazar un golpe.
- [ ] La horda presiona sin formar un bloque ni trabarse en pilares o plataforma.
- [X] La noche se oscurece de forma legible; el HUD muestra salud, stamina y reloj.
- [X] La muerte termina la partida y el reinicio funciona.
- [X] El amanecer termina la partida con el mensaje de supervivencia.
- [X] Salir desde el panel cierra el juego.
- [X] Se mantienen 60 FPS (o al menos 30) con 10 zombies.
- [X] Sin audio: se anota si el feedback visual alcanza.

## Resultado

- **Funcionó:** controles, bate, zombie detrás no recibe daño, empuje abre espacio, sistema de stamina, ciclo dia/noche, y los FPS no decaen de 60
- **Confundió:** los zombies se amontonan, pero al hacerlo alrededor de la estructura del centro, comienza a dar un bug donde no pueden acomodarse bien y se mueven muy rápido en ese pequeño espacio, parpadeando su cuerpo
- **Rompió:** los zombies no pueden subir por las escaleras, o las estructuras que se forman como una en el centro, tampoco pueden rodear estructuras, se quedan como quietos, en vez de rodear una estructura. cambia su comportamiento solo si el jugador se mueve a otro lugar
- **Se corta / se cambia:** —
- **Nota de feel (1–5):** 4
- **Decisión:** pasar a MVP-1
