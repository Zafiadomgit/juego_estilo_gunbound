# Hito 1: prototipo jugable offline

Fecha: 2026-12-18 · Motor: **Godot 4.8 estable** (versión fijada) · Estado: jugable en PC;
falta probarlo en un móvil real.

## Qué incluye

- **Simulación determinista** (`game/sim/`) sin nodos, sin `float` y sin `randf()`:
  - Posiciones en punto fijo (×1000), 60 ticks por segundo y tablas de seno enteras.
  - PRNG propio (xorshift32).
- **Terreno destructible**: máscara de bits más un shader que pinta el césped, la roca, la
  sombra de la panza y el contorno. El estado del terreno es **semilla + lista de cráteres**.
- **1 personaje**: Brasa, el gólem de lava, en vectorial y con la silueta de la escena B.
  - Disparo normal: *Bola de magma*.
  - Especial: *Lluvia de brasas*, 3 proyectiles con 3 turnos de enfriamiento.
- **1 mapa**: *Pradera flotante*, generado con la semilla. Tiene 3 islas, y debajo está el
  vacío.
- **Reglas**:
  - Viento de −10 a +10 por turno.
  - Temporizador de 20 s: si se acaba, se pierde el turno.
  - Combustible que limita el movimiento; las subidas cuestan más.
  - Daño por caída a partir de 60 px; caer al vacío elimina.
  - Daño de las explosiones según la distancia al centro.
- **2 jugadores en el mismo móvil** (por turnos alternos).
- **HUD táctil** según la maqueta:
  - Vida y combustible de cada jugador.
  - Turno, temporizador y viento.
  - Mover ◀ ▶ y ángulo ▲ ▼.
  - Barra de potencia con la marca del disparo anterior ("ANT.").
  - DISPARAR (se mantiene para cargar y se suelta para tirar) y botón del especial.
- **Cámara**: sigue al jugador y al proyectil, se arrastra con el dedo y tiembla con los
  impactos.
- **Efectos y sonido**: estela, explosión, escombros, números de daño y música y efectos
  reciclados de Fendaria.
- **Pruebas automáticas** (`game/tests/ejecutar_pruebas.gd`): 15 pruebas, que incluyen la
  repetición determinista y un **vector de referencia** para la futura versión en
  TypeScript del servidor.
- **CI en GitHub Actions**: en cada *push* pasa las pruebas y genera el **APK** de
  depuración.

## Capturas

Sacadas con `game/tests/captura.gd`:

| Menú | Apuntando | Impacto |
|---|---|---|
| ![menú](arte/hito1/1-menu.png) | ![apuntando](arte/hito1/2-apuntando.png) | ![impacto](arte/hito1/4-impacto.png) |

## Cómo probarlo

### Opción A: APK ya generado (lo más fácil)

1. En GitHub, abre el repo → pestaña **Actions** → la última ejecución verde de
   **"Pruebas y APK"** de la rama `claude/bold-lovelace-p7a03l`.
2. Abajo, en **Artifacts**, descarga `fendaria-skyfire-apk-debug` (es un .zip con el APK
   dentro). Hace falta haber iniciado sesión en GitHub.
3. **En tu celular Android:**
   1. Pasa el `.apk` al teléfono (por cable, Drive o correo).
   2. Ábrelo. Android te pedirá permitir **"Instalar apps desconocidas"** para la app con
      la que lo abriste (Archivos, Chrome…). Acéptalo e instala.
   3. Es un APK de depuración: Play Protect puede avisar de que la app es desconocida.
      Es normal; elige "Instalar de todas formas".
4. **En el emulador (Android Studio):**
   1. Arranca el emulador.
   2. **Arrastra el `.apk` encima de la ventana del emulador** y se instala solo.
   3. También se puede instalar desde una terminal: `adb install fendaria-skyfire-debug.apk`.

   El APK trae versiones para `arm64-v8a`, `armeabi-v7a` y `x86_64`, así que funciona en
   teléfonos reales y en los emuladores de PC normales.

### Opción B: desde el editor de Godot (para desarrollar)

1. Descarga **Godot 4.8** (estándar, no .NET) de <https://godotengine.org/download>.
2. Abre Godot → **Importar** → elige `game/project.godot`.
3. Pulsa **F5** para jugar en el PC. Teclado:
   - ← → o A/D: mover.
   - ↑ ↓ o W/S: ángulo.
   - Espacio (mantener y soltar): disparar.
   - E: especial.
   - Ratón: arrastrar el mapa.
4. Para mandarlo directo al móvil o al emulador:
   1. **Editor → Gestionar plantillas de exportación → Descargar**.
   2. En **Configuración del editor → Exportar → Android**, pon la ruta del SDK de Android
      (la instala Android Studio).
   3. Con el móvil conectado por USB y la **depuración USB** activada (o con el emulador
      abierto), aparece un icono de Android arriba a la derecha del editor. Un clic
      instala y abre el juego.

### Pruebas automáticas

Desde la carpeta `game/`:

```
godot --headless -s res://tests/ejecutar_pruebas.gd
```

## Decisiones importantes (y por qué)

1. **Simulación propia en enteros en vez de la física de Godot.** El online del hito 3
   re-simula cada turno en el servidor (TypeScript) para evitar trampas. Con `float` y la
   física de Godot, dos dispositivos pueden dar resultados distintos. Con enteros, una
   tabla de senos fija y un PRNG propio, el resultado es idéntico en todas partes.
   - Lo comprueba la prueba de repetición.
   - Lo comprobará el vector `game/tests/vectores/partida_01.json`, que la versión en
     TypeScript tendrá que reproducir hash por hash.
2. **La simulación avanza por ticks y recibe "entradas".** Cada tick recibe lo que pulsó el
   jugador (mover, ángulo, disparar con potencia N). Una partida se puede repetir con la
   semilla y la lista de entradas. Eso sirve para depurar, para las repeticiones y para
   validar en el servidor.
3. **Terreno = máscara de bits + shader.** No usa polígonos de colisión: el proyectil
   comprueba el píxel de la máscara. Un cráter es solo "borrar un círculo". El shader
   dibuja el césped en cualquier borde nuevo, así que los cráteres quedan bien sin
   trabajo extra.
4. **Todo el balance en JSON** (`game/data/`): vida, daño, radios, combustible, gravedad y
   viento. Se ajusta sin tocar código, y el servidor podrá leer los mismos archivos.
5. **Arte 100 % vectorial dibujado por código** (personaje, fondo, HUD e icono): es obra
   propia, no tiene dudas de licencia, escala a cualquier pantalla y sigue la
   [guía de estilo](guia-estilo.md). Ver [herramientas de arte](herramientas-arte.md).
6. **Renderer *Compatibility* (OpenGL ES 3).** Es el que funciona en más móviles,
   incluidos los de gama baja. Si en las pruebas en dispositivo real va sobrado, se
   valorará el renderer *Mobile*.
7. **Turnos alternos estrictos** en el MVP. El sistema de "peso del turno" queda para
   cuando haya ítems (hito 2). El código ya admite N jugadores y equipos para el 2v2.

## Criterio de salida del hito

| Criterio | Estado |
|---|---|
| Se juega de principio a fin (2 jugadores, mismo móvil) | ✅ En PC. Las pruebas incluyen partidas completas con bots al azar. |
| Las pruebas de repetición pasan | ✅ 15/15 |
| ≥ 30 fps en un móvil real | ⏳ **Pendiente: hay que probarlo en tu teléfono** (y, si puedes, en uno de gama baja) |

## Pendiente para el hito 2

- Personajes Cirro y Raíz, y los mapas *Cañón de ceniza* y *Bosque de cristal*.
- Ítems: curación, doble disparo y escudo.
- IA de 3 niveles (usará la propia simulación para probar tiros).
- Tutorial y traducción ES/EN (hoy los textos están solo en español).
- Ajustar el balance con partidas reales (daños, radios y fuerza del viento).
