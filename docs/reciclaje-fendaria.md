# Reciclaje de assets de Fendaria

Fecha: 2026-12-18 · Origen: [`Zafiadomgit/juego_hack_and_slash`](https://github.com/Zafiadomgit/juego_hack_and_slash), commit `14c258f`

Revisé las 747 imágenes del repo (con hojas de contacto por carpeta), su documentación
de arte (`tools/art/ESTILO.md`, `tools/art/sc_out/ASSETS.md`), las herramientas de
generación y los créditos de audio del `README.md`.

## Qué se recicla

### Audio: se puede usar en el juego publicado ✅
Todo el audio de Fendaria es **propio o CC0**:
- **Música:** está **compuesta y sintetizada por código** (`tools/audio/compose.py`), así
  que es obra propia.
- **Efectos:** están sintetizados por código (`tools/audio/sfx.py`) o mezclados a partir
  de los **packs CC0 de Kenney** (`tools/audio/kenney_sfx.py`, licencia incluida).

Copiados a `game/assets/audio/`:

| Archivo | Uso previsto en el juego |
|---|---|
| `music/title.ogg` | Menú principal |
| `music/village.ogg` | Lobby y salas |
| `music/ceniza.ogg` | Mapa *Cañón de ceniza* |
| `music/cristal.ogg` | Mapa *Bosque de cristal* |
| `music/victory.ogg`, `music/defeat.ogg` | Fin de partida |
| `sfx/boom.ogg` | Explosión e impacto en el terreno |
| `sfx/fireshot.ogg`, `shoot*.ogg` | Disparos (normal y por personaje) |
| `sfx/hit*.ogg`, `hurt.ogg`, `crit.ogg` | Daño recibido y golpe crítico |
| `sfx/heal.ogg`, `shield.ogg`, `magic.ogg` | Ítems Curación y Escudo, y especial |
| `sfx/step.ogg` | Movimiento (gasta combustible) |
| `sfx/die.ogg` | Eliminación o caída fuera del mapa |
| `sfx/click.ogg` | UI |
| `sfx/level.ogg`, `coin.ogg`, `loot.ogg`, `xp.ogg` | Recompensas del final de partida |

Falta música para *Pradera flotante*: Fendaria no tiene una pista que encaje (sus mapas
son de mazmorras). Se puede componer con el mismo `compose.py`.

### Marca: logo de Fendaria (referencia) 🟡
`game/assets/reciclado_fendaria/marca/fendaria-logo-{es,en}.png`. Sirve como referencia
para la marca común (letras doradas grabadas, tipografía Cinzel Decorative con licencia
OFL). El logo del juego nuevo llevará su propio subtítulo (ver la revisión de marca en
[`hito0.md`](hito0.md)).

### Iconos provisionales para el prototipo 🟡
`game/assets/reciclado_fendaria/iconos/`:
- `potion.png` → Curación
- `res.png` → Escudo
- `power.png` → Doble disparo
- `crit.png` → Especial

**Son solo provisionales** para los hitos 1 y 2:
- Son **pixel art**, y el estilo elegido es **vectorial** (B). Mezclarlos rompería la
  coherencia visual.
- **Licencia: por verificar.** No hubo suscripción fija; se compraron créditos sueltos
  para Fendaria (aclarado el 2026-12-18). Lo que dicen los términos:
  - **SpriteCook:** sus [términos](https://www.spritecook.ai/terms) permiten usar,
    reproducir y distribuir lo generado. Su web dice que incluso lo del plan gratis es
    de uso comercial. Si el icono salió de SpriteCook, en principio está bien.
  - **Leonardo:** con plan gratis, Leonardo es dueño de la imagen y es pública (deja
    usarla comercialmente, pero no es tuya). Con plan de pago es tuya
    ([ayuda de Leonardo](https://intercom.help/leonardo-ai/en/articles/8044018-commercial-usage)).
    Las recargas de tokens [solo se pueden usar con una suscripción activa](https://intercom.help/leonardo-ai/en/articles/9044700-tokens-frequently-asked-questions),
    así que si recargaste ahí, lo más probable es que ese mes tuvieras plan de pago.
  - Cómo confirmarlo: en el historial de Leonardo, si la imagen aparece como
    **privada**, se hizo con plan de pago.
- Da igual para el juego final: se rehacen en vectorial por estilo.

Los iconos finales se rehacen en vectorial; ya hay versiones SVG en la
[maqueta del HUD](arte/hud-maqueta/hud.html).

## Qué NO se recicla, y por qué

| Assets | Motivo |
|---|---|
| Héroes, villanos y monstruos (`heroes/`, `monsters/`, `portraits/`, `tools/art/sc_out/`) | **Riesgo de propiedad intelectual de terceros.** Varios usan nombres de otro juego comercial (`iop`, `cra`, `feca` como clases; `bouftou`, `tofu`, `arakne`, `craqueleur`, `pissenlit` como monstruos), y la guía de estilo de Fendaria genera los sprites con el prompt *"Octopath Traveler HD-2D style"*. El proyecto nuevo prohíbe nombres de otros juegos y prompts "al estilo de". |
| Retratos de dioses (`gods/`), *keyart*, ilustraciones de mundos | Su estilo es otro (pintado oscuro y semirrealista), no encajan en B, y no está claro con qué plan se generaron. |
| Texturas de suelo (`ground/`) | Son vistas desde arriba para un *hack and slash*. El terreno de artillería es de perfil lateral y necesita otra textura. |
| Kit de UI (`ui/kit/`): marcos dorados ornamentados | Su estética de fantasía oscura y dorada choca con la UI clara de crema y coral elegida. Puede servir de inspiración para un **tema de temporada**. |
| Atlas de props y talentos | Son pixel art pensado para otro tipo de cámara. |

## Pendiente de confirmar por ti

1. **¿Con cuál herramienta se hizo cada icono** (SpriteCook o Leonardo)? Si fue
   Leonardo, ¿la imagen aparece como privada en tu historial? Solo importa mientras
   los usemos de provisionales.
2. **Aviso sobre Fendaria:** los nombres de clases y monstruos de otro juego y el prompt
   con el nombre de otro juego son un riesgo para la propia Fendaria si está publicada
   o va a publicarse en Play. Conviene renombrarlos y regenerar esos sprites sin
   mencionar otros juegos.
