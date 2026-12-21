#!/usr/bin/env python3
"""Icono de la app (v0.6.3) hecho con arte pintado que ya existe, sin generar nada.

Fondo: el cielo del Cañón de ceniza (docs/arte/v0.6.0/originales/fondo-ceniza.jpg).
Delante: Brasa disparando (docs/arte/rediseno/poses/brasa/3-disparo.png) y el
meteoro de su ulti (game/assets/efectos/ulti/meteoro.png).

Escribe en game/:
  icon.png                      icono del proyecto y de Android sin capas (512 px, con esquinas)
  assets/icono/primer_plano.png adaptativo de Android: capa delantera (432 px)
  assets/icono/fondo.png        adaptativo de Android: capa de fondo (432 px)
  assets/icono/monocromo.png    adaptativo de Android 13+: silueta para el tema (432 px)

Uso: python3 tools/hacer_icono.py   (desde la raíz del repositorio)
"""
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(RAIZ, "game")


def fondo(lado):
    cielo = Image.open(os.path.join(RAIZ, "docs/arte/v0.6.0/originales/fondo-ceniza.jpg")).convert("RGBA")
    # Recorte cuadrado alrededor del sol del atardecer.
    w, h = cielo.size
    c = h
    x = int(w * 0.5 - c / 2)
    return cielo.crop((x, 0, x + c, c)).resize((lado, lado), Image.LANCZOS)


def primer_plano(lado, zona):
    """Brasa y el meteoro dentro de un cuadrado de `zona` px centrado en `lado`."""
    capa = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    brasa = Image.open(os.path.join(RAIZ, "docs/arte/rediseno/poses/brasa/3-disparo.png")).convert("RGBA")
    brasa = brasa.crop(brasa.getbbox())
    alto = int(zona * 0.86)
    brasa = brasa.resize((int(brasa.width * alto / brasa.height), alto), Image.LANCZOS)
    meteoro = Image.open(os.path.join(GAME, "assets/efectos/ulti/meteoro.png")).convert("RGBA")
    m_alto = int(zona * 0.42)
    meteoro = meteoro.resize((int(meteoro.width * m_alto / meteoro.height), m_alto), Image.LANCZOS)
    borde = (lado - zona) // 2
    capa.alpha_composite(meteoro, (borde + zona - meteoro.width, borde))
    # Sombra suave bajo Brasa para separarlo del fondo.
    sombra = Image.new("RGBA", brasa.size, (0, 0, 0, 0))
    sombra.putalpha(brasa.getchannel("A").point(lambda a: int(a * 0.55)))
    sombra = sombra.filter(ImageFilter.GaussianBlur(lado / 90))
    bx = borde + int(zona * 0.02)
    by = borde + zona - brasa.height
    capa.alpha_composite(sombra, (bx + lado // 120, by + lado // 120))
    capa.alpha_composite(brasa, (bx, by))
    return capa


def main():
    destino = os.path.join(GAME, "assets", "icono")
    os.makedirs(destino, exist_ok=True)
    # Adaptativo: 432 px con la zona segura de 288 px en el centro (Android recorta el resto).
    fondo(432).convert("RGB").save(os.path.join(destino, "fondo.png"))
    delante = primer_plano(432, 262)
    delante.save(os.path.join(destino, "primer_plano.png"))
    mono = Image.new("RGBA", delante.size, (255, 255, 255, 0))
    mono.putalpha(delante.getchannel("A").point(lambda a: 255 if a > 100 else 0))
    mono.save(os.path.join(destino, "monocromo.png"))
    # Icono sin capas: fondo + primer plano más grande, con esquinas redondeadas.
    icono = fondo(512)
    icono.alpha_composite(primer_plano(512, 430))
    mascara = Image.new("L", (512, 512), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, 511, 511), radius=112, fill=255)
    icono.putalpha(ImageChops.multiply(icono.getchannel("A"), mascara))
    icono.save(os.path.join(GAME, "icon.png"))
    print("listo")


if __name__ == "__main__":
    main()
