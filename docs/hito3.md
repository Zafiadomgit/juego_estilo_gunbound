# Hito 3: más campeones, poderes nuevos, menú y resumen de partida

Petición: *"Sigue trabajando en el diseño estético, el UI/UX, nuevos poderes, nuevos campeones y el menú."*

Versión **0.3.0** (código 4). Todo el arte nuevo está **dibujado por código**: no hay imágenes ni nada generado con IA. Las 32 pruebas pasan.

## Campeones nuevos (ya son 5)

| Campeón | Rol | Disparo | Especial |
|---|---|---|---|
| **Lumen**, farol-luciérnaga de latón | Escurridizo: 960 de vida y buena movilidad | **Chispa saltarina** (tipo `rebote`): rebota 2 veces en el terreno, conserva el 60 % de la velocidad en cada rebote y explota al tercer toque o al dar a alguien | **Destello** (tipo `salto`): explota donde cae y lleva a Lumen a ese punto. Sirve para escapar, ganar altura o acercarse. Recarga en 3 turnos |
| **Coral**, cangrejo con mortero de caracola | Artillero: 1000 de vida y 10 % de blindaje | **Perla pesada**: el viento casi no la mueve (45 %); abre poco cráter pero hace mucho daño | **Racimo de esporas** (tipo `racimo`): en lo más alto del vuelo se abre en 5 esporas en abanico. Recarga en 3 turnos |

- Los datos de cada campeón están en `game/data/personajes/lumen.json` y `coral.json`. Cada ataque tiene ahora su `descripcion` (ES/EN) y cada personaje su `rol`.
- **Simulación** (`sim/partida.gd`): tres tipos de proyectil nuevos, todos con aritmética entera y deterministas.
  - `rebote`: si toca terreno, vuelve a la posición de antes del tick e invierte la componente de la velocidad que choca.
  - `racimo`: al empezar a bajar, se reemplaza por N balas con velocidades horizontales separadas.
  - `salto`: tras explotar, lleva al dueño encima del terreno en el punto de impacto.
- **IA**: `probar_tiro` también simula los rebotes y, en el racimo, sigue la espora central. Así la IA apunta bien con los dos campeones nuevos: la predicción del rebote coincide con el disparo real a ±3 px, y eso está probado.
- **Pruebas nuevas**:
  - La chispa rebota 2 veces y explota 1 vez.
  - La IA predice el rebote.
  - El Destello deja a Lumen apoyado en el punto de impacto.
  - El racimo produce 5 explosiones separadas.
  - Los 5 personajes tienen dibujo y datos completos.

**Balance pendiente:** en partidas de IA contra IA, Lumen perdía más de lo que ganaba, porque el Destello lo deja cerca del rival. Le subí la vida y el daño, pero hace falta jugar más partidas (y con personas) para ajustarlo.

## Menú nuevo

- **Inicio:**
  - A la izquierda, el logotipo dibujado: "FENDARIA" con sombra de sello y relleno en dos tonos, la cinta "SKYFIRE" y brasas que suben.
  - Debajo del logo, los botones.
  - A la derecha, una isla flotante con los cinco campeones encima, con la misma luz y el mismo contorno que el combate.
- **Campeones:** botón nuevo que abre la galería de los campeones, solo para mirar.
- **Elegir personaje:**
  - A la izquierda, una ficha grande con:
    - El retrato animado y el rol.
    - La descripción y las estadísticas.
    - Los dos ataques, explicados en una línea, y cuántos turnos tarda en recargarse el especial.
  - A la derecha, una cuadrícula con los retratos (5 campeones más "Aleatorio" para el rival). Así caben más campeones sin achicar todo.

## UI/UX en el combate

- **Resumen al terminar la partida:** de cada jugador muestra el daño hecho (con barras que se llenan), los aciertos sobre los disparos y el mayor golpe. El ganador sale con corona y saltando, y detrás hay un velo oscuro para que se lea bien.
- **Iconos del especial** en el HUD para Lumen (destello) y Coral (racimo, con "x5").
- **Efectos:**
  - Las chispas brillan al rebotar.
  - Un anillo de luz marca el teletransporte.
  - Un anillo rosado marca cuando se abre el racimo.
- **Decorado con viento:** árboles, matas, flores y humo se inclinan hacia donde sopla el viento del turno, y se mecen más rápido cuanto más fuerte es. Además de verse bien, ayuda a leer el viento de un vistazo.

## Capturas

`docs/arte/hito3/`:
- `01-inicio.png`: el menú nuevo.
- `03-personaje.png`: la ficha de Lumen.
- `05b-campeones.png`: la ficha de Coral.
- `12-coral-racimo.png`: las esporas explotando.
- `14-lumen-chispa.png`: la chispa en vuelo.
- `15-resumen.png`: el resumen de fin de partida.
- `ingles-*.png`: las mismas pantallas en inglés.

## Siguiente

- Ajustar el balance de Lumen y Coral con más partidas.
- Que el retrato de la cuadrícula y la ficha muestren cosméticos (skins), cuando exista la tienda cosmética.
- Hito de online: salas por código y emparejamiento rápido con Supabase.
