# Guía de estilo visual v0.2

> **Actualización (2026-12-19), manda sobre lo de abajo:** el estilo de la hoja de concepto
> de Brasa ([`arte/rediseno/01-brasa-hoja.jpg`](arte/rediseno/01-brasa-hoja.jpg)) es el
> estilo de **todo el juego**: ilustración 2D pintada a mano y estilizada, también para
> personajes, cielo, fondos, terreno, decorado y efectos. El dibujo por código de los
> personajes y del terreno queda sustituido. Reglas completas, dirección por capa y lista
> de piezas pendientes con su costo: [`direccion-de-arte.md`](direccion-de-arte.md). Las
> paletas y la regla de lectura por capas de esta guía siguen valiendo.

**Decisión (2026-12-18):** el estilo **B (vectorial estilizado)** es la base de todo lo
jugable, y los **fondos llevan la luz y la atmósfera del estilo A** (pintado a mano).
Referencias: [`arte/hito0/estilo-B-vectorial.png`](arte/hito0/estilo-B-vectorial.png) y
[`arte/hito0/estilo-A-pintado.png`](arte/hito0/estilo-A-pintado.png). Las dos son solo
concepto; ver [`ASSETS.md`](../ASSETS.md).

## 1. Capas y reglas de lectura

La pantalla se divide en 3 capas, y cada una tiene sus propias reglas:

| Capa | Estilo | Saturación / contraste | Detalle |
|---|---|---|---|
| **Primer plano jugable**: personajes, terreno destructible, proyectiles, ítems | B: formas planas, gradiente sutil, *cel shading* de 2 tonos, contorno oscuro de 2–3 px (a 1080p) | El **más alto** de la escena | Siluetas que se reconozcan a 1/6 del alto de la pantalla |
| **Plano medio**: islas cercanas, ruinas, árboles | Transición: formas de B con la luz cálida de A | Medio | Detalle medio, sin contorno |
| **Fondo**: cielo, islas lejanas, cascadas, sol | A: pintado, rayos de luz, niebla, *bloom* | Bajo, con perspectiva atmosférica (hacia el color del cielo) | Desenfoque suave y parallax lento |

**Regla de oro:** nada del fondo puede tener más contraste que un proyectil o un
personaje. El proyectil y su trayectoria deben ser lo más brillante de la pantalla.

## 2. Paleta base

Los colores salen de la referencia B, con el acento cálido de A. Son los *tokens* de
partida y se ajustarán al hacer la hoja de estilo.

| Token | Hex | Uso |
|---|---|---|
| `cielo-dia` | `#5EA3B9` | Cielo principal (bioma Pradera flotante) |
| `cielo-claro` | `#9FCAD3` | Horizonte y niebla del fondo |
| `nube` | `#E2E2DA` | Nubes y mar de nubes |
| `crema-sol` | `#F3E4CB` | Sol, luces altas cálidas y fondo de los paneles de UI |
| `roca` | `#675951` | Roca del terreno (cara visible) |
| `roca-sombra` | `#383C3A` | Sombras, contornos y la parte de abajo de las islas |
| `musgo` | `#8E9B8A` → verde vivo `#7FB04A` | Hierba y musgo (el vivo solo en primer plano) |
| `magma` | `#FF7A1A` | Brasa: grietas, proyectil y cráteres calientes |
| `coral` | `#E8705A` | Estandartes, botones principales de UI y acento cálido |
| `oro-atardecer` | `#F5C79A` | Luz de borde de A en el plano medio y el fondo |

**Equipos:** azul `#3D8BFF` y coral `#E8705A`, cada uno con una forma distinta (círculo y
rombo) en el marcador, para que se distingan sin depender del color.

## 3. Biomas (mapas del MVP)

| Mapa | Luz | Dominantes | Cielo |
|---|---|---|---|
| Pradera flotante | Mediodía y tarde | Verde musgo, crema | `cielo-dia` |
| Cañón de ceniza | Atardecer rojo (luz de A) | Roca oscura, magma, naranja | Degradado coral → violeta |
| Bosque de cristal | Crepúsculo | Turquesa, lavanda, cristales que brillan | Azul profundo con estrellas |

## 4. Efectos y *game feel* (lo que hace que se vea AAA)

- **Impacto:** *hit-stop* de 50–80 ms, temblor de cámara según el daño, destello blanco
  de 1 frame en quien recibe el golpe y número de daño con rebote.
- **Cráter:** el borde brilla con `magma` y se enfría a `roca-sombra` en unos 1,5 s
  (shader). Las partículas de escombro caen al vacío con parallax.
- **Proyectil:** estela de partículas por GPU y trayectoria punteada mientras se apunta
  (como en la referencia B).
- **Personajes:** respiración en reposo, *squash & stretch* al disparar y retroceso del
  arma.
- **UI:** paneles `crema-sol` con esquinas redondeadas y sombra suave, botones `coral`,
  *easing* *back-out* en las entradas y un sonido en cada interacción.

## 5. Próximos entregables de arte

1. **Hoja de personaje de Brasa:** frente, perfil, 3/4, poses de disparo y de golpe.
   Será la referencia fija para generar el resto con coherencia.
2. **Maqueta del HUD** sobre la escena B: viento, barra de potencia con la marca del
   tiro anterior, combustible, ítems, temporizador y vida.
3. **Hoja de terreno:** textura de superficie con hierba, roca interior y borde de
   cráter que se pueda repetir.

> Para producir los assets finales (que sí se publican) hace falta una herramienta con
> licencia comercial. Ver la sección 3 de [`hito0.md`](hito0.md).
