# Conceptos: hoja de personaje de Brasa y maqueta del HUD

Fecha: 2026-12-18 · Estilo: B vectorial + atmósfera de A (ver [guía de estilo](../guia-estilo.md))

## Maqueta del HUD v0.1

![HUD](hud-maqueta/hud-maqueta.png)

Fuente editable: [`hud-maqueta/hud.html`](hud-maqueta/hud.html). Es HTML/CSS/SVG hecho a
mano sobre la escena B, renderizado a 2560×1440. Sirve de especificación para montar el
HUD en Godot (cada bloque pasa a ser un `Control`). Para volver a renderizarlo, se abre
el HTML con Chromium a 1280×720 y `deviceScaleFactor: 2`.

| Zona | Elemento | Nota de diseño |
|---|---|---|
| Arriba izquierda | Tarjeta del jugador (retrato, marca de equipo ●, vida, combustible) | Borde amarillo = turno activo |
| Arriba derecha | Tarjeta del rival (marca ◆, nivel de IA) | La franja blanca en la vida es el daño reciente, que se vacía con retardo |
| Arriba centro | Turno, temporizador circular, viento (flecha + número) | El anillo del temporizador se vacía; al llegar a 5 s parpadea |
| Junto al personaje | Arco de apuntado de 0°–90°, rango óptimo del personaje en amarillo, lectura "47°" | El ángulo se ajusta arrastrando sobre el arco |
| Abajo izquierda | ◀ ▶ moverse y combustible restante | Botones de 76 px (≥ 48 dp) |
| Abajo centro | Barra de potencia con marca **ANT.** (potencia del tiro anterior) | Mantener pulsado DISPARAR para cargar y soltar para disparar |
| Abajo derecha | DISPARAR (132 px), especial con tiempo de espera, 3 ítems con contador | Curación, Doble disparo, Escudo |

**Tipografía:** Fredoka (OFL 1.1), redondeada y con buena lectura en pantallas pequeñas.
El centro de la pantalla queda libre para la trayectoria y el impacto.

## Hoja de personaje de Brasa (concepto)

![Brasa (miniatura)](personajes/brasa-hoja-canva-miniatura.png)

Generada con Canva. **Aquí solo está la miniatura (198×112)**, porque el servidor de
imágenes de Canva está bloqueado en este entorno. El original a tamaño completo está en
tu cuenta: [abrir en Canva](https://www.canva.com/M/MAHeGNxBPVk). Muestra 5 poses
(frente, perfil, 3/4, disparo y golpe) y la paleta.

> **Decisión (2026-12-18):** la silueta oficial de Brasa es la del **golem de lava de la
> escena B** (encorvado, de bloques sueltos, con mucha lava y el cañón a la espalda). La
> hoja de Canva se descarta como referencia de silueta.

**Lo que hay que corregir en la siguiente iteración:**
- La **silueta no coincide** con la escena B. En la hoja es un humanoide erguido, más
  parecido a un robot con armadura y con menos grietas de lava. En la escena B es un
  golem encorvado y pesado, hecho de bloques sueltos con mucha lava. El cañón a la
  espalda y el estandarte coral sí coinciden. Recomiendo la silueta de la escena B: es
  más original y se distingue mejor de los demás personajes a tamaño pequeño.
- La versión aprobada servirá como **referencia fija** para generar el resto de poses y
  skins.

**Prompt usado (Canva):** "Professional character turnaround and pose model sheet for an
original mobile game character named Brasa: a sturdy forge golem built from chunky dark
basalt blocks with glowing orange lava cracks between them, a heavy bronze-banded mortar
cannon mounted on its back, a small coral-red banner with a simple anvil emblem. Art
style: premium stylized 2D vector game art, crisp flat shapes with subtle gradients, soft
two-tone cel shading, clean dark outline, warm orange glow accents. Plain light cream
background. Five poses… front view, side profile view, three-quarter view, firing pose
with cannon recoil and bright muzzle flash, hit reaction pose… A small row of five flat
color swatches… no text, no labels, no logos."

## Licencias

Todo está registrado en [`ASSETS.md`](../../ASSETS.md). Resumen:

- **La maquetación del HUD es propia.** El PNG renderizado hereda el estado `concepto`
  de la escena de fondo, que viene del plan gratuito de ElevenLabs.
- **Fredoka** tiene licencia OFL 1.1 y se puede usar en el juego publicado.
- **La hoja de Brasa** está generada con Canva, cuyos términos permiten el uso comercial.
  Sigue siendo un concepto hasta que se apruebe y se redibuje.
- **Límite de ElevenLabs:** el plan gratuito agotó hoy su cupo diario de imágenes, por
  eso Brasa se hizo con Canva.
