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

Los prompts exactos están en [`docs/hito0.md`](docs/hito0.md) y [`docs/arte/conceptos-brasa-hud.md`](docs/arte/conceptos-brasa-hud.md).
