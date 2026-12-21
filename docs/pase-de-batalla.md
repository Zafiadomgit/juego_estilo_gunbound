# Pase de temporada: primera versión (v0.7.1)

## Qué es

Cada temporada tiene un **pase de 30 niveles**. Al jugar se gana experiencia (XP) y cada
nivel abre dos recompensas:

- **Pista libre**: para todo el mundo.
- **Pista dorada (Pase Dorado)**: de pago en el futuro. **Aún no se vende**: en el
  prototipo se ve bloqueada con "Próximamente".

**Todo es cosmético.** Ninguna recompensa cambia daño, vida, viento ni nada de la
partida, así que no hay "pagar para ganar".

## Temporada 1: "Cielos de Brasa"

Los datos están en `game/data/pase.json`. Diseño puede editarlos sin tocar código.

| Pista | Recompensas |
|---|---|
| Libre | 17× chispas (50–80), 5 emblemas, 3 títulos y 5 aspectos "de logro" (Obsidiana, Tormenta, Marea, Plata, Dorado) |
| Dorada | 21× chispas (120–180), 5 aspectos "de tienda" (Glacial, Otoño ×2, Orquídea, Abisal), 3 marcos de placa y el título "Leyenda dorada" |

Las **chispas** son la moneda blanda de la futura tienda de cosméticos.

## Experiencia

| Partida | XP |
|---|---|
| Jugar (gane o pierda) | 60 |
| Ganar a la IA en fácil / normal / difícil | 140 / 200 / 280 (total) |
| Ganar online | 200 |
| 2 jugadores en el mismo móvil | 60 (sin extra por ganar, para no subir jugando contra uno mismo) |

- Cada nivel cuesta **300 XP**, así que el pase completo son 9.000 XP.
- Eso equivale a unas 45 victorias en normal, o unas 150 partidas perdidas.
- La tarjeta de dificultad ya muestra la XP por victoria, como incentivo para subir la
  dificultad.

## Dónde se ve

- **Menú de inicio**: botón redondo "Pase" con un globo que cuenta las recompensas por
  reclamar.
- **Pantalla del pase**:
  - Arriba, el medallón de nivel, la barra de XP, las chispas y la tarjeta del Pase
    Dorado.
  - Debajo, la pista que se desliza en horizontal: libre arriba, dorada abajo, la línea
    de progreso en medio.
  - Se toca "¡Reclamar!" para cobrar una recompensa.
- **Fin de partida**: "+200 XP de pase" y, si sube, "¡Nivel 4 del pase!".

## Cómo está hecho

- **`game/ui/pase_batalla.gd`**: la lógica (XP, nivel, estados, reclamar). Se guarda en
  `user://pase.cfg`, en el móvil.
- **`game/ui/pantalla_pase.gd`**: la pantalla y los iconos de recompensa, dibujados por
  código.
- **`escenas/juego.gd`** (`_sumar_pase`): suma la partida al acabar, una sola vez.
- **Pruebas**: XP por modo, subida de nivel, tope y reclamar.

## Pendiente (siguientes versiones)

1. **Guardarlo en Supabase**, con la XP validada en el servidor, para que no se pueda
   editar el archivo local. Es imprescindible antes de vender el Pase Dorado.
2. **Bloquear de verdad los aspectos.** En el prototipo todos están abiertos; habrá que
   hacer que `Aspectos.desbloqueado()` mire el pase y la tienda.
3. **Misiones diarias y semanales**, por ejemplo "Gana 2 partidas con Cirro" (+150 XP).
   Dan ritmo y variedad.
4. **Compra del Pase Dorado** con Google Play Billing: solo cosmético, con precio
   regional.
5. **Fin de temporada**, con fechas, cuenta atrás y reinicio de la XP. Lo ganado se queda.
6. **Arte pintado** para emblemas, marcos y la cabecera de la temporada. Ahora son
   dibujos de código.
