# Hito 4: balance de campeones y modo online (v0.4.0)

## 1. Balance con partidas IA contra IA

`game/tests/balance.gd` enfrenta a todos contra todos, en los dos lados y en los tres mapas. Para cada campeón da:
- tasa de victorias;
- daño por disparo hecho y recibido;
- causas de muerte;
- distancia a la que queda Lumen tras el Destello.

```
godot --headless -s res://tests/balance.gd -- <nivel> <semillas>
```

### Qué le pasaba a Lumen

1. **La IA usaba el Destello para atacar.** Lo apuntaba al rival, así que Lumen aparecía a ~20 px de él (mediana). Ahí los ataques múltiples (las 3 semillas de Raíz, las perlas de Coral, la lluvia de brasas) le entraban enteros.
   - En una partida de prueba, la Marea de perlas le hizo 772 de daño en un solo turno.
2. **El racimo se abría a quemarropa.** Un tiro corto llegaba enseguida a lo más alto, se abría y todas las piezas caían juntas.

### Cambios

| Qué | Antes | Ahora |
|---|---|---|
| Destello | Lumen aparece donde cae | Aparece a **260 px o más** de cada rival, del lado por el que venía (`destello_distancia_minima`) |
| IA y Destello | Lo usaba para atacar | No lo usa para acercarse (igual que el muro de Raíz); queda para el jugador |
| Racimo (Coral) | Se abre en cuanto llega a lo más alto | Necesita **50 ticks de vuelo** (`racimo_ticks_minimos`); si choca antes, estalla entero con el daño de 2 fragmentos |
| Raíz | Vida 1100, blindaje 25 %, semilla 320 | Vida 950, blindaje 10 %, semilla 290 (ganaba el 91–100 %) |
| Lumen | Vida 960, radio 20, chispa 295/60, Destello 170 | Vida 1000, radio 19, chispa 330/66, Destello 220 |
| Brasa | Vida 1000, bola 300 | Vida 1050, bola 320 |
| Cirro | Vida 850 | Vida 900 |
| Coral | Vida 1000, perla 330 | Vida 960, perla 310 |

### Resultado (24 partidas por campeón)

| Campeón | Al empezar, IA difícil | Ahora, IA difícil | Ahora, IA normal |
|---|---|---|---|
| Brasa | 31 % | 41 % | 45 % |
| Cirro | 25 % | 50 % | 37 % |
| Raíz | **93 %** | 50 % | 37 % |
| Lumen | **0–37 %** | 45 % | 70 % |
| Coral | 56 % | 62 % | 58 % |

Con 24 partidas el margen de error es de unos ±10 puntos. Queda afinarlo jugando con personas.

## 2. Modo online

Desde el menú, **Online** ofrece:
- elegir campeón;
- **Partida rápida**: buscar un rival cualquiera;
- **Crear sala**: da un código de 5 letras para compartir;
- **Unirse**: escribir el código de un amigo.

![Menú](arte/hito4/01-inicio.png)
![Online](arte/hito4/18-online.png)
![Turno del rival](arte/hito4/19-online-turno-rival.png)

### Cómo funciona

- **Servidor:** Supabase Realtime del proyecto *Fendaria*, que ya existía. Solo se usan canales de *broadcast* y *presence*, **sin tablas, sin migraciones y sin proyectos nuevos**. Los canales llevan el prefijo `skyfire:` para no mezclarse con el otro juego.
- **Clave:** la anon pública, en `game/data/online.json`. Está pensada para ir dentro de la app.
- **Sincronización por entradas** (`game/red/lockstep.gd`):
  - La simulación es determinista, así que por la red solo viajan las entradas del jugador que tiene el turno, en paquetes cada 6 ticks y al instante al disparar.
  - El otro móvil simula lo mismo. Si le faltan ticks, espera.
  - Los paquetes llevan "desde/hasta" y se aplican en orden aunque lleguen desordenados.
  - Al empezar cada turno, los dos comparan el hash del estado. Si no coincide, sale "Partida desincronizada".
- **Salas** (`game/red/sala_online.gd`):
  - El invitado saluda con su campeón y el anfitrión responde con semilla, mapa y campeones.
  - En la partida rápida, entre quienes buscan rival, el de id menor invita al siguiente a una sala nueva.
  - Si el rival se desconecta o sale, ganas.
- **Cliente Realtime** (`game/red/realtime.gd`): el protocolo Phoenix sobre `WebSocketPeer`, con unión a canales, broadcast, presencia y latido.
- **Android:** el APK pide el permiso INTERNET.
- En una partida online la pausa no detiene el juego (el rival sigue) y no hay botón de revancha.

## Qué quedó probado y qué no

**Probado:**
- **37 pruebas.** Entre ellas, *Online: dos móviles con red lenta acaban en el mismo estado*: dos simulaciones con retraso al azar y paquetes desordenados acaban idénticas y sin falsas desincronizaciones.
- **Punta a punta contra un Realtime falso** (`tools/realtime_falso.py`, mismo protocolo que Supabase) con `game/tests/online_e2e.gd`:
  - sala por código con una partida entera (380 turnos de bots) y estados finales idénticos en los dos clientes;
  - partida rápida emparejada;
  - desconexión detectada.

**Sin probar:**
- **La conexión con el Supabase real:** la red de este entorno no deja llegar a `supabase.co`. Hay que probarla con dos móviles.
- **Las ajustes de Realtime del proyecto:** si en el panel de Supabase se activó "solo canales privados", el join fallará y habrá que desactivarlo o añadir una política.

Para repetir la prueba de punta a punta:

```
pip install websockets
python3 tools/realtime_falso.py 4011 &
cd game && godot --headless -s res://tests/online_e2e.gd
```
