# Fendaria (nombre provisional): ronda de indicaciones por departamento

Fecha: 2026-12-18 · Estado: borrador para decidir · Alcance: MVP Android / Google Play

Este documento reúne lo que cada área pide antes de escribir código. Al final están
el plan de hitos revisado y la lista de decisiones que faltan por tomar.

---

## 0. Resumen

1. **La simulación determinista es lo primero, no un añadido.** Física propia en
   enteros/punto fijo desde el hito 1. Si se usa la física de Godot y luego se quiere
   validar en el servidor, habrá que reescribirla.
2. **"Clash" en el nombre es un riesgo legal** (Supercell lo usa mucho y lo defiende).
   Conviene buscar la marca antes de invertir en el logo.
3. **Google Play exige cosas que no son de código y llevan tiempo**: 14 días de prueba
   cerrada con 12 testers si la cuenta de desarrollador es personal y nueva, borrado
   de cuenta dentro de la app y desde la web, Data Safety y target API vigente.
4. **El pase de batalla no entra en el MVP.** Primero se mide si la gente vuelve a
   jugar; la tienda se prepara técnicamente y se activa en el hito 5 o después.
5. **Supabase sirve para el online por turnos**, con una condición: la simulación tiene
   que existir también en TypeScript (Edge Functions) y las dos versiones se comprueban
   con vectores de prueba compartidos.

---

## 1. Diseño de juego

**Bucle de turno (propuesta):**
`inicio de turno → se anuncia el viento → mover (gasta combustible) → apuntar (ángulo) →
cargar potencia → disparar → resolver impacto, daño y caídas → fin de turno`.

- **Temporizador:** 20 s por turno (se puede ajustar). Si se agota, el turno se pierde
  sin disparo. El servidor manda en el online.
- **Orden de turnos:** propuesta original propia de "peso del turno": cada acción
  (moverse, usar el especial, usar un ítem) suma peso, y juega primero quien acumula
  menos. Da profundidad sin copiar el sistema del juego de referencia. Alternativa
  simple para el MVP: turnos alternos estrictos.
- **Viento:** entero de -10 a +10 por turno, generado con la semilla de la partida.
  Se muestra con flecha y número.
- **Daño por caída:** si el terreno desaparece bajo el personaje, cae. El daño es
  proporcional a la altura por encima de un umbral, y caer fuera del mapa elimina.
- **Combustible:** barra que se recarga cada turno; moverse cuesta y las pendientes
  pronunciadas cuestan más o bloquean el paso.
- **3 personajes** (originales, ambientados en Fendaria; nombres provisionales):

  | Personaje | Rol | Disparo normal | Especial | Estadística distintiva |
  |---|---|---|---|---|
  | **Brasa** (golem de forja) | Daño | Bola de magma con cráter grande | Lluvia de 3 brasas | Mucha vida, poco combustible |
  | **Cirro** (planeador de velas) | Control | Dardo ligero, le afecta mucho el viento | Ráfaga que empuja al rival | Mucho combustible, poca vida |
  | **Raíz** (tortuga de asedio) | Terreno | Semilla que excava túnel | Muro de raíces (crea terreno) | Blindaje alto, disparo lento |

- **Ítems (MVP):** Curación (+25 % vida), Doble disparo (dispara dos veces el disparo
  normal), Escudo (absorbe X de daño hasta el próximo turno propio). Cada partida
  permite llevar 2 o 3 ítems.
- **Mapas (mínimo 3):** procedurales con semilla, cada uno con su "bioma" y parámetros
  de ruido propios: *Pradera flotante* (suave), *Cañón de ceniza* (abrupto, con
  huecos) y *Bosque de cristal* (islas).
- **Todo el balance en datos** (archivos `.tres` o JSON): vida, daño, radio de cráter,
  combustible y multiplicador de viento. Así se puede ajustar sin tocar código, y el
  servidor puede leer los mismos valores.
- **Entregable:** un GDD de 4 a 6 páginas con estas tablas antes del hito 1.

## 2. Ingeniería del cliente (Godot 4)

- **Versión:** la última estable de Godot 4.x, **fijada** en el repo y en la CI. Se usa
  GDScript con tipado estático. Si alguna parte pesada lo necesita, se plantea C# o
  GDExtension más adelante.
- **No usar la física de Godot para los proyectiles ni para el terreno.** Simulación
  propia:
  - Posiciones y velocidades en **punto fijo** (enteros ×1000), con paso fijo
    (p. ej., 60 ticks por segundo) y gravedad y viento enteros.
  - Nada de `float`, `randf()` ni el orden de diccionarios dentro de la simulación.
    Un PRNG propio (p. ej., PCG32 o xorshift) a partir de la semilla de la partida.
  - Un módulo `sim/` puro, sin nodos: recibe `(estado, entrada)` y devuelve
    `(nuevo_estado, eventos)`. El render solo dibuja lo que pasa en la simulación.
- **Terreno destructible:** máscara de bits (una `Image` en modo L8 o un `PackedByteArray`)
  más un shader que la usa de textura alfa. Las colisiones se comprueban leyendo la
  máscara, no con `CollisionPolygon`.
  - **Estado del terreno = semilla + lista de cráteres**, no el mapa de bits entero.
    Así se puede rehacer en el servidor y el estado ocupa muy poco al enviarlo.
- **Estructura propuesta:**
  ```
  game/
    sim/        # determinista, sin dependencias de escena
    render/     # terreno, proyectiles, efectos
    ui/         # HUD, menús, controles táctiles
    ai/         # bots (usan sim/ para probar tiros)
    net/        # cliente Supabase
    data/       # personajes, ítems, mapas (.tres/JSON)
    i18n/       # es.po, en.po
  server/       # Edge Functions + migraciones SQL
  tests/        # GUT + vectores de prueba compartidos
  ```
- **Rendimiento:** 60 fps en un móvil de gama media y como mínimo 30 fps en uno de gama
  baja (2–3 GB de RAM). Renderer *Mobile* o *Compatibility*; se decide midiendo en un
  dispositivo real en el hito 1.

## 3. Backend y online (Supabase)

- **Autenticación:** *anonymous sign-in* de Supabase al abrir el juego por primera vez,
  y después **vincular Google** con `linkIdentity` para no perder la cuenta.
  - Riesgo: hacer el login con Google de forma nativa en Godot necesita un plugin de
    Android (Credential Manager) que entregue el `id_token` a `signInWithIdToken`. La
    alternativa es OAuth en el navegador con *deep link* de vuelta. **Hay que hacer
    una prueba técnica en el hito 3.**
- **Tablas:** `profiles`, `rooms` (código de 6 caracteres), `matchmaking_queue`,
  `matches` (semilla, personajes, estado), `match_turns` (entrada de cada turno y hash
  del resultado). Con **RLS en todas.**
- **Flujo de un turno online:**
  1. El cliente envía solo la **entrada**: `{match_id, turn, move, angle, power, item}`.
  2. La Edge Function `submit_turn` comprueba que es su turno y que no se pasó del
     tiempo, carga el estado, **simula** y guarda el resultado y su hash.
  3. Realtime avisa a los dos clientes, que simulan en local y comparan el hash. Si no
     coincide, se usa el estado del servidor.
- **La simulación en TypeScript** es una segunda implementación de `sim/`. Para que no
  se separen, la CI genera **vectores de prueba** (casos JSON: entrada → hash esperado)
  y los pasa en GDScript y en Deno. Es el punto más delicado del proyecto.
  - Alternativa evaluada: **Nakama**, que tiene partidas autoritativas, matchmaking y
    login con Google ya hechos. Pero hay que alojarlo y mantenerlo. Para un juego por
    turnos, Supabase es suficiente y más barato. Se descarta salvo que se quiera
    tiempo real.
- **Búsqueda rápida:** una función de Postgres con `FOR UPDATE SKIP LOCKED` sobre la
  cola de emparejamiento. En el MVP no hay ranking.
- **Desconexiones:** si un jugador no responde, pierde el turno al acabarse el tiempo.
  Si pierde 3 turnos seguidos, pierde la partida. Al volver a conectar se le envía el
  estado completo.
- **Antitrampas:** el cliente nunca envía daño ni posiciones, solo la entrada. El
  servidor limita cuántas peticiones acepta.

## 4. IA offline (3 niveles)

Los bots usan la misma `sim/` para "probar" tiros sin dibujarlos:

- **Fácil:** elige un ángulo y una potencia aproximados y añade mucho error aleatorio.
  No se mueve.
- **Normal:** busca en una rejilla de ángulos y potencias el tiro que más se acerca al
  rival y añade un error medio. A veces usa un ítem.
- **Difícil:** búsqueda más fina, tiene en cuenta el viento y el daño por caída (intenta
  romper el suelo bajo el rival), usa el especial y se mueve para cubrirse. Lleva un
  pequeño error para que no parezca perfecto.
- La búsqueda se reparte entre varios frames para no congelar la pantalla en móviles de
  gama baja.

## 5. Arte y dirección visual

**Propuesta de estilo:** fantasía de Fendaria pintada a mano en 2D, con contornos suaves
y colores cálidos y saturados. Los fondos van en capas con *parallax* y luz de atardecer,
y los personajes son "jinetes" sobre criaturas o artefactos mágicos. Así se aleja de los
vehículos del juego de referencia y tiene identidad propia.

- **Paso previo:** una *moodboard* y 3 propuestas de estilo (p. ej., A pintado a mano,
  B vectorial plano, C *pixel art* HD). Se elige una antes de producir los assets.
- **Origen de los assets (en orden de preferencia):**
  1. Hechos a propósito para el juego, o generados con IA (Leonardo, SpriteCook,
     ElevenLabs Image) **con un plan que permita el uso comercial**. Se guarda el
     prompt, la fecha y la herramienta.
  2. CC0 (Kenney, OpenGameArt filtrado por CC0) para UI y piezas de relleno.
  3. CC-BY solo si se cita como pide la licencia. **Nada de CC-BY-NC ni de "solo
     uso personal".**
- **Registro obligatorio:** `ASSETS.md` con una fila por asset: archivo, autor o
  herramienta, URL, licencia, fecha y si se modificó. Sin esa fila, el asset no entra
  en `main`.
- **Prohibido:** usar sprites, logos, fuentes o paletas sacados del juego de referencia,
  o pedir a una IA "al estilo de" ese juego.
- **Especificaciones:** el arte se hace a 2× para 1080p en horizontal. Atlas por
  personaje. Animaciones: idle, mover, apuntar, disparar, recibir golpe, caer y
  derrota.

## 6. Audio

- **Música:** 1 tema para el menú y 3 de combate (uno por bioma), en bucle, en OGG.
  Pueden venir de ElevenLabs Music (revisar los términos comerciales de tu plan) o ser
  CC0/CC-BY de Freesound u OpenGameArt.
- **Efectos:** disparo y explosión por personaje, caída, ítem, tic del temporizador,
  viento, victoria y derrota, y UI. Se revisa la licencia **archivo por archivo** en
  Freesound, porque cada uno tiene la suya.
- Se registran en el mismo `ASSETS.md`. Habrá un menú de créditos dentro del juego.
- Buses de audio separados (música, efectos, UI) con sus sliders y vibración opcional.

## 7. UX/UI y controles táctiles

- **Pantalla en horizontal.** El HUD deja libre el centro de la pantalla.
- **Controles propuestos:**
  - Botones ◀ ▶ abajo a la izquierda para moverse (con la barra de combustible al lado).
  - **Ángulo:** se arrastra sobre un arco alrededor del personaje, y también hay botones
    ▲▼ para ajustes finos de 1°.
  - **Potencia:** se mantiene pulsado el botón de disparo para cargar y se suelta para
    disparar. La barra deja marcada la potencia del tiro anterior (ayuda mucho a
    aprender).
  - Iconos de los ítems arriba, y un botón de especial con su tiempo de espera.
- Indicador de viento grande y visible, cámara que sigue al proyectil, y pellizcar o
  arrastrar para ver el mapa.
- **Accesibilidad:** las zonas táctiles miden al menos 48 dp, los colores sirven para
  daltónicos (equipos con forma y color) y el texto es escalable.
- **Tutorial jugable** de unos 2 minutos contra un muñeco de práctica.

## 8. Localización (ES/EN)

- Desde el primer día, **ningún texto va escrito en el código**: todo pasa por
  claves (`tr("HUD_WIND")`) con archivos `.po` o CSV.
- No se pone texto dentro de las imágenes. Se reserva un 30 % más de espacio porque los
  textos crecen al traducirlos.
- La ficha de Play se prepara en los dos idiomas (descripción, capturas y gráfico
  destacado).

## 9. QA y pruebas

- **Pruebas unitarias** con GUT para `sim/` (trayectorias, cráteres, daño y caídas).
- **Vectores de prueba compartidos** GDScript ↔ TypeScript en la CI (GitHub Actions).
- **Pruebas de repetición:** se guarda la entrada de cada partida, se vuelve a simular
  y tiene que salir el mismo hash final.
- **Dispositivos:** al menos un móvil de gama baja, uno de gama media y una tablet.
  Si no hay hardware, se usa el *pre-launch report* de Play Console.
- **Lista de pruebas online:** perder la red en mitad del turno, que se acabe el tiempo,
  mandar dos veces el mismo turno, que los dos jugadores busquen partida a la vez y
  pasar la app a segundo plano.

## 10. Legal y propiedad intelectual

- **Las mecánicas no tienen derechos de autor, pero la expresión sí:** nombres,
  personajes, arte, música, UI calcada y textos. Lo hacemos todo propio.
- **No nombrar el juego de referencia** en la ficha de Play, en las palabras clave ni en
  los anuncios. Las políticas de metadatos de Play lo prohíben y es un riesgo legal.
- **Nombre:** "Fendaria Clash" tiene riesgo porque "Clash" está asociado a marcas
  conocidas. Antes de diseñar el logo:
  - Buscar en EUIPO, USPTO y la oficina de marcas de tu país, y también en Play Store.
  - Alternativas: *Fendaria: Skyfire*, *Fendaria Barrage*, *Fendaria: Duelo de Torres*
    o *Fendaria Arcfall*.
- Términos de uso y política de privacidad propios, publicados en una URL fija (puede
  ser GitHub Pages).

## 11. Publicación en Google Play

- **Target API:** el que exija Play en la fecha de subida. Hoy es Android 15 / API 35, y
  el aumento anual suele llegar en agosto; **hay que comprobarlo en Play Console antes
  del hito 5**. Se configura en las opciones de exportación de Godot (Gradle build).
- **AAB firmado** con *Play App Signing*. La *upload key* se guarda fuera del repo, con
  copia de seguridad (si se pierde, recuperarla es un trámite lento).
- **Prueba cerrada:** si la cuenta de desarrollador es **personal y se creó después de
  noviembre de 2023**, Play exige **al menos 12 testers durante 14 días seguidos**
  antes de pasar a producción. **Hay que buscar a esos testers con antelación.**
  Una cuenta de organización no tiene este requisito, pero necesita número D-U-N-S.
- **Borrado de cuenta:** como el juego crea cuentas (aunque sean anónimas), Play pide
  poder **borrar la cuenta desde la app y desde una URL web**. Hay que hacer una Edge
  Function `delete_account`.
- **Data Safety (borrador):** identificador de usuario (anónimo), email si se vincula
  Google, datos de juego, registros de errores y compras si las hay. No hay anuncios.
  El tráfico va cifrado y se ofrece borrado.
- **Clasificación de contenido (IARC):** violencia de dibujos animados leve. Lo esperado
  es PEGI 7 / ESRB E10+, marcando "compras dentro de la app" cuando existan.
- **Público objetivo:** **mayores de 13 años.** Si se incluye a menores de 13 entra en
  la *Families Policy* (SDKs certificados, sin publicidad personalizada, etc.), y
  complica mucho el online y las compras.
- **Ficha:** icono de 512 px, gráfico destacado de 1024×500, entre 4 y 8 capturas en
  horizontal, vídeo opcional y textos en ES/EN.

## 12. Monetización (cosmética, sin pagar para ganar)

- **En el MVP no hay compras**, pero se deja preparado el inventario de cosméticos
  (`profiles.cosmetics`).
- **Después, en orden:**
  1. **Tienda de skins** directas (precio fijo, se ve lo que se compra).
  2. **Pase de temporada** de 6 a 8 semanas, con un camino gratis y otro premium, y
     solo cosméticos: skins, estelas de proyectil, emotes, marcos y efectos de explosión.
- **Sin cajas de botín aleatorias:** obligan a publicar probabilidades y en algunos
  países están restringidas.
- **Google Play Billing** es obligatorio para bienes digitales. Plugin oficial de Godot
  para Play Billing. **Las compras se verifican en el servidor** (Edge Function más
  Google Play Developer API) antes de entregar el cosmético.
- Ningún cosmético cambia el tamaño de la hitbox ni la visibilidad (p. ej., que no haya
  skins casi transparentes).

## 13. Analítica, errores y operación

- **Errores:** SDK de Sentry para Godot, o como mínimo registro propio en Supabase. Se
  declara en Data Safety.
- **Métricas mínimas:** partidas empezadas y terminadas, duración, abandonos, personaje
  elegido, victorias por personaje (para el balance) y retención D1/D7. Basta con una
  tabla `events` en Supabase; no hace falta otro SDK.
- **Configuración remota** (tabla `config`) para ajustar el balance sin publicar una
  versión nueva.

## 14. Producción: hitos revisados

| Hito | Contenido | Criterio de salida |
|---|---|---|
| **0. Preproducción** | GDD, especificación de la simulación, 3 propuestas de estilo visual, búsqueda de la marca, repo y CI | Estilo elegido, nombre validado, GDD aprobado |
| **1. Prototipo offline** | `sim/` determinista, terreno destructible, 1 personaje, 1 mapa, viento, temporizador, caídas, controles táctiles, 2 jugadores en el mismo móvil | Se juega en un móvil real a ≥ 30 fps; las pruebas de repetición pasan |
| **2. Contenido + IA** | 3 personajes, 3 mapas, ítems, IA de 3 niveles, tutorial, ES/EN | Partida completa contra la IA sin errores |
| **3. Online** | Auth anónima y Google, salas con código, búsqueda rápida, `submit_turn` con validación, versión en TS de la simulación y vectores de prueba, borrado de cuenta | 1v1 online estable con 2 dispositivos; hashes iguales |
| **4. Pulido** | Arte final, audio, efectos, UI, accesibilidad, rendimiento en gama baja, analítica, Sentry | Lista de QA superada |
| **5. Publicación** | AAB firmado, ficha ES/EN, privacidad, Data Safety, IARC, **prueba cerrada de 14 días** | Aprobado en producción |
| **6. Post-lanzamiento** | 2v2, tienda de skins, pase de temporada | Según la retención medida |

El 2v2 pasa al hito 6: el sistema de turnos y la simulación se diseñan para N jugadores
desde el hito 1, pero solo se prueba y se balancea después del lanzamiento.

---

## Decisiones pendientes (para hablar)

1. ~~**Nombre:** ¿mantenemos "Fendaria Clash" o vamos a una alternativa?~~ **Provisional:**
   *Fendaria: Skyfire* (falta la búsqueda en registros de marcas).
2. **Estilo visual:** ¿generamos ya las 3 propuestas (pintado a mano, vectorial,
   *pixel art* HD)?
3. **Orden de turnos:** ¿alternos simples en el MVP o el sistema de "peso del turno"
   desde el principio?
4. **Cuenta de Play:** ¿personal o de organización? Si es personal y nueva, hay que
   conseguir 12 testers.
5. **Herramientas de assets generados:** ¿cuáles tienes contratadas con uso comercial
   (Leonardo, SpriteCook, ElevenLabs…)?
6. **Personajes:** ¿te valen Brasa, Cirro y Raíz como punto de partida, o tienes
   personajes de Fendaria que quieras usar?
