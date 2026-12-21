# Clasificatoria (partidas de liga)

Primera versión en **v0.7.2**. El código está en `game/ui/clasificatoria.gd` (puntos y
ligas), `game/red/sala_online.gd` (emparejamiento) y `game/escenas/juego.gd` (sumar el
resultado al terminar).

## Cómo funciona

- Se entra desde **Online → tarjeta de Clasificatoria → "Buscar rival de liga"**.
- Cada jugador tiene **puntos de liga (PL)**. Se empieza con **1000**.
- Al terminar, los PL cambian con la fórmula de **Elo**:
  `esperado = 1 / (1 + 10^((rival − yo) / 400))` y
  `cambio = K · (resultado − esperado)`, con resultado 1 (gana), 0,5 (empate) o 0 (pierde).
  Ganar a alguien con más puntos da más que ganar a alguien con menos.
- **Colocación:** las primeras 10 partidas usan K = 48. Después, K = 28. Así cada
  jugador llega antes a su sitio.
- Siempre se gana o se pierde al menos **5 PL**, salvo en un empate entre iguales, que da 0.
- **Abandonar** una clasificatoria (salir al menú antes del final) cuenta como derrota.
  Si el rival se desconecta, ganas tú.
- El emparejamiento ordena a todos los que buscan por puntos y junta a los vecinos. Así
  se juega contra alguien de nivel parecido.

## Ligas

| Liga     | Desde (PL) | Divisiones |
|----------|-----------:|------------|
| Bronce   | 0          | III (<1000), II (1000), I (1050) |
| Plata    | 1100       | III, II, I cada 50 PL |
| Oro      | 1250       | III, II, I cada 50 PL |
| Platino  | 1400       | III, II, I cada 50 PL |
| Diamante | 1550       | III, II, I cada 50 PL |
| Maestro  | 1700       | sin divisiones |

El emblema (escudo, alas según la liga, estrellas según la división y corona en Maestro)
se dibuja por código en `Clasificatoria.dibujar_emblema`, sin imágenes externas.

## Qué falta antes de publicar en Google Play

Ahora los puntos se guardan **en el móvil** (`user://clasificatoria.cfg`). Cada móvil
calcula sus puntos con los del rival, que llegan en el saludo de la sala. Sirve para
probar, pero **se puede trucar**. Para la versión pública hay que pasarlo a Supabase:

1. **Tabla `clasificatoria`** con una fila por jugador y temporada: `jugador uuid`,
   `temporada int`, `puntos int`, `partidas int`, `victorias int`, `racha int` y
   `mejor int`. Con RLS, cada jugador solo puede **leer** filas y nunca escribirlas.
2. **Tabla `partidas_liga`** con el registro de cada partida: los dos jugadores, el
   ganador, la duración, el hash de la semilla y un resumen de los turnos.
3. **Edge Function `cerrar_partida_liga`:**
   - Recibe el resultado de los **dos** clientes.
   - Si coinciden, aplica Elo en el servidor dentro de una transacción.
   - Si no coinciden, o un cliente no responde, la partida queda en revisión y un
     abandono cuenta como derrota del que se fue.
   - Las partidas son deterministas, con la misma semilla en los dos móviles, así que
     el servidor puede reproducir los turnos para desempatar.
4. El cliente solo **lee** sus puntos y deja de calcularlos.
5. **Temporadas:** al empezar una temporada nueva, los puntos se acercan a 1000
   (`nuevo = 1000 + (viejo − 1000) · 0,5`) y vuelve la colocación.
6. **Recompensas de fin de temporada:** solo cosméticas. Un emblema y un marco de
   la liga más alta alcanzada (`mejor`), y un título para Maestro. Se entregan con el
   sistema de recompensas del pase (`docs/pase-de-batalla.md`).

## Pendiente de diseño

- Clasificatoria 2 contra 2, con puntos por equipo.
- Ventana de emparejamiento que crezca con la espera (±100 PL, luego ±200 y después
  cualquiera).
- Tabla de los mejores jugadores de la temporada (necesita el servidor).
