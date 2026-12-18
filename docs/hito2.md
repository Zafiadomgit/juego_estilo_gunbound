# Hito 2: contenido del MVP offline

Fecha: 2026-12-18 · Versión: **0.2.0** (código 2) · Motor: Godot 4.8 estable · Estado:
jugable en PC y listo para probar en el móvil.

## Qué hay de nuevo

### Personajes (3)

Los tres se dibujan por código, con el mismo estilo vectorial de Brasa
([`game/render/dibujo_personajes.gd`](../game/render/dibujo_personajes.gd)). Los valores
salen de `game/data/personajes/*.json`.

| | **Brasa** (gólem de forja) | **Cirro** (planeador de velas) | **Raíz** (tortuga de asedio) |
|---|---|---|---|
| Vida | 1000 | 850 | 1100 |
| Combustible | 100 | 160 (se mueve más rápido y sube pendientes más altas) | 70 (subir le cuesta el doble) |
| Blindaje | — | — | 25 % menos de daño de explosiones |
| Disparo | *Bola de magma*: cráter grande | *Dardo de viento*: el viento le afecta **el doble** | *Semilla taladro*: perfora un túnel de unos 14 ticks y luego revienta |
| Especial | *Lluvia de brasas*: 3 proyectiles en abanico (recarga en 3 turnos) | *Ráfaga*: poco cráter, pero **empuja** a los que pilla (puede tirarlos al vacío) | *Muro de raíces*: levanta un muro de terreno donde cae (recarga en 2) |

### Mapas (3)

Cada mapa tiene su propia forma, paleta (terreno, cielo, sol, nubes), música y partículas
de ambiente (`game/data/mapas/*.json`):

- **Pradera flotante**: el del hito 1. Dos islas grandes y una pequeña en el centro.
- **Cañón de ceniza**: dos mesetas de basalto altas y un pilar en medio. Obliga a tirar
  por arriba. Atardecer anaranjado, ceniza que cae y vetas de magma.
- **Bosque de cristal**: cuatro islas medianas con huecos entre ellas; es fácil caer al
  vacío. Noche violeta, rocas azuladas, vetas de cristal y destellos.
- **Aleatorio** en la pantalla de selección.

### Ítems

Cada jugador empieza con uno de cada; se puede usar **uno por turno** (botones a la
izquierda o teclas 1, 2, 3):

- **Curación**: recupera el 25 % de la vida máxima.
- **Doble**: el siguiente disparo se repite igual cuando el primero termina.
- **Escudo**: absorbe 200 de daño de explosiones hasta el inicio de tu siguiente turno (no
  protege de las caídas).

### IA de 3 niveles

[`game/ia/ia.gd`](../game/ia/ia.gd). No hace trampa: prueba tiros con la propia simulación
en modo solo lectura (`Partida.probar_tiro`) y luego **juega con las mismas entradas que
una persona**: gira el cañón, carga la potencia y suelta.

| Nivel | Cómo apunta | Ítems y especial |
|---|---|---|
| Fácil | Rejilla gruesa sin afinar, con error grande (±5°, ±9 de potencia) | Casi no los usa |
| Normal | Rejilla y afinado, con error la mitad de las veces | Se cura por debajo del 40 %; usa el doble si tiene el tiro claro |
| Difícil | Afina alrededor de los 3 mejores tiros; casi no falla | Especial siempre que puede; escudo y curación con criterio |

- Piensa como mucho **4 ms por fotograma**. En un móvil lento tarda algún fotograma más,
  pero no baja los FPS.
- La decisión no depende de la velocidad del aparato: los tiros se prueban siempre en el
  mismo orden.

Medición en PC con `tests/medir_ia.gd` (partidas IA contra IA):

| Nivel | Turnos por partida |
|---|---|
| Fácil | 40–74 |
| Normal | 17–24 |
| Difícil | 9–14 |

### Interfaz

- **Menú nuevo**: inicio con los tres personajes, *Contra la IA* (con dificultad),
  *2 jugadores en este móvil* y *Ajustes*.
- **Selección de personaje** con retrato animado, descripción, barras de vida, movilidad
  y blindaje, y el nombre de sus dos ataques. Contra la IA también eliges su personaje (o
  aleatorio).
- **Selección de mapa** con una vista previa real del terreno.
- **HUD**:
  - Botones de ítems con contador.
  - Icono y nombre del especial según el personaje.
  - Indicadores de escudo y de doble disparo en la tarjeta.
  - Botón de **pausa** (también el botón "atrás" de Android y la tecla Esc).
  - Aviso de "La IA está pensando…"; durante el turno de la IA los controles se bloquean.
- **Tutorial** de 5 páginas con dibujos animados. Sale la primera vez que se juega y se
  puede volver a ver desde Ajustes.
- **Ajustes**: idioma, música y efectos (se guardan en `user://config.cfg`).
- **Español e inglés**. Al primer arranque se elige el idioma del teléfono (si no es
  español, inglés). Textos en [`game/ui/textos.gd`](../game/ui/textos.gd).

## Capturas

| Inicio | Personajes | Mapas |
|---|---|---|
| ![inicio](arte/hito2/01-inicio.png) | ![personajes](arte/hito2/03-personaje.png) | ![mapas](arte/hito2/04-mapa.png) |

| Cañón de ceniza (Cirro) | Bosque de cristal (lluvia de brasas de la IA) | Pradera (turno de la IA) |
|---|---|---|
| ![ceniza](arte/hito2/07-ceniza-apuntando.png) | ![cristal](arte/hito2/10-cristal-muro.png) | ![pradera](arte/hito2/11-pradera-ia-pensando.png) |

| Tutorial | En inglés |
|---|---|
| ![tutorial](arte/hito2/06-tutorial.png) | ![inglés](arte/hito2/ingles.png) |

## Cómo probarlo

Igual que en el [hito 1](hito1.md#cómo-probarlo).

- **Móvil:** instala `fendaria-skyfire-debug.apk` (versión 0.2.0). Instálalo encima de la
  0.1.0, no hace falta borrarla.
  - Si te llega como `.bin`, cámbiale la extensión a `.apk` en la app *Archivos* antes de
    abrirlo.
- **Emulador:** arrastra el APK a la ventana del emulador, o usa
  `adb install -r fendaria-skyfire-debug.apk`.
- **PC (Godot 4.8, F5):**
  - ← → / A D: mover.
  - ↑ ↓ / W S: ángulo.
  - Espacio: mantener para cargar y soltar para disparar.
  - E: especial.
  - 1 / 2 / 3: curación, doble, escudo.
  - Esc: pausa.

Pruebas (desde `game/`):

```
godot --headless -s res://tests/ejecutar_pruebas.gd      # 27 pruebas
godot --headless -s res://tests/medir_ia.gd              # tiempos y turnos de la IA
xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
    --resolution 1280x720 -s res://tests/captura.gd -- <carpeta> [es|en]
```

## Decisiones importantes (y por qué)

1. **Los poderes salen de los datos, no de código por personaje.** Cada disparo tiene un
   `tipo` (`bala`, `semilla`, `rafaga` o `muro`) y unos parámetros en el JSON
   (`viento_mil`, `velocidad_mil`, `empuje`, `perforacion_ticks`, `muro_alto`…). Un
   personaje nuevo que combine tipos existentes no necesita código.
2. **El terreno guarda una lista de operaciones**: `[cráter, x, y, radio]` o
   `[muro, x, y, ancho, alto]`. Antes solo guardaba cráteres.
   - El servidor podrá reconstruir el mapa exacto con *semilla + operaciones*, también con
     túneles y muros.
   - Lo comprueban las pruebas de reconstrucción y del muro.
3. **El doble disparo repite la misma potencia y ángulo cuando el primero termina.** Así
   el segundo tiro "ve" el cráter que abrió el primero: es más justo y más vistoso que
   lanzar dos a la vez.
4. **El escudo dura hasta tu siguiente turno y no cubre caídas.** Si cubriera caídas,
   anularía la ráfaga de Cirro y el vacío, que son la gracia de los mapas con huecos.
5. **La IA usa la simulación real para probar tiros**, con un subpaso un poco más largo
   (4 px en vez de 1,5 px) para ir unas 3 veces más rápido.
   - Ese subpaso solo afecta a lo que la IA *imagina*: el disparo real usa siempre el
     paso fino.
   - La diferencia (1–2 px) es menor que cualquier error de los niveles fácil y normal.
6. **Optimización del vuelo del proyectil.** En cada tick se descartan los jugadores que
   no se pueden alcanzar y se lee la máscara del terreno directamente. Probar un tiro
   bajó de unos 5 ms a 1 ms en PC.
   - El descarte es exacto, así que la simulación da lo mismo que antes; las pruebas de
     repetición lo confirman.
7. **Traducciones en código** (`Textos`, registradas en el `TranslationServer` de Godot)
   en vez de un CSV importado. Así no hace falta reimportar nada ni dar un paso extra al
   exportar, y añadir un idioma es añadir una columna.
8. **Sin cambios en los assets:** los personajes y mapas nuevos se dibujan por código. Los
   sonidos nuevos (curación, escudo, ráfaga, semilla…) y las músicas de *Ceniza*,
   *Cristal* y *Derrota* ya estaban en los reciclados de Fendaria (ver `ASSETS.md`).

## Criterio de salida del hito

| Criterio | Estado |
|---|---|
| 3 personajes con disparo, especial y estadísticas propias | ✅ |
| 3 mapas procedurales | ✅ (forma fija por mapa y detalle según la semilla) |
| Ítems: curación, doble y escudo | ✅ |
| IA de 3 niveles | ✅ Las partidas IA contra IA terminan en los 3 niveles (prueba automática) |
| Tutorial y ES/EN | ✅ |
| Pruebas | ✅ 27/27, con el vector de referencia regenerado |
| ≥ 30 fps en un móvil real | ⏳ **Pendiente de tu prueba** (sobre todo durante el turno de la IA) |

## Qué falta (siguiente hito)

- **Hito 3, online:**
  - Supabase con login anónimo y vinculación con Google.
  - Salas por código y partida rápida.
  - Validación de los disparos en el servidor con la versión en TypeScript de la
    simulación. Tendrá que reproducir `tests/vectores/partida_01.json`.
- **2v2** (la simulación ya admite equipos; falta la interfaz).
- **Balance** con partidas reales. Pásame lo que notes: si algún personaje o mapa se
  siente injusto, se cambia en el JSON.
- **Pulido:**
  - Sonidos propios para la ráfaga y el muro (hoy se reutilizan efectos de Fendaria).
  - Icono final.
  - Pantalla de créditos (OFL de Fredoka y Kenney).
