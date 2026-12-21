#!/usr/bin/env python3
"""Recorta una hoja de animación de caminar pintada (v0.7.0) para el juego.

Entrada: docs/arte/v0.7.0/originales/<campeón>-caminar.png, 6 fotogramas en una
rejilla de 3 columnas x 2 filas sobre verde puro (#00FF00), mirando a la derecha.

Salida: game/assets/campeones/<campeón>/caminar.png, una tira horizontal de 6 celdas
iguales con los pies del campeón abajo en el centro de cada celda.

Para que no tiemble al animar (la IA repinta cada fotograma un poco movido o más
grande), cada fotograma se REGISTRA contra el primero: se busca la escala y el
desplazamiento que mejor superponen la mitad de arriba (cañón y tronco, que al andar
no deberían moverse). Así el cuerpo queda clavado y sólo cambian las piernas; el
balanceo arriba/abajo lo pone el juego por código, igual en todos los campeones.

Uso: python3 tools/procesar_caminar.py brasa
     python3 tools/procesar_caminar.py brasa disparo   (hoja de disparo, v0.7.3)

Con "disparo" la entrada es docs/arte/v0.7.3/originales/<campeón>-disparo.png y el
registro usa la silueta entera (el cuerpo SÍ se mueve con el retroceso; solo se quita
el temblor y el cambio de tamaño de la IA). Sale en game/assets/campeones/<pj>/disparo.png.
"""
import os
import sys

import numpy as np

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


def _alfa(img, ancho, alto):
    """Canal alfa de img pegada en un lienzo ancho x alto (arriba a la izquierda)."""
    lienzo = Image.new("RGBA", (ancho, alto), (0, 0, 0, 0))
    lienzo.alpha_composite(img)
    return np.asarray(lienzo.getchannel("A"), dtype=np.float32) / 255.0


def registrar(ref, img, corte):
    """Escala f y posición (dx, dy) de la esquina de img, en el marco de ref, que mejor
    superponen la parte de arriba (filas < corte de ref). Media resolución por rapidez."""
    r, P = 0.5, 24  # P: desplazamiento máximo (px a media resolución)
    ref_p = ref.resize((int(ref.width * r), int(ref.height * r)))
    A = _alfa(ref_p, ref_p.width, ref_p.height)[: int(corte * r)]
    mejor = (1e9, 1.0, 0.0, 0.0)
    for f in np.arange(0.92, 1.081, 0.02):
        im = img.resize((max(1, int(img.width * f * r)), max(1, int(img.height * f * r))))
        lienzo = np.zeros((A.shape[0] + 2 * P, A.shape[1] + 2 * P), np.float32)
        B = _alfa(im, im.width, im.height)
        for dy in range(-P, P + 1, 2):
            for dx in range(-P, P + 1, 2):
                lienzo[:] = 0
                # Pega B con su esquina en (P+dx, P+dy) del lienzo y compara con A en (P, P).
                y0, x0 = P + dy, P + dx
                hh = min(B.shape[0], lienzo.shape[0] - y0)
                ww = min(B.shape[1], lienzo.shape[1] - x0)
                lienzo[y0:y0 + hh, x0:x0 + ww] = B[:hh, :ww]
                err = float(np.abs(A - lienzo[P:P + A.shape[0], P:P + A.shape[1]]).mean())
                if err < mejor[0]:
                    mejor = (err, float(f), dx / r, dy / r)
    return mejor[1:]


def main():
    pj = sys.argv[1] if len(sys.argv) > 1 else "brasa"
    tipo = sys.argv[2] if len(sys.argv) > 2 else "caminar"
    carpeta = "v0.7.0" if tipo == "caminar" else "v0.7.3"
    hoja = sin_verde(Image.open(os.path.join(RAIZ, f"docs/arte/{carpeta}/originales/{pj}-{tipo}.png")))
    w, h = hoja.width // COLS, hoja.height // FILAS
    cuadros = []
    for fila in range(FILAS):
        for col in range(COLS):
            celda = hoja.crop((col * w, fila * h, (col + 1) * w, (fila + 1) * h))
            cuadros.append(celda.crop(caja(celda)))
    ref = cuadros[0]
    corte = int(ref.height * (0.55 if tipo == "caminar" else 1.0))
    # Posición (x, y) de la esquina de cada fotograma en el marco del primero, y su escala.
    colocados = [(ref, 0.0, 0.0)]
    for c in cuadros[1:]:
        f, dx, dy = registrar(ref, c, corte)
        c2 = c.resize((round(c.width * f), round(c.height * f)), Image.LANCZOS)
        colocados.append((c2, dx, dy))
        print("  registro f=%.2f dx=%.0f dy=%.0f" % (f, dx, dy))
    # Caja común de todos los fotogramas en el marco de la referencia.
    x0 = min(x for _, x, _ in colocados)
    y0 = min(y for _, _, y in colocados)
    x1 = max(x + c.width for c, x, _ in colocados)
    y1 = max(y + c.height for c, _, y in colocados)
    escala = (ALTO_CELDA - 2 * MARGEN) / (y1 - y0)
    # Centro horizontal: el de la parte de arriba de la referencia (como el rig de pie).
    a0, _, a1, _ = caja(ref.crop((0, 0, ref.width, corte)))
    cx = (a0 + a1) / 2
    ancho = int(max(cx - x0, x1 - cx) * 2 * escala + 2 * MARGEN + 1)
    tira = Image.new("RGBA", (ancho * len(colocados), ALTO_CELDA), (0, 0, 0, 0))
    for i, (c, x, y) in enumerate(colocados):
        c = c.resize((max(1, round(c.width * escala)), max(1, round(c.height * escala))), Image.LANCZOS)
        px = int(i * ancho + ancho / 2 + (x - cx) * escala)
        py = int(ALTO_CELDA - MARGEN - (y1 - y) * escala)
        tira.alpha_composite(c, (px, py))
    destino = os.path.join(RAIZ, f"game/assets/campeones/{pj}/{tipo}.png")
    tira.save(destino)
    print(destino, tira.size, "celda", ancho, "x", ALTO_CELDA)


if __name__ == "__main__":
    main()
