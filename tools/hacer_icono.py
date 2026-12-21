#!/usr/bin/env python3
"""Icono de la app hecho con arte pintado que ya existe, sin generar nada.

v0.6.9: el logo pintado de la pantalla de inicio (game/assets/ui/logo.png, de
docs/arte/v0.6.7/originales/logo.png) sobre el cielo del Cañón de ceniza
(docs/arte/v0.6.0/originales/fondo-ceniza.jpg), con un halo cálido detrás.
(Hasta v0.6.8 era Brasa disparando con el meteoro de su ulti.)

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
    """El logo, de `zona` px de ancho, centrado en un cuadrado de `lado` px."""
    capa = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    logo = Image.open(os.path.join(GAME, "assets/ui/logo.png")).convert("RGBA")
    logo = logo.crop(logo.getbbox())
    logo = logo.resize((zona, int(logo.height * zona / logo.width)), Image.LANCZOS)
    x = (lado - logo.width) // 2
    y = (lado - logo.height) // 2 - lado // 40
    # Sombra suave para despegarlo del cielo.
    sombra = Image.new("RGBA", logo.size, (20, 8, 12, 0))
    sombra.putalpha(logo.getchannel("A").point(lambda a: int(a * 0.7)))
    sombra = sombra.filter(ImageFilter.GaussianBlur(lado / 60))
    capa.alpha_composite(sombra, (x, y + lado // 60))
    capa.alpha_composite(logo, (x, y))
    return capa


def halo(img):
    """Oscurece los bordes y deja un resplandor cálido en el centro, detrás del logo."""
    lado = img.width
    luz = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(luz).ellipse((lado * 0.12, lado * 0.18, lado * 0.88, lado * 0.82), fill=255)
    luz = luz.filter(ImageFilter.GaussianBlur(lado / 7))
    oscuro = Image.new("RGBA", (lado, lado), (32, 14, 22, 255))
    resplandor = Image.new("RGBA", (lado, lado), (255, 150, 70, 255))
    base = Image.composite(img, Image.blend(img, oscuro, 0.55), luz)
    return Image.blend(base, Image.composite(resplandor, base, luz.point(lambda a: int(a * 0.25))), 1.0)


def main():
    destino = os.path.join(GAME, "assets", "icono")
    os.makedirs(destino, exist_ok=True)
    # Adaptativo: 432 px con la zona segura de 288 px en el centro (Android recorta el resto).
    halo(fondo(432)).convert("RGB").save(os.path.join(destino, "fondo.png"))
    delante = primer_plano(432, 280)
    delante.save(os.path.join(destino, "primer_plano.png"))
    mono = Image.new("RGBA", delante.size, (255, 255, 255, 0))
    mono.putalpha(delante.getchannel("A").point(lambda a: 255 if a > 100 else 0))
    mono.save(os.path.join(destino, "monocromo.png"))
    # Icono sin capas: fondo + primer plano más grande, con esquinas redondeadas.
    icono = halo(fondo(512))
    icono.alpha_composite(primer_plano(512, 480))
    mascara = Image.new("L", (512, 512), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, 511, 511), radius=112, fill=255)
    icono.putalpha(ImageChops.multiply(icono.getchannel("A"), mascara))
    icono.save(os.path.join(GAME, "icon.png"))
    print("listo")


if __name__ == "__main__":
    main()
