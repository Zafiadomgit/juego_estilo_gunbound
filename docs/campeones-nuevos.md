# Campeones nuevos: propuesta

Ahora hay cinco: **Brasa** (golem de lava con cañón, equilibrado), **Cirro** (ardilla
voladora con cerbatana, ráfagas), **Raíz** (tortuga con balista, tanque), **Lumen**
(luciérnaga farol, rebotes y teletransporte) y **Coral** (cangrejo ermitaño con caracola
cañón, racimos). Ya existen estos tipos de disparo: bala, rebote, racimo, ráfaga,
semilla, muro y salto.

Cada propuesta reutiliza lo que ya está programado y añade **una sola mecánica nueva**,
para que cada campeón se sienta distinto sin disparar el trabajo. Todos son criaturas
originales con "máquina de guerra" propia, en el mismo estilo pintado.

| | Campeón | Criatura y arma | Rol | Mecánica nueva |
|---|---|---|---|---|
| 1 | **Grava** | Armadillo minero con una catapulta de vagoneta | Asedio / terreno | Perforar: el disparo atraviesa terreno antes de estallar |
| 2 | **Nimbo** | Pequeña ballena-dirigible de nubes con cañón de rayos | Control / viento | Viento: su especial cambia el viento del turno siguiente |
| 3 | **Espina** | Erizo-cactus con ballesta de púas | Daño en el tiempo | Veneno: daño durante varios turnos |
| 4 | **Ancla** | Pulpo marinero con arpón de cadena | Posición | Arrastre: el arpón acerca al rival hacia ti |

## 1. Grava, el armadillo minero

- **Aspecto:** armadillo rechoncho con casco de minero y farol, que empuja una
  catapulta montada en una vagoneta de mina. Paleta tierra, latón y luz amarilla.
- **Disparo, Pico:** bala que **perfora** hasta 40 px de terreno y estalla dentro:
  saca a los rivales escondidos tras un muro o bajo un saliente.
- **Especial, Puntal:** levanta un muro de roca (reutiliza `muro`).
- **Ulti, Derrumbe:** al tocar, caen tres rocas grandes desde arriba sobre el punto
  (racimo vertical).
- **Por qué:** premia leer el terreno y es el contrapunto del que se esconde.

## 2. Nimbo, la ballena de nubes

- **Aspecto:** ballena pequeña y redonda hecha de nubes, con barquilla de madera y un
  cañón de cobre con bobinas que chispean. Paleta celeste, blanco y cobre.
- **Disparo, Chispazo:** bala ligera que nota el viento al doble (más difícil, más
  recompensa).
- **Especial, Racha:** fija el viento del turno siguiente a su favor (fuerza y
  dirección que elige).
- **Ulti, Tormenta:** donde cae, un rayo vertical y una nube que vuelve a descargar al
  turno siguiente en el mismo sitio.
- **Por qué:** el viento es el corazón del género; Nimbo lo convierte en arma.

## 3. Espina, el erizo-cactus

- **Aspecto:** erizo con púas de cactus y una flor en la cabeza, con una ballesta de
  madera del desierto. Paleta verde salvia, arena y rosa.
- **Disparo, Abanico:** tres púas en abanico (reutiliza `rafaga`).
- **Especial, Aguijón:** púa que **envenena**: 60 de daño al principio de cada uno de
  sus 3 turnos siguientes (y se ve en su placa).
- **Ulti, Floración:** un cactus brota donde cae y dispara púas a su alrededor al final
  del turno.
- **Por qué:** cambia el ritmo: obliga al rival a curarse o arriesgar.

## 4. Ancla, el pulpo marinero

- **Aspecto:** pulpo con gorra de marinero y pipa, que dispara un arpón con cadena desde
  un barril. Paleta morado, azul marino y latón.
- **Disparo, Arpón:** bala normal y fiable (reutiliza `bala`).
- **Especial, Cadena:** si el arpón acierta, **arrastra** al rival unos metros hacia
  Ancla (puede tirarlo por un borde).
- **Ulti, Kraken:** tentáculos que salen del suelo en una franja y sacuden a quien esté
  encima.
- **Por qué:** el que mueve al rival abre jugadas de "tirar al vacío" muy divertidas.

## Lo que cuesta cada campeón

| Pieza | Cómo | Créditos aprox. |
|---|---|---|
| Hoja de concepto | IA, como la de Brasa | ~216 |
| 4 poses (reposo, apuntar, disparo, golpe) | IA, con la hoja como referencia | ~865 |
| Hoja de caminar | IA | ~216 |
| Cinemática de la ulti | IA de vídeo | ~2.130 (presupuesto 4.260) |
| Capas del rig, datos, disparos, IA | Código | 0 |

Sin cinemática: **~1.300 créditos** por campeón. Con cinemática: **~3.400**.

Recomendación: empezar por **Grava** y **Nimbo**, que son los que más cambian cómo se
juega (terreno y viento) y se distinguen bien de los cinco actuales.
