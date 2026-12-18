# Herramientas para el arte final (con licencia comercial)

Fecha: 2026-12-18 · Contexto: no hay suscripción fija a ninguna herramienta de IA; solo
compras puntuales de créditos. Buscamos opciones gratis o baratas que permitan **vender**
el juego con ese arte.

> **Aviso general:** en muchos países (por ejemplo, EE. UU.), una imagen hecha **solo** con
> IA puede no tener derechos de autor: se puede usar, pero no se puede impedir que otros la
> copien. Para el arte que define la marca (personajes, logo, icono de la app), conviene
> que haya **trabajo humano encima**: retoque, redibujado en vectorial, composición propia.

## Resumen: qué usar para cada cosa

| Necesidad | Recomendación | Por qué |
|---|---|---|
| Iconos, HUD, botones, marcos | **SVG hecho a mano por código** (Claude Code) | Es obra propia, sin dudas de licencia, escala a cualquier resolución y encaja con el estilo B vectorial. Ya lo hicimos así en la [maqueta del HUD](arte/hud-maqueta/hud.html). |
| Personajes y proyectiles (piezas vectoriales) | **SVG por código** a partir de un boceto de IA | El boceto de IA sirve de referencia; el asset final es vector propio. Así el personaje es claramente obra nuestra. |
| Fondos pintados (cielo, nubes, islas lejanas) | **Canva IA** o **Adobe Firefly** | Ambos permiten uso comercial. Son la parte donde menos importa que no haya copyright, porque no definen la marca. |
| Terreno destructible | Textura generada por **shader o por código** en Godot | Tiene que ser procedural igualmente (el terreno es una máscara de bits). |
| Sonido y música | Lo reciclado de Fendaria (propio + **Kenney CC0**), **Freesound** (solo CC0) | Ya registrado en [`ASSETS.md`](../ASSETS.md). |

## Detalle por herramienta

### Disponibles ya en esta sesión

| Herramienta | ¿Uso comercial? | Coste | Notas |
|---|---|---|---|
| **SVG por código** (Claude Code) | ✅ Sí, es obra propia | Incluido | La opción más segura. Recomendada para todo lo vectorial. |
| **Canva IA** (conector de Canva) | ✅ Sí. Según los términos de IA de Canva, lo generado es del usuario. | Créditos de IA de tu cuenta de Canva | Desde aquí solo puedo descargar miniaturas (el proxy bloquea `media.canva.com`). La imagen grande se abre en tu cuenta de Canva. |
| **Figma IA** (conector de Figma: imagen e **ilustración vectorial**) | ⚠️ Por verificar | Depende de tu plan de Figma | Genera **vectores**, lo que encaja con el estilo B. Antes de usarlo para arte final hay que leer los términos de IA de Figma. |
| **Vercel AI Gateway** (imagen) | ⚠️ Depende del modelo | Se cobra en tu cuenta de Vercel | La licencia la pone cada proveedor del modelo; habría que revisarla para el modelo elegido. |
| **ElevenLabs** (plan gratis) | ❌ No: el plan gratis no da licencia comercial y exige atribución | Gratis, con límite diario | Solo para conceptos internos, como las 3 propuestas del hito 0. |

### Externas (las usarías tú)

| Herramienta | ¿Uso comercial? | Coste | Notas |
|---|---|---|---|
| **Adobe Firefly** | ✅ Sí. Adobe dice que lo generado con sus modelos es seguro para uso comercial, también en el plan gratis (salvo funciones beta que indiquen lo contrario). | Plan gratis con generaciones diarias limitadas | Entrenado con contenido licenciado: es la opción con menos riesgo legal. [FAQ de planes](https://www.adobe.com/products/firefly/plans.html), [FAQ de Firefly](https://helpx.adobe.com/firefly/get-set-up/learn-the-basics/adobe-firefly-faq.html). |
| **Recraft** | ❌ en el plan gratis (las imágenes son de Recraft y públicas). ✅ en el plan de pago, y las imágenes siguen siendo tuyas aunque canceles. | De pago mensual | Es la mejor herramienta para **vectores/SVG** con IA. Se podría pagar **un solo mes** para producir el lote final y cancelar. [Derechos comerciales](https://www.recraft.ai/docs/plans-and-billing/commercial-rights-and-ownership). |
| **SpriteCook** | ✅ Sus [términos](https://www.spritecook.ai/terms) dejan usar, reproducir y distribuir lo generado; su web dice que también lo gratis es comercial. | Créditos | Orientado a *pixel art* y *sprites*: sirve menos para el estilo B. |
| **Leonardo** | ⚠️ Gratis: se puede usar, pero la imagen es de Leonardo y es pública. De pago: es tuya. | Las recargas de tokens exigen una suscripción activa | Igual que con Recraft, solo valdría la pena pagando un mes. [Uso comercial](https://intercom.help/leonardo-ai/en/articles/8044018-commercial-usage). |
| **FLUX.1 [schnell]** en local | ✅ Licencia Apache 2.0, uso comercial permitido ([ficha del modelo](https://huggingface.co/black-forest-labs/FLUX.1-schnell)) | Gratis, pero necesita una GPU (tu PC o Google Colab) | Ojo: **FLUX.1 [dev]** no permite uso comercial sin licencia aparte. |
| **SDXL** en local | ✅ Con condiciones (licencia CreativeML Open RAIL++-M, con restricciones de uso) | Gratis con GPU | Hay que revisar la licencia de cada *checkpoint* o LoRA de la comunidad: muchos de Civitai no permiten uso comercial o imitan estilos de otros juegos. |

### Bancos de assets libres (sin IA)

| Fuente | Licencia | Notas |
|---|---|---|
| [Kenney](https://kenney.nl) | CC0 | Ya usamos sus sonidos. Tiene partículas y UI que sirven de base. |
| [OpenGameArt](https://opengameart.org) | Variable (CC0, CC-BY, GPL…) | Revisar cada asset. Preferir CC0 o CC-BY (citando al autor). Evitar GPL en arte. |
| [Freesound](https://freesound.org) | Variable | Solo CC0 o CC-BY. Evitar los CC-BY-NC (no comercial). |

## Propuesta de flujo

1. **Concepto:** Canva o Firefly (o ElevenLabs solo para uso interno) generan la idea.
2. **Asset final:** se redibuja en **SVG por código** con la paleta de la
   [guía de estilo](guia-estilo.md). Así es obra propia, coherente y escalable.
3. **Fondos pintados:** Canva o Firefly, retocados (color, composición, capas de
   parallax) para que lleven trabajo humano.
4. **Registro:** cada archivo va a [`ASSETS.md`](../ASSETS.md) con la herramienta, el plan,
   la fecha, el *prompt* y la licencia. Si se usa una herramienta de pago, guardar el
   recibo o una captura del plan activo ese día como prueba.
5. **Nunca** usar *prompts* con nombres de otros juegos, artistas o franquicias.

Si en algún momento se quiere acelerar, la mejor inversión puntual es **un mes de Recraft**
(vectores con IA y propiedad que se conserva al cancelar) para producir el lote grande de
assets de una vez.
