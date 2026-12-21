#!/usr/bin/env python3
"""Prepara para el juego el arte pintado con IA de v0.6.0.

Lee las imágenes originales de docs/arte/v0.6.0/originales/ (generadas con
ElevenLabs, ver ASSETS.md) y escribe en game/assets/:

  mapas/<bioma>/fondo.jpg     cielo e islas lejanas, 1920x1080
  mapas/<bioma>/roca.png      textura de roca del terreno, 512x512 y sin costuras
  decorado/<bioma>/NN.png     piezas sueltas del decorado, recortadas y a la mitad
  ui/iconos/<nombre>.png      iconos del HUD (128 px de lado como máximo)
  ui/hud/<nombre>.png         marcos del HUD (panel 9-slice, botones redondos, barra...)
  efectos/ulti/<nombre>.png   efectos pintados del remate de las ultis (v0.6.2), que
                              quedan sobre el rival alcanzado (384 px como máximo)

Las hojas de decorado e iconos vienen en rejilla (4x3 y 4x4), así que cada celda
es una pieza. El kit del HUD no: ahí se buscan las manchas opacas.

Uso: python3 tools/procesar_arte_ia.py   (desde la raíz del repositorio)
"""
import json
import os

import numpy as np
from PIL import Image, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIG = os.path.join(RAIZ, "docs", "arte", "v0.6.0", "originales")
ASSETS = os.path.join(RAIZ, "game", "assets")
BIOMAS = {"pradera": "pradera_flotante", "ceniza": "canon_ceniza", "cristal": "bosque_cristal"}

# Nombres de las piezas de cada hoja de decorado, por orden de la rejilla, y si se
# mecen con el viento ("planta") o no ("fija").
DECORADO = {
    "pradera": [("arbol", "planta"), ("arbolito", "planta"), ("pino", "planta"), ("arbusto", "planta"),
                ("hierba", "planta"), ("flores", "planta"), ("roca_musgo", "fija"), ("rocas", "fija"),
                ("ruina", "fija"), ("estandarte", "planta"), ("setas", "fija"), ("tronco", "fija")],
    "ceniza": [("columnas", "fija"), ("columna", "fija"), ("arbol_seco", "fija"), ("matorral_seco", "planta"),
               ("brasero", "fuego"), ("cuenco_fuego", "fuego"), ("roca_lava", "fija"), ("rocas", "fija"),
               ("costillas", "fija"), ("craneo", "fija"), ("fumarola", "humo"), ("obsidiana", "fija")],
    "cristal": [("cristales", "brillo"), ("cristal_lila", "brillo"), ("aguja", "brillo"), ("seta", "brillo"),
                ("setas", "brillo"), ("farol", "luz"), ("roca_cristal", "brillo"), ("rocas", "fija"),
                ("arbol_cristal", "planta"), ("helecho", "planta"), ("arco", "fija"), ("flor", "flota")],
}
# Hoja de efectos de las ultis (v0.6.2, rejilla 3x2), por orden.
EFECTOS_ULTI = ["remolino", "meteoro", "brasas", "estrella", "perlas", "raices"]
ICONOS = ["curacion", "doble", "escudo", "lluvia", "rafaga", "muro", "destello", "racimo",
          "ulti", "disparo", "pausa", "izquierda", "arriba", "disparar", "viento", "reloj"]
# Kit del HUD: manchas opacas ordenadas por filas (arriba a abajo, izquierda a derecha).
HUD = ["panel_ancho", "panel", "boton", "boton_coral", "boton_ulti", "barra", "pastilla", "insignia"]


def recortar_alfa(img, margen=4):
    caja = img.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox()
    if not caja:
        return None
    x0, y0, x1, y1 = caja
    return img.crop((max(x0 - margen, 0), max(y0 - margen, 0),
                     min(x1 + margen, img.width), min(y1 + margen, img.height)))


def limitar(img, lado):
    escala = min(1.0, lado / max(img.size))
    if escala < 1.0:
        img = img.resize((round(img.width * escala), round(img.height * escala)), Image.LANCZOS)
    return img


def rejilla(img, cols, filas):
    w, h = img.width // cols, img.height // filas
    for f in range(filas):
        for c in range(cols):
            yield img.crop((c * w, f * h, (c + 1) * w, (f + 1) * h))


def piezas_en_rejilla(img, cols, filas, paso=4):
    """Separa una hoja en piezas: busca las manchas opacas (componentes conexos) y
    asigna cada una a la celda de la rejilla donde cae su centro. Así una pieza que
    se sale un poco de su celda no se corta, y no se cuela un trozo de la vecina."""
    alfa = np.asarray(img.getchannel("A"))
    pequena = np.asarray(img.getchannel("A").resize((img.width // paso, img.height // paso))) > 20
    pequena = np.asarray(Image.fromarray(pequena.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
    etiquetas = np.full(pequena.shape, -1, dtype=np.int32)
    celda_de = []
    for y0 in range(pequena.shape[0]):
        for x0 in range(pequena.shape[1]):
            if not pequena[y0, x0] or etiquetas[y0, x0] >= 0:
                continue
            n = len(celda_de)
            pila = [(y0, x0)]
            etiquetas[y0, x0] = n
            ys, xs = [], []
            while pila:
                y, x = pila.pop()
                ys.append(y)
                xs.append(x)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < pequena.shape[0] and 0 <= nx < pequena.shape[1] \
                            and pequena[ny, nx] and etiquetas[ny, nx] < 0:
                        etiquetas[ny, nx] = n
                        pila.append((ny, nx))
            cy = np.mean(ys) * paso
            cx = np.mean(xs) * paso
            celda_de.append(int(cy // (img.height / filas)) * cols + int(cx // (img.width / cols)))
    grande = np.asarray(Image.fromarray(etiquetas.astype(np.int32)).resize(img.size, Image.NEAREST))
    datos = np.asarray(img).copy()
    for celda in range(cols * filas):
        miembros = [i for i, c in enumerate(celda_de) if c == celda]
        mascara = np.isin(grande, miembros) & (alfa > 0)
        pieza = datos.copy()
        pieza[..., 3] = np.where(mascara, pieza[..., 3], 0)
        yield recortar_alfa(Image.fromarray(pieza, "RGBA"))


def sin_costuras(img):
    """Funde los bordes con una copia desplazada media baldosa, para que repita."""
    a = np.asarray(img.convert("RGB")).astype(np.float64)
    h, w = a.shape[:2]
    b = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    # Peso de la copia desplazada: 1 en los bordes de la original, 0 en el centro.
    y = np.abs(np.linspace(-1, 1, h))[:, None]
    x = np.abs(np.linspace(-1, 1, w))[None, :]
    peso = np.clip((np.maximum(x, y) - 0.6) / 0.4, 0, 1)[..., None]
    return Image.fromarray((a * (1 - peso) + b * peso).astype(np.uint8))


def manchas(img, paso=8):
    """Cajas de las zonas opacas, por componentes conexos sobre una versión reducida."""
    m = np.asarray(img.getchannel("A").resize((img.width // paso, img.height // paso))) > 20
    m = np.asarray(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
    visto = np.zeros_like(m)
    cajas = []
    for y0 in range(m.shape[0]):
        for x0 in range(m.shape[1]):
            if not m[y0, x0] or visto[y0, x0]:
                continue
            pila = [(y0, x0)]
            visto[y0, x0] = True
            ys, xs = [], []
            while pila:
                y, x = pila.pop()
                ys.append(y)
                xs.append(x)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < m.shape[0] and 0 <= nx < m.shape[1] and m[ny, nx] and not visto[ny, nx]:
                        visto[ny, nx] = True
                        pila.append((ny, nx))
            if len(ys) > 30:
                cajas.append((min(xs) * paso, min(ys) * paso, (max(xs) + 1) * paso, (max(ys) + 1) * paso))
    # Por filas: agrupa por el centro vertical y ordena de izquierda a derecha.
    cajas.sort(key=lambda c: ((c[1] + c[3]) // 2 // (img.height // 4), c[0]))
    return cajas


def main():
    os.makedirs(os.path.join(ASSETS, "ui", "iconos"), exist_ok=True)
    os.makedirs(os.path.join(ASSETS, "ui", "hud"), exist_ok=True)
    indice = {"decorado": {}}
    for corto, mapa in BIOMAS.items():
        carpeta = os.path.join(ASSETS, "mapas", corto)
        os.makedirs(carpeta, exist_ok=True)
        fondo = Image.open(os.path.join(ORIG, f"fondo-{corto}.jpg")).convert("RGB")
        fondo.resize((1920, 1080), Image.LANCZOS).save(os.path.join(carpeta, "fondo.jpg"), quality=88)
        roca = Image.open(os.path.join(ORIG, f"roca-{corto}.jpg")).resize((512, 512), Image.LANCZOS)
        sin_costuras(roca).save(os.path.join(carpeta, "roca.png"), optimize=True)
        hoja = Image.open(os.path.join(ORIG, f"deco-{corto}.webp")).convert("RGBA")
        deco = os.path.join(ASSETS, "decorado", corto)
        os.makedirs(deco, exist_ok=True)
        lista = []
        for i, pieza in enumerate(piezas_en_rejilla(hoja, 4, 3)):
            nombre, tipo = DECORADO[corto][i]
            # Misma escala para todas, para conservar sus tamaños relativos.
            pieza = pieza.resize((round(pieza.width * 0.5), round(pieza.height * 0.5)), Image.LANCZOS)
            archivo = f"{i + 1:02d}-{nombre}.png"
            pieza.save(os.path.join(deco, archivo), optimize=True)
            lista.append({"textura": f"res://assets/decorado/{corto}/{archivo}", "tipo": tipo,
                          "tam": [pieza.width, pieza.height]})
        indice["decorado"][mapa] = lista
    hoja = Image.open(os.path.join(ORIG, "iconos.webp")).convert("RGBA")
    for nombre, pieza in zip(ICONOS, piezas_en_rejilla(hoja, 4, 4)):
        limitar(pieza, 128).save(os.path.join(ASSETS, "ui", "iconos", nombre + ".png"), optimize=True)
    efectos = Image.open(os.path.join(RAIZ, "docs", "arte", "v0.6.2", "originales", "efectos-ulti.webp")).convert("RGBA")
    os.makedirs(os.path.join(ASSETS, "efectos", "ulti"), exist_ok=True)
    for nombre, pieza in zip(EFECTOS_ULTI, piezas_en_rejilla(efectos, 3, 2)):
        limitar(pieza, 384).save(os.path.join(ASSETS, "efectos", "ulti", nombre + ".png"), optimize=True)
    kit = Image.open(os.path.join(ORIG, "hud-kit.webp")).convert("RGBA")
    cajas = manchas(kit)
    assert len(cajas) == len(HUD), f"el kit del HUD tiene {len(cajas)} piezas, se esperaban {len(HUD)}"
    for nombre, caja in zip(HUD, cajas):
        pieza = recortar_alfa(kit.crop(caja), 2)
        # Tamaños pensados para el móvil: los marcos se estiran en 9 partes (panel_9 a
        # un cuarto, para que el marco quede fino) y los botones redondos a 192 px.
        if nombre == "panel":
            pieza.resize((76, round(76 * pieza.height / pieza.width)), Image.LANCZOS) \
                .save(os.path.join(ASSETS, "ui", "hud", "panel_9.png"), optimize=True)
            continue
        lado = 192 if nombre.startswith("boton") or nombre == "insignia" else 512
        limitar(pieza, lado).save(os.path.join(ASSETS, "ui", "hud", nombre + ".png"), optimize=True)
    with open(os.path.join(RAIZ, "game", "data", "arte_mapas.json"), "w", encoding="utf-8") as f:
        json.dump(indice, f, ensure_ascii=False, indent=1)
    print("listo")


if __name__ == "__main__":
    main()
