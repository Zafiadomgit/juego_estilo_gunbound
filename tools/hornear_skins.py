#!/usr/bin/env python3
"""Hornea las texturas de los aspectos (skins) de los campeones.

Lee game/data/skins.json y, para cada aspecto que no sea el original, recolorea las
capas de game/assets/campeones/<pj>/*.png y las guarda en
game/assets/campeones/<pj>/skins/<aspecto>/<capa>.png con el mismo nombre y tamaño,
así el rig (data/rig_campeones.json) sirve igual para todos los aspectos.

El recoloreo es un cambio de tono por rangos: cada píxel cuyo tono cae en el rango
de una regla se lleva al tono destino conservando la mitad de su variación (para
que no quede plano), y la transición en los bordes del rango es suave para que no
salgan cortes. Los grises y los tonos poco saturados (contornos, sombras, metal)
no se tocan.

Uso: python3 tools/hornear_skins.py   (desde la raíz del repositorio)
Después abre el editor una vez (godot --headless --editor --quit) para importar.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
JUEGO = os.path.join(RAIZ, "game")


def rgb_a_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = m & (mx == r)
    gg = m & (mx == g) & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g[rr] - b[rr]) / d[rr]) % 6
    h[gg] = (b[gg] - r[gg]) / d[gg] + 2
    h[bb] = (r[bb] - g[bb]) / d[bb] + 4
    h = h * 60.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def hsv_a_rgb(h, s, v):
    h = (h % 360) / 60.0
    i = np.floor(h).astype(int) % 6
    f = h - np.floor(h)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    sel = [i == k for k in range(6)]
    r = np.select(sel, [v, q, p, p, t, v])
    g = np.select(sel, [t, v, v, q, p, p])
    b = np.select(sel, [p, p, t, v, v, q])
    return np.stack([r, g, b], -1)


def distancia_tono(a, b):
    """Diferencia con signo a - b en grados, en (-180, 180]."""
    return (a - b + 180.0) % 360.0 - 180.0


def aplicar(img, reglas):
    datos = np.asarray(img.convert("RGBA")).astype(np.float64) / 255.0
    rgb = datos[..., :3]
    h, s, v = rgb_a_hsv(rgb)
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    peso_total = np.zeros_like(h)
    for regla in reglas:
        h0, h1 = regla["de"]
        ancho = (h1 - h0) % 360.0
        centro = (h0 + ancho / 2.0) % 360.0
        rel = distancia_tono(h, centro)
        # Peso 1 dentro del rango y caída suave de 12° fuera de él.
        fuera = np.abs(rel) - ancho / 2.0
        peso = np.clip(1.0 - fuera / 12.0, 0.0, 1.0)
        # Y caída suave por saturación (los grises no cambian).
        sat_min = float(regla.get("sat_min", 0.2))
        peso *= np.clip((s - sat_min * 0.6) / (sat_min * 0.4 + 1e-6), 0.0, 1.0)
        # Opcional: solo los tonos con brillo suficiente (la lava, no la madera).
        val_min = float(regla.get("val_min", 0.0))
        if val_min > 0.0:
            peso *= np.clip((v - val_min * 0.8) / (val_min * 0.2), 0.0, 1.0)
        peso *= (1.0 - peso_total)
        destino = float(regla["a"]) + rel * 0.5
        nh = np.where(peso > 0, (nh + distancia_tono(destino, nh) * peso) % 360.0, nh)
        ns = ns * (1 - peso) + np.clip(s * float(regla.get("sat", 1.0)), 0, 1) * peso
        nv = nv * (1 - peso) + np.clip(v * float(regla.get("val", 1.0)), 0, 1) * peso
        peso_total += peso
    salida = datos.copy()
    salida[..., :3] = hsv_a_rgb(nh, ns, nv)
    return Image.fromarray((np.clip(salida, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def main():
    with open(os.path.join(JUEGO, "data", "skins.json"), encoding="utf-8") as f:
        skins = json.load(f)["campeones"]
    for pj, lista in skins.items():
        carpeta = os.path.join(JUEGO, "assets", "campeones", pj)
        capas = sorted(n for n in os.listdir(carpeta) if n.endswith(".png"))
        for aspecto in lista:
            if aspecto["id"] == "original":
                continue
            destino = os.path.join(carpeta, "skins", aspecto["id"])
            os.makedirs(destino, exist_ok=True)
            respetar = set(aspecto.get("respetar", []))
            for capa in capas:
                img = Image.open(os.path.join(carpeta, capa))
                if capa[:-4] not in respetar:
                    img = aplicar(img, aspecto["reglas"])
                img.save(os.path.join(destino, capa), optimize=True)
            print(f"{pj}/{aspecto['id']}: {len(capas)} capas")
    return 0


if __name__ == "__main__":
    sys.exit(main())
