# Hito 0: revisión de marca y propuestas de estilo visual

Fecha: 2026-12-18 · Estado: estilo decidido (B + atmósfera de A); nombre provisional **Fendaria: Skyfire**

> **Nombre provisional (2026-12-18):** *Fendaria: Skyfire*. Antes de publicar hay que
> buscarlo en EUIPO, USPTO, la oficina de marcas de tu país y Play Store.
>
> **Decisión de estilo (2026-12-18):** B vectorial como base del juego, con la luz y la
> atmósfera de A en los fondos. Ver la [guía de estilo](guia-estilo.md).

---

## 1. Revisión de marca

> Esto es una búsqueda previa en la web, **no** una búsqueda oficial de marcas. No pude
> acceder desde aquí a las bases de datos oficiales (EUIPO, USPTO, WIPO Global Brand
> Database). Antes de registrar el nombre o hacer el logo, hay que buscar en ellas
> (clases 9, 28 y 41) o pedírselo a un abogado de marcas.

| Nombre | Qué encontré | Riesgo |
|---|---|---|
| **Fendaria** | No aparece ningún juego ni marca con ese nombre en la búsqueda web. | Bajo (falta confirmarlo en los registros) |
| **"Clash"** (en *Fendaria Clash*) | Supercell tiene muchas marcas con CLASH (CLASH OF CLANS, CLASH ROYALE y varias solicitudes de **CLASH a secas**). En una disputa de dominio en India, reclamó **derechos exclusivos sobre la palabra CLASH** "en India y en todo el mundo" ([INDRP 1822, clasharena.in](https://www.registry.in/s3-assets/indrp-1822.pdf); [CLASH 79232107](https://trademarkdir.com/trademark/clash-79232107); [marcas de Supercell Oy](https://trademarks.justia.com/owners/supercell-oy-2423130)). | **Alto**: es la misma categoría (juegos móviles) y es un titular que defiende la marca activamente |
| **Arcfall** | Ya existe *ARCFALL: Extraction Shooter* en Android ([appgoblin](https://appgoblin.info/apps/nova.extracionshooter)). | Medio-alto: es la misma tienda |
| **Skyfire / Barrage** | No encontré juegos de artillería con esos nombres en Play. | Por confirmar |

**Recomendación:** quitar "Clash" y no usar "Arcfall". Propuestas para el nombre:
1. **Fendaria: Skyfire**: encaja con las islas flotantes y los proyectiles de fuego,
   que aparecen en las tres propuestas.
2. **Fendaria Barrage**: el término de artillería es más claro, pero es una palabra
   genérica y por eso más difícil de registrar sola.
3. **Fendaria: Duelo de Islas / Isle Duel**: descriptivo y funciona en los dos idiomas.

Lo más fácil de proteger es **Fendaria** como marca principal, con un subtítulo
descriptivo.

---

## 2. Propuestas de estilo

Las tres muestran la **misma escena**, para comparar solo el estilo: Brasa (golem de
forja) contra Raíz (tortuga de asedio), sobre terreno destructible en islas flotantes,
con un proyectil en el aire. Todas son 16:9 a 1280×720.

### A. Pintado a mano: "Atardecer épico"
![Estilo A](arte/hito0/estilo-A-pintado.png)

- **Puntos fuertes:** el más espectacular, con aspecto de cinemática y de juego caro.
  Muy bueno para la ficha de Play, la pantalla de carga y el marketing.
- **Riesgos:** mucho detalle, que en una pantalla de móvil de 6" se vuelve ruido. El
  terreno destructible tiene que partirse con una máscara sin que se note el corte.
  Producir y animar los sprites cuesta más.

### B. Vectorial estilizado: "Cielo limpio"
![Estilo B](arte/hito0/estilo-B-vectorial.png)

- **Puntos fuertes:** el más **legible jugando**: siluetas claras, el proyectil y la
  trayectoria se distinguen del fondo y la paleta está controlada. Es el más fácil de
  trocear en capas, animar con huesos (Skeleton2D) y mantener coherente entre muchos
  personajes y skins. Es también el que mejor encaja con el terreno destructible
  (bordes nítidos y cráteres limpios).
- **Riesgos:** si no se pule la iluminación, puede parecer genérico.

### C. Pixel art HD: "Crepúsculo lunar"
![Estilo C](arte/hito0/estilo-C-pixelart.png)

- **Puntos fuertes:** el ambiente con más carácter, y el pixel art destructible queda
  muy natural (se rompe "píxel a píxel").
- **Riesgos:** es el más difícil de mantener coherente con IA, porque mezcla
  resoluciones de píxel y obliga a retocar mucho a mano. Se escala mal a diferentes
  densidades de pantalla y gusta a un público más de nicho.

### Recomendación de dirección de arte (calidad AAA)

**B como base para el juego, con la iluminación y la atmósfera de A:**

- **Lo jugable** (personajes, terreno, proyectiles, UI): formas limpias de B, con
  siluetas legibles a 1/6 de pantalla y una paleta controlada por bioma.
- **El ambiente** (fondos en parallax, cielos, luz de atardecer, rayos de luz,
  partículas): la riqueza de A, aplicada solo a capas lejanas y desenfocadas para que
  no compitan con lo jugable.
- **El acabado AAA** viene sobre todo del *motion* y de los efectos, no solo de la
  ilustración. Es lo que hay que cuidar desde el hito 1:
  - *hit-stop* (pausa de unos 60 ms al impactar) y temblor de cámara según el daño;
  - partículas en GPU (brasas, polvo, escombros que caen al vacío);
  - *squash & stretch* al disparar y animación de espera con respiración;
  - shader del borde del cráter (brasa al rojo que se enfría);
  - números de daño con tipografía propia y rebote;
  - transiciones de UI con *easing* y sonido en cada interacción.
- **Siguiente paso de arte:** una *hoja de estilo* con la paleta por bioma, una hoja
  de personaje de Brasa (frente, perfil, 3/4 y poses) y una maqueta de HUD sobre la
  escena B.

---

## 3. Licencias de estas imágenes (importante)

Las imágenes están **registradas en [`ASSETS.md`](../ASSETS.md)** con su herramienta,
modelo, ID de generación y fecha.

- **A, B y C se generaron con el plan gratuito de ElevenLabs.** Según
  [ElevenLabs](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform),
  ese plan **no incluye licencia comercial** y exige atribución ("elevenlabs.io"). Por
  eso son **solo concepto y referencia interna**: no pueden ir en el juego, la ficha de
  Play ni la publicidad.
- La versión B de Canva (miniatura) se rige por los
  [AI Product Terms de Canva](https://www.canva.com/policies/magic-studio-terms):
  la salida es tuya y se permite el uso comercial si se cumplen esos términos.
- **En casi ningún país está garantizado el copyright** de las imágenes generadas
  solo con IA (incluido EE. UU.). Para que el arte final sea protegible y realmente
  "propio", lo recomendable es usar la IA para conceptos y redibujar o retocar a mano
  de forma sustancial los assets finales.
- **Antes de producir los assets finales** hay que elegir una herramienta con licencia
  comercial: un plan de pago de ElevenLabs, Canva, o Leonardo o SpriteCook con plan
  comercial.

### Prompts usados (para reproducirlos)

Los tres comparten la base: *"Original fantasy turn-based artillery mobile game, in-game
landscape screenshot concept… forge golem made of dark basalt with lava cracks and a
mortar cannon… ancient siege turtle with a mossy stone shell carrying a wooden
ballista… destructible floating island terrain with a crater… projectile arc… empty
space at top and bottom for UI. No text, no logos, no UI."*

- **A:** "premium AAA hand-painted 2D art… lush painterly illustration, soft rim
  lighting, warm golden-hour sunset… waterfalls and glowing crystal spires, volumetric
  god rays."
- **B:** "premium AAA stylized 2D vector art… crisp flat vector shapes with subtle
  gradients and soft cel shading… teal, coral and cream… geometric clouds and a large
  stylized sun… dotted arc."
- **C:** "premium high-definition pixel art… modern dynamic lighting, glowing particles
  and bloom… purples, magentas and amber… ancient ruins and a giant moon."

Ningún prompt menciona otro juego ni pide imitar su estilo.
