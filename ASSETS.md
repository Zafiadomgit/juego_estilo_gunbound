# Registro de assets

Cada asset que entra al repo necesita una fila aquí. Sin fila, no entra en `main`.

**Estado de licencia:**
- `concepto` = referencia interna; **no se puede publicar** en el juego, la ficha de Play ni el marketing.
- `ok-comercial` = se puede usar en el juego publicado.

| Archivo | Origen / herramienta | Modelo | Fecha | Licencia y condiciones | Estado | Modificado |
|---|---|---|---|---|---|---|
| `docs/arte/hito0/estilo-A-pintado.png` | ElevenLabs (Image & Video), flow `WeLKzJ4kF98PtgxNN78S`, generación `DaRnBBGbZtoTe0UrpDj4` | gpt-image-2.5-sunburst | 2026-12-18 | Generada con el **plan gratuito** de ElevenLabs: sin licencia comercial; para publicarla hay que atribuirla a "elevenlabs.io". Fuente: [ElevenLabs, ¿puedo publicar lo que genero?](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform) | concepto | No |
| `docs/arte/hito0/estilo-B-vectorial.png` | ElevenLabs (Image & Video), flow `WeLKzJ4kF98PtgxNN78S`, generación `hucAMhNkyRnkTQOrj32n` | gpt-image-2.5-sunburst | 2026-12-18 | Igual que la anterior (plan gratuito de ElevenLabs) | concepto | No |
| `docs/arte/hito0/estilo-B-vectorial-canva.png` | Canva (generador de imágenes con IA), media `MAHeFzco93g` | Canva (modelo no indicado) | 2026-12-18 | Según los [AI Product Terms de Canva](https://www.canva.com/policies/magic-studio-terms), la salida es tuya y su uso comercial está permitido si se cumplen esos términos. La protección por copyright de las obras hechas con IA no está garantizada. El archivo es una **miniatura de 198×112**; el original (2720×1536) está en tu cuenta de Canva. | concepto (se podría pasar a ok-comercial) | No |
| `docs/arte/hito0/estilo-C-pixelart.png` | ElevenLabs (Image & Video), flow `WeLKzJ4kF98PtgxNN78S`, generación `0ent59VYwDBiqhYsanKr` | gpt-image-2.5-sunburst | 2026-12-18 | Igual que la anterior (plan gratuito de ElevenLabs) | concepto | No |
| `docs/arte/personajes/brasa-hoja-canva-miniatura.png` | Canva (generador de imágenes con IA), media `MAHeGNxBPVk`, [abrir en Canva](https://www.canva.com/M/MAHeGNxBPVk) | Canva (modelo no indicado) | 2026-12-18 | [AI Product Terms de Canva](https://www.canva.com/policies/magic-studio-terms): la salida es tuya y se permite el uso comercial; el copyright de lo hecho con IA no está garantizado. Es una **miniatura de 198×112**; el original está en tu cuenta de Canva. | concepto | No |
| `docs/arte/hud-maqueta/hud.html` y `hud-maqueta.png` | **Hecho a mano** (HTML/CSS/SVG), renderizado con Chromium/Playwright a 2× | — | 2026-12-18 | Propio. El fondo es `estilo-B-vectorial.png` (ver su fila): **el PNG renderizado hereda el estado `concepto`** hasta que se cambie el fondo. La maqueta en sí (maquetación, iconos SVG, colores) es libre de usar. | concepto (por el fondo) | — |
| `docs/arte/hud-maqueta/retrato-brasa.png`, `retrato-raiz.png` | Recortes de `docs/arte/hito0/estilo-B-vectorial.png` | — | 2026-12-18 | Igual que su origen (plan gratuito de ElevenLabs) | concepto | Sí (recorte y escalado) |
| `docs/arte/hud-maqueta/Fredoka-latin.woff2` | Tipografía Fredoka (subconjunto latino) de [Google Fonts](https://fonts.google.com/specimen/Fredoka) | — | 2026-12-18 | [SIL Open Font License 1.1](https://openfontlicense.org): uso comercial y empaquetado en el juego permitidos; no se puede vender la fuente sola. Hay que incluir la licencia OFL en los créditos. | ok-comercial | No |
| `game/assets/fuentes/Fredoka-latin.woff2` | Copia de `docs/arte/hud-maqueta/Fredoka-latin.woff2` (Google Fonts) | — | 2026-12-18 | SIL Open Font License 1.1 (ver la fila anterior). Hay que incluir la licencia OFL en los créditos del juego. | ok-comercial | No |
| `game/icon.svg` (icono de la app) | **Hecho a mano** en SVG con la paleta de la guía de estilo | — | 2026-12-18 | Propio | ok-comercial (provisional hasta el icono final) | — |
| Brasa, fondo, terreno, efectos y HUD del juego (`game/render/*.gd`, `game/render/terreno.gdshader`, `game/ui/hud.gd`) | **Dibujados por código** (formas vectoriales y shader), sin imágenes | — | 2026-12-18 | Propio | ok-comercial | — |
| `docs/arte/hito1/*.png` | Capturas del prototipo (`game/tests/captura.gd`) | — | 2026-12-18 | Propio | ok-comercial | — |
| Cirro, Raíz, iconos de ítems y especiales, tutorial, tarjetas de selección y paletas de los mapas (`game/render/dibujo_personajes.gd`, `game/ui/*.gd`, `game/data/mapas/*.json`) | **Dibujados por código** (formas vectoriales y shader), sin imágenes | — | 2026-12-18 | Propio | ok-comercial | — |
| `docs/arte/hito2/*.png` | Capturas del hito 2 (`game/tests/captura.gd`) | — | 2026-12-18 | Propio | ok-comercial | — |
| Pase de arte v2: decorado de los mapas (árboles, matas, flores, rocas, columnas, cristales, setas), acabado de pantalla (viñeta y grano), nuevo shader de terreno y nuevo fondo (`game/render/decorado.gd`, `game/render/acabado.gd`, `game/render/acabado.gdshader`, `game/render/terreno.gdshader`, `game/render/fondo.gd`) | **Dibujados por código** (formas vectoriales y shader), sin imágenes ni IA | — | 2026-12-18 | Propio | ok-comercial | — |
| `docs/arte/arte-v2/*.png` | Capturas del pase de arte v2 y comparativas antes/después (`game/tests/captura.gd`) | — | 2026-12-18 | Propio | ok-comercial | — |
| Lumen, Coral, sus proyectiles e iconos, logotipo del menú, isla de la portada, ficha de personaje y resumen de partida (`game/render/dibujo_personajes.gd`, `game/render/efectos.gd`, `game/ui/logo.gd`, `game/ui/escaparate.gd`, `game/ui/ficha_personaje.gd`, `game/ui/resumen_partida.gd`, `game/ui/hud.gd`) | **Dibujados por código** (formas vectoriales), sin imágenes ni IA | — | 2026-12-18 | Propio | ok-comercial | — |
| `game/ui/intro_lumen.gd`, `game/render/rotulo_oro.gdshader` | Intro de Lumen Studio: adaptación a Godot de `www/js/lumen.js` de Fendaria | — | 2026-12-18 | Propio (código del usuario, portado) | ok-comercial | — |
| `docs/arte/hito4/*.png` | Capturas del hito 4 (`game/tests/captura.gd`) | — | 2026-12-19 | Propio | ok-comercial | — |
| `docs/arte/v0.3.1/*.png` | Capturas de la v0.3.1 (`game/tests/captura.gd` y `captura_intro.gd`) | — | 2026-12-18 | Propio | ok-comercial | — |
| `docs/arte/hito3/*.png` | Capturas del hito 3 (`game/tests/captura.gd`) | — | 2026-12-18 | Propio | ok-comercial | — |

## Reciclados de Fendaria

Origen: [`Zafiadomgit/juego_hack_and_slash`](https://github.com/Zafiadomgit/juego_hack_and_slash), commit `14c258f`. Detalle y motivos en [`docs/reciclaje-fendaria.md`](docs/reciclaje-fendaria.md).

| Archivo | Origen en Fendaria | Cómo se creó | Fecha de copia | Licencia y condiciones | Estado | Modificado |
|---|---|---|---|---|---|---|
| `game/assets/audio/music/{title,village,ceniza,cristal,victory,defeat}.ogg` | `www/audio/music/` | Compuesta y sintetizada por código propio (`tools/audio/compose.py`) | 2026-12-18 | Obra propia del autor de Fendaria | ok-comercial | No |
| `game/assets/audio/sfx/*.ogg` (20 efectos) | `www/audio/sfx/` | Sintetizados por código propio (`tools/audio/sfx.py`) o mezclados a partir de los packs de [Kenney](https://www.kenney.nl) RPG Audio, Impact Sounds, Interface Sounds, Sci-Fi Sounds y Casino Audio (`tools/audio/kenney_sfx.py`) | 2026-12-18 | Propio + **CC0** (Kenney; licencia en `game/assets/audio/sfx/KENNEY_LICENSE.txt`). Atribución opcional; se acreditará a Kenney en los créditos. | ok-comercial | No |
| `game/assets/reciclado_fendaria/marca/fendaria-logo-{es,en}.png` | `cinematicas/assets/img/` | Logo de Fendaria (tipografía Cinzel Decorative, OFL) | 2026-12-18 | Marca propia del usuario; la tipografía es OFL 1.1 | referencia de marca | No |
| `game/assets/reciclado_fendaria/iconos/{potion,res,power,crit}.png` | `www/img/ui/potion.png`, `www/img/icons/{res,power,crit}.png` | Generados con IA en **SpriteCook** (confirmado por el usuario el 2026-12-18; en Fendaria las hojas de iconos se cortaban con `tools/art/sc_icons.py`) | 2026-12-18 | Créditos sueltos de SpriteCook, sin suscripción fija. Sus [términos](https://www.spritecook.ai/terms) permiten usar, reproducir y distribuir lo generado, y su web dice que también lo del plan gratis es comercial. El copyright de lo hecho solo con IA no está garantizado. | ok-comercial (provisional por estilo: son pixel art y se rehacen en vectorial) | No |
| `game/assets/reciclado_fendaria/lumen/lumen_farol.webp` | `www/img/ui/lumen_farol.webp` | Farol de Lumen Studio (8 cuadros de 256 px), generado con IA en **SpriteCook** para la intro de Fendaria (`tools/art/VIERNES.md`, 3-nov) | 2026-12-18 | Mismas condiciones de SpriteCook que la fila anterior | ok-comercial | No |
| `game/assets/reciclado_fendaria/lumen/cinzel-decorative-latin-{700,900}-normal.woff2` | `www/fonts/` | Tipografía **Cinzel Decorative** (Natanael Gama), vía Google Fonts / Fontsource | 2026-12-18 | **SIL Open Font License 1.1**: uso comercial libre; hay que incluir la licencia si se distribuye la fuente y acreditarla en los créditos | ok-comercial | No |

Los prompts exactos están en [`docs/hito0.md`](docs/hito0.md) y [`docs/arte/conceptos-brasa-hud.md`](docs/arte/conceptos-brasa-hud.md).
