#!/usr/bin/env python3
"""Recorta una hoja de animación de caminar pintada (v0.7.0) para el juego.

Entrada: docs/arte/v0.7.0/originales/<campeón>-caminar.png, 6 fotogramas en una
rejilla de 3 columnas x 2 filas sobre verde puro (#00FF00), mirando a la derecha.

Salida: game/assets/campeones/<campeón>/caminar.png, una tira horizontal de 6 celdas
iguales con los pies del campeón abajo en el centro de cada celda.

Para que no tiemble al animar, cada fotograma se alinea así:
  - en vertical, por el punto más bajo (los pies apoyados);
  - en horizontal, por el centro de la mitad de arriba (cañón y tronco), que apenas se
    mueve al andar, en vez de por la caja entera (que cambia con las piernas).
Además se igualan las alturas (la IA no las clava) a la mediana.

Uso: python3 tools/procesar_caminar.py brasa
"""
import os
import statistics
import sys

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COLS, FILAS = 3, 2
ALTO_CELDA = 300   # px de la celda de salida
MARGEN = 6


def sin_verde(img):
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            verdor = g - max(r, b)
            if verdor > 90:
                px[x, y] = (0, 0, 0, 0)
            elif verdor > 25:
                k = (verdor - 25) / 65.0
                px[x, y] = (r, max(r, b), b, int(255 * (1 - k)))
    return img


def caja(img):
    return img.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()


def main():
    pj = sys.argv[1] if len(sys.argv) > 1 else "brasa"
    hoja = sin_verde(Image.open(os.path.join(RAIZ, f"docs/arte/v0.7.0/originales/{pj}-caminar.png")))
    w, h = hoja.width // COLS, hoja.height // FILAS
    cuadros = []
    for fila in range(FILAS):
        for col in range(COLS):
            celda = hoja.crop((col * w, fila * h, (col + 1) * w, (fila + 1) * h))
            cuadros.append(celda.crop(caja(celda)))
    alto = statistics.median(c.height for c in cuadros)
    escala = (ALTO_CELDA - 2 * MARGEN) / alto
    datos = []
    for c in cuadros:
        # Misma escala para todos, salvo que la IA haya cambiado mucho el tamaño.
        f = escala * (alto / c.height if abs(c.height - alto) / alto > 0.04 else 1.0)
        c = c.resize((round(c.width * f), round(c.height * f)), Image.LANCZOS)
        arriba = c.crop((0, 0, c.width, c.height // 2))
        x0, _, x1, _ = caja(arriba)
        datos.append((c, (x0 + x1) / 2))
    ancho = max(max(cx, c.width - cx) for c, cx in datos) * 2 + 2 * MARGEN
    ancho = int(ancho + 1)
    tira = Image.new("RGBA", (ancho * len(datos), ALTO_CELDA), (0, 0, 0, 0))
    for i, (c, cx) in enumerate(datos):
        tira.alpha_composite(c, (int(i * ancho + ancho / 2 - cx), ALTO_CELDA - MARGEN - c.height))
    destino = os.path.join(RAIZ, f"game/assets/campeones/{pj}/caminar.png")
    tira.save(destino)
    print(destino, tira.size, "celda", ancho, "x", ALTO_CELDA)


if __name__ == "__main__":
    main()
