#!/usr/bin/env python3
"""Recorta a los 5 campeones pintados en capas para montarlos en Godot.

Entrada: las poses de reposo del rediseño (docs/arte/rediseno/poses/<pj>/1-reposo.png).
Salida:  game/assets/campeones/<pj>/<capa>.png y game/data/rig_campeones.json.

Cada campeón se parte en: cuerpo (lo que queda), arma (gira con el ángulo de tiro),
cabeza (cabecea) y piezas móviles (estandartes, pañuelos, alas, pinzas). Las capas se
definen aquí con polígonos en píxeles de la imagen original; una capa puede llevar
además un filtro de color ("matiz") para quedarse solo con la tela coral, por ejemplo,
y no arrastrar lo que hay detrás.

El hueco que deja una capa en el cuerpo se rellena propagando los colores del borde
(solo donde el cuerpo "cerraría" la forma), un poco oscurecido, para que al girar el
arma no se vea el cielo a través del personaje.

Correcciones de montaje pedidas por arte (sin generar imágenes nuevas):
  * Brasa: el mortero se acorta un 15 % a lo largo del cañón y se quita el humo pegado.
  * Coral: la caracola-mortero es una capa aparte, así que al apuntar gira y la pose
    de apuntar ya no es igual al reposo.
  * Los efectos de disparo no se usan: las poses 3-disparo y 4-golpe traen chispas y
    estallidos pegados; el juego los dibuja aparte (render/efectos.gd).

Uso: python3 tools/recortar_campeones.py [--vista DIR]   (--vista guarda previsualizaciones)
"""
import json
from collections import deque
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSES = os.path.join(RAIZ, "docs", "arte", "rediseno", "poses")
SALIDA_IMG = os.path.join(RAIZ, "game", "assets", "campeones")
SALIDA_JSON = os.path.join(RAIZ, "game", "data", "rig_campeones.json")

# Las texturas se exportan a 3 veces el tamaño en combate: nítidas en los menús, donde
# se ven más grandes, y con mipmaps para el combate.
RESOLUCION = 3.0

# Matiz (0..1) de la tela coral de los estandartes y pañuelos.
CORAL = (0.95, 0.06)

CAMPEONES = {
    "brasa": {
        "alto": 84.0,  # alto en combate (px de juego) de la imagen completa
        "pies": [262, 560],
        "humo": [[80, 0], [330, 0], [330, 70], [300, 88], [262, 104], [250, 118], [230, 128], [205, 132], [175, 134], [110, 128], [80, 70]],
        "capas": [
            {"nombre": "cuerpo"},
            {"nombre": "estandarte", "tipo": "pieza", "matiz": CORAL,
             "poligono": [[112, 196], [212, 196], [212, 250], [190, 342], [150, 330], [112, 306]],
             "pivote": [160, 204], "oscila": 3.0, "ritmo": 1.7},
            {"nombre": "arma", "tipo": "arma",
             "poligono": [[96, 192], [96, 160], [122, 136], [190, 124], [240, 104], [292, 86], [334, 76],
                          [364, 94], [372, 140], [364, 196], [342, 214], [300, 222], [260, 218], [214, 210],
                          [150, 204]],
             "pivote": [236, 186], "boca": [350, 140], "angulo": 14.0, "factor": 0.75,
             "rango": [-10.0, 48.0], "largo": 0.85},
            {"nombre": "cabeza", "tipo": "cabeza",
             "poligono": [[350, 262], [400, 250], [452, 258], [472, 300], [466, 348], [420, 358], [370, 354],
                          [346, 322]],
             "pivote": [392, 340]},
        ],
    },
    "cirro": {
        "alto": 90.0,
        "pies": [290, 600],
        "capas": [
            # Detrás del cuerpo: la vela (sin el pañuelo, que va delante) y la cola.
            {"nombre": "vela", "tipo": "pieza", "recorte": 10,
             "poligono": [[96, 0], [322, 0], [318, 198], [296, 200], [234, 208], [196, 248], [160, 300],
                          [150, 330], [96, 330]],
             "pivote": [206, 322], "oscila": 1.6, "ritmo": 1.3},
            {"nombre": "cola", "tipo": "pieza", "recorte": 11,
             "poligono": [[0, 396], [60, 368], [128, 378], [140, 420], [140, 540], [112, 572], [40, 568],
                          [0, 522]],
             "pivote": [140, 470], "oscila": 4.0, "ritmo": 2.2},
            {"nombre": "cuerpo"},
            {"nombre": "panuelo", "tipo": "pieza", "matiz": CORAL,
             "poligono": [[0, 232], [70, 218], [140, 234], [215, 280], [222, 334], [160, 352], [96, 336],
                          [30, 304], [0, 284]],
             "pivote": [214, 308], "oscila": 6.0, "ritmo": 3.1},
            {"nombre": "cabeza", "tipo": "cabeza",
             "poligono": [[200, 250], [236, 212], [300, 202], [334, 222], [388, 266], [392, 322], [372, 362],
                          [320, 372], [262, 368], [214, 340]],
             "pivote": [292, 366]},
            {"nombre": "arma", "tipo": "arma",
             "poligono": [[292, 404], [330, 394], [420, 402], [470, 416], [505, 432], [505, 492], [470, 502],
                          [440, 524], [418, 500], [380, 474], [330, 462], [296, 446]],
             "pivote": [334, 432], "boca": [496, 462], "angulo": -16.0, "factor": 0.8,
             "rango": [-20.0, 62.0]},
        ],
    },
    "raiz": {
        "alto": 66.0,
        "pies": [250, 408],
        "capas": [
            {"nombre": "cuerpo"},
            {"nombre": "arbol", "tipo": "pieza",
             "poligono": [[92, 14], [140, 0], [232, 0], [264, 30], [264, 70], [232, 98], [188, 104],
                          [150, 100], [110, 94], [90, 60]],
             "pivote": [172, 112], "oscila": 2.0, "ritmo": 1.1},
            {"nombre": "estandarte", "tipo": "pieza", "matiz": CORAL,
             "poligono": [[98, 112], [172, 112], [172, 240], [98, 240]],
             "pivote": [134, 120], "oscila": 3.0, "ritmo": 1.6},
            {"nombre": "arma", "tipo": "arma",
             "poligono": [[212, 88], [256, 82], [300, 90], [410, 88], [442, 98], [476, 112], [442, 128],
                          [410, 142], [330, 150], [300, 170], [260, 178], [226, 160], [210, 126]],
             "pivote": [252, 126], "boca": [468, 112], "angulo": 2.0, "factor": 0.55,
             "rango": [-4.0, 40.0]},
            {"nombre": "cabeza", "tipo": "cabeza",
             "poligono": [[372, 228], [410, 212], [456, 212], [485, 242], [485, 302], [460, 328], [420, 334],
                          [388, 322], [366, 292]],
             "pivote": [384, 288]},
        ],
    },
    "lumen": {
        "alto": 86.0,
        "pies": [250, 680],
        "flota": True,
        "capas": [
            {"nombre": "ala_trasera", "tipo": "ala",
             "poligono": [[358, 120], [398, 56], [434, 64], [440, 150], [408, 250], [372, 318], [346, 352],
                          [352, 300], [358, 230]],
             "pivote": [352, 340], "oscila": 4.0, "ritmo": 9.0},
            {"nombre": "cuerpo"},
            {"nombre": "patas", "tipo": "pieza",
             "poligono": [[176, 566], [262, 560], [300, 596], [296, 690], [170, 690]],
             "pivote": [236, 572], "oscila": 4.0, "ritmo": 2.4},
            {"nombre": "lazos", "tipo": "pieza", "matiz": CORAL,
             "poligono": [[0, 276], [120, 270], [210, 320], [215, 380], [140, 420], [80, 470], [0, 380]],
             "pivote": [206, 350], "oscila": 5.0, "ritmo": 2.6},
            {"nombre": "ala", "tipo": "ala",
             "poligono": [[72, 0], [124, 0], [194, 100], [244, 230], [254, 330], [240, 392], [204, 384],
                          [160, 300], [100, 170], [72, 60]],
             "pivote": [226, 380], "oscila": 4.0, "ritmo": 9.0},
            {"nombre": "cabeza", "tipo": "cabeza",
             "poligono": [[292, 392], [330, 364], [392, 368], [432, 418], [438, 480], [410, 512], [350, 518],
                          [306, 482]],
             "pivote": [340, 470]},
            {"nombre": "arma", "tipo": "arma",
             "poligono": [[296, 500], [350, 502], [400, 516], [442, 526], [472, 556], [470, 618], [438, 624],
                          [408, 592], [360, 588], [318, 572], [296, 540]],
             "pivote": [322, 540], "boca": [456, 574], "angulo": -15.0, "factor": 0.6,
             "rango": [-18.0, 34.0]},
        ],
        # Luz interior del farol (se dibuja por encima, latiendo).
        "luz": [168, 478, 96],
    },
    "coral": {
        "alto": 76.0,
        "pies": [262, 500],
        "capas": [
            {"nombre": "arma", "tipo": "arma",
             "poligono": [[196, 72], [250, 32], [298, 0], [346, 0], [412, 34], [422, 82], [408, 130],
                          [388, 176], [392, 216], [372, 246], [332, 262], [290, 262], [250, 250], [214, 214],
                          [184, 170], [172, 128]],
             "pivote": [262, 236], "boca": [352, 62], "angulo": 52.0, "factor": 0.65,
             "rango": [-24.0, 22.0]},
            {"nombre": "cuerpo"},
            {"nombre": "cabeza", "tipo": "cabeza",
             "poligono": [[284, 266], [312, 254], [346, 260], [382, 264], [400, 288], [392, 322], [350, 336],
                          [300, 326]],
             "pivote": [340, 322]},
            {"nombre": "patas", "tipo": "pieza",
             "poligonos": [[[384, 348], [442, 338], [491, 378], [491, 510], [396, 510], [378, 420]],
                           [[0, 384], [70, 362], [140, 380], [150, 430], [130, 510], [0, 510]]],
             "pivote": [262, 380], "oscila": 1.2, "ritmo": 1.9},
            {"nombre": "pinza", "tipo": "pieza",
             "poligono": [[138, 330], [190, 298], [252, 298], [302, 330], [332, 370], [332, 412], [300, 446],
                          [250, 482], [204, 492], [162, 470], [138, 420]],
             "pivote": [292, 344], "oscila": 2.5, "ritmo": 1.3},
        ],
    },
}


def mascara_poligono(tam, poligono):
    m = Image.new("L", tam, 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in poligono], fill=255)
    return np.array(m) > 0


def mascara_matiz(rgba, rango):
    """Píxeles cuyo color cae en el rango de matiz (con saturación suficiente)."""
    rgb = rgba[..., :3].astype(np.float32) / 255.0
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    # Matiz con la fórmula clásica, vectorizada.
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
    lo, hi = rango
    en_rango = (h >= lo) | (h <= hi) if lo > hi else (h >= lo) & (h <= hi)
    return en_rango & (sat > 0.35) & (mx > 0.35)


def dilatar(m, n):
    img = Image.fromarray((m * 255).astype(np.uint8))
    return np.array(img.filter(ImageFilter.MaxFilter(n))) > 0


def erosionar(m, n):
    img = Image.fromarray((m * 255).astype(np.uint8))
    return np.array(img.filter(ImageFilter.MinFilter(n))) > 0


def rellenar(rgba, hueco, banda=40):
    """Pinta el cuerpo detrás de una pieza (el hueco que deja al recortarla).

    Solo dentro de la forma del cuerpo (cuerpo en 3 de las 4 direcciones) y en una
    franja junto a él. El color es una media borrosa del cuerpo vecino a dos escalas
    (detalle cerca del borde, tono general al fondo), apenas oscurecida, con algo de
    grano y vetas de la textura vecina para que no se lea como una mancha lisa.
    """
    cuerpo = rgba[..., 3] > 200
    izq = np.maximum.accumulate(cuerpo, axis=1)
    der = np.maximum.accumulate(cuerpo[:, ::-1], axis=1)[:, ::-1]
    arr = np.maximum.accumulate(cuerpo, axis=0)
    aba = np.maximum.accumulate(cuerpo[::-1], axis=0)[::-1]
    dentro = (izq.astype(int) + der + arr + aba) >= 3
    permitido = hueco & dentro & dilatar(cuerpo, banda * 2 + 1) & ~cuerpo
    alfa = Image.fromarray((cuerpo * 255).astype(np.uint8))

    def media(radio):
        a = np.array(alfa.filter(ImageFilter.GaussianBlur(radio)), np.float32) / 255.0
        canales = []
        for c in range(3):
            canal = Image.fromarray((rgba[..., c] * cuerpo).astype(np.uint8))
            suma = np.array(canal.filter(ImageFilter.GaussianBlur(radio)), np.float32)
            canales.append(suma / np.maximum(a, 1e-3))
        return np.stack(canales, -1), a

    fino, a_fino = media(6)
    grueso, _ = media(24)
    # Cerca del cuerpo manda el detalle; lejos, el tono general.
    peso = np.clip(a_fino * 3.0, 0.0, 1.0)[..., None]
    color = fino * peso + grueso * (1.0 - peso)
    # Grano: ruido suave con la misma intensidad que la textura de alrededor.
    rng = np.random.default_rng(7)
    ruido = rng.normal(0.0, 1.0, rgba.shape[:2]).astype(np.float32)
    ruido = np.array(Image.fromarray(((ruido * 40 + 128).clip(0, 255)).astype(np.uint8))
                     .filter(ImageFilter.GaussianBlur(1.2)), np.float32) - 128.0
    color = color * 0.86 + ruido[..., None] * 0.35
    out = rgba.copy()
    for c in range(3):
        out[..., c] = np.where(permitido, np.clip(color[..., c], 0, 255), rgba[..., c]).astype(np.uint8)
    out[..., 3] = np.where(permitido, 255, rgba[..., 3])
    return out


def islas(mascara):
    """Etiqueta las zonas conectadas (8 vecinos). Devuelve (etiquetas, tamaños)."""
    alto, ancho = mascara.shape
    etiquetas = np.zeros((alto, ancho), np.int32)
    tamanos = [0]
    planas = mascara.ravel()
    plana_et = etiquetas.ravel()
    for inicio in np.flatnonzero(planas):
        if plana_et[inicio]:
            continue
        n = len(tamanos)
        plana_et[inicio] = n
        cola = deque([inicio])
        total = 0
        while cola:
            i = cola.popleft()
            total += 1
            y, x = divmod(i, ancho)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < alto and 0 <= xx < ancho:
                        j = yy * ancho + xx
                        if planas[j] and not plana_et[j]:
                            plana_et[j] = n
                            cola.append(j)
        tamanos.append(total)
    return etiquetas, tamanos


def quitar_humo(rgba, poligono):
    """Borra el humo gris pegado sobre el mortero de Brasa (poco saturado y claro)."""
    zona = mascara_poligono((rgba.shape[1], rgba.shape[0]), poligono)
    rgb = rgba[..., :3].astype(np.float32)
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1)
    humo = zona & (sat < 0.22) & (mx > 60)
    humo = dilatar(humo, 3) & zona & (sat < 0.3)
    rgba = rgba.copy()
    rgba[humo, 3] = 0
    return rgba


def procesar(pj, cfg, vista):
    origen = Image.open(os.path.join(POSES, pj, "1-reposo.png")).convert("RGBA")
    arte = np.array(origen)
    if "humo" in cfg:
        arte = quitar_humo(arte, cfg["humo"])
    tam = (arte.shape[1], arte.shape[0])
    opaco = arte[..., 3] > 8
    # Escala de la textura exportada respecto a la imagen original.
    escala_juego = cfg["alto"] / float(arte.shape[0])
    escala_tex = escala_juego * RESOLUCION
    pies = [float(v) for v in cfg["pies"]]

    resto = arte.copy()
    quitado = np.zeros(opaco.shape, bool)
    tomado = np.zeros(opaco.shape, bool)
    capas_px = {}
    # Las capas antes de "cuerpo" van detrás: su hueco no se rellena. Se recortan en
    # el orden de "recorte" (por defecto el de dibujo): así el pañuelo de Cirro, que va
    # delante, se queda su tela antes de que la vela, que va detrás, coja el resto.
    indice_cuerpo = [c["nombre"] for c in cfg["capas"]].index("cuerpo")
    orden = sorted((c for c in cfg["capas"] if c["nombre"] != "cuerpo"),
                   key=lambda c: c.get("recorte", cfg["capas"].index(c)))
    for capa in orden:
        detras = cfg["capas"].index(capa) < indice_cuerpo
        m = np.zeros(opaco.shape, bool)
        for poligono in capa.get("poligonos", [capa.get("poligono")]):
            m |= mascara_poligono(tam, poligono)
        m &= opaco & ~tomado  # cada píxel va a una sola capa (gana la primera)
        if "matiz" in capa:
            # La tela por color, cerrando los huecos pequeños (dibujos y sombras de la
            # tela que no son coral).
            tela = erosionar(dilatar(mascara_matiz(arte, capa["matiz"]), 15), 11)
            m &= tela
        if capa.get("sin_matiz"):
            # Excluir la tela coral (la tiene otra capa, p. ej. el pañuelo sobre la vela).
            m &= ~dilatar(mascara_matiz(arte, CORAL), 5)
        # Retoque: el borde del corte se difumina (2-3 px) en vez de quedar duro. Solo
        # donde la capa corta al cuerpo; el contorno propio del dibujo no se toca.
        fuera = Image.fromarray(((m | ~opaco) * 255).astype(np.uint8))
        suave = np.array(fuera.filter(ImageFilter.GaussianBlur(2.2)), np.float32) / 255.0
        suave = np.clip((suave - 0.5) * 2.0, 0.0, 1.0)
        if "matiz" in capa:
            suave[:] = 1.0  # las telas ya tienen su propio contorno: no se difuminan
        img = np.zeros_like(arte)
        img[m] = arte[m]
        img[..., 3] = (img[..., 3] * np.where(m, suave, 0.0)).astype(np.uint8)
        capas_px[capa["nombre"]] = img
        tomado |= m
        # El cuerpo conserva lo que queda bajo el borde difuminado, para que no se
        # transparente: solo pierde lo que la capa cubre del todo.
        lleno = m & (suave > 0.97)
        if not detras:
            quitado |= lleno
        resto[lleno, 3] = 0
    # Restos sueltos: trocitos del cuerpo que el polígono no cogió y quedaron aislados.
    # Pasan a la capa cuyo polígono está más cerca, o se borran.
    etiquetas, tamanos = islas(resto[..., 3] > 40)
    mayor = max(tamanos[1:]) if len(tamanos) > 1 else 0
    cercanias = {n: dilatar(mascara_poligono(tam, c.get("poligono", (c.get("poligonos") or [[]])[0])), 51)
                 for n, c in ((c["nombre"], c) for c in cfg["capas"] if c["nombre"] != "cuerpo")}
    for k in range(1, len(tamanos)):
        if tamanos[k] >= mayor * 0.04:
            continue
        isla = etiquetas == k
        isla = dilatar(isla, 3) & (resto[..., 3] > 0)
        destino = None
        for nombre, cerca in cercanias.items():
            if (cerca & isla).any():
                destino = nombre
                break
        if destino:
            capas_px[destino][isla] = resto[isla]
        resto[isla, 3] = 0
    # Rellenar el hueco solo donde el cuerpo cierra la forma (no en el aire alrededor
    # del arma o de la pieza que sobresale).
    resto = rellenar(resto, quitado)
    capas_px["cuerpo"] = resto

    datos = {"escala": 1.0 / RESOLUCION, "capas": []}
    if cfg.get("flota"):
        datos["flota"] = True
    if "luz" in cfg:
        lx, ly, lr = cfg["luz"]
        datos["luz"] = [round((lx - pies[0]) * escala_tex, 2), round((ly - pies[1]) * escala_tex, 2),
                        round(lr * escala_tex, 2)]
    carpeta = os.path.join(SALIDA_IMG, pj)
    os.makedirs(carpeta, exist_ok=True)
    for capa in cfg["capas"]:
        nombre = capa["nombre"]
        img = Image.fromarray(capas_px[nombre])
        caja = img.getbbox()
        img = img.crop(caja)
        x0, y0 = caja[0], caja[1]
        largo = capa.get("largo", 1.0)
        if largo != 1.0:
            # Acortar a lo largo del cañón: se escala en x respecto al pivote.
            px = capa["pivote"][0]
            nuevo_ancho = max(1, int(round(img.width * largo)))
            img = img.resize((nuevo_ancho, img.height), Image.LANCZOS)
            x0 = px + (x0 - px) * largo
        ancho = max(1, int(round(img.width * escala_tex)))
        alto = max(1, int(round(img.height * escala_tex)))
        img = img.resize((ancho, alto), Image.LANCZOS)
        img.save(os.path.join(carpeta, nombre + ".png"), optimize=True)
        entrada = {
            "nombre": nombre,
            "tipo": capa.get("tipo", "cuerpo"),
            "textura": "res://assets/campeones/%s/%s.png" % (pj, nombre),
            # Esquina superior izquierda, relativa a los pies, en px de textura.
            "pos": [round((x0 - pies[0]) * escala_tex, 2), round((y0 - pies[1]) * escala_tex, 2)],
        }
        if "pivote" in capa:
            entrada["pivote"] = [round((capa["pivote"][0] - pies[0]) * escala_tex, 2),
                                 round((capa["pivote"][1] - pies[1]) * escala_tex, 2)]
        for clave in ("angulo", "factor", "rango", "oscila", "ritmo"):
            if clave in capa:
                entrada[clave] = capa[clave]
        if "boca" in capa:
            bx, by = capa["boca"]
            px, py = capa["pivote"]
            bx = px + (bx - px) * largo
            entrada["boca"] = [round((bx - pies[0]) * escala_tex, 2), round((by - pies[1]) * escala_tex, 2)]
        datos["capas"].append(entrada)

    if vista:
        # Previsualización: cada capa teñida de un color sobre el cuerpo.
        fondo = Image.new("RGBA", tam, (150, 190, 205, 255))
        fondo.alpha_composite(Image.fromarray(capas_px["cuerpo"]))
        colores = [(255, 0, 0), (0, 200, 0), (0, 80, 255), (255, 200, 0), (200, 0, 255)]
        d = ImageDraw.Draw(fondo)
        i = 0
        for capa in cfg["capas"]:
            if capa["nombre"] == "cuerpo":
                continue
            for pol in capa.get("poligonos", [capa.get("poligono")]):
                d.polygon([tuple(p) for p in pol], outline=colores[i % 5] + (255,))
            d.ellipse([capa["pivote"][0] - 5, capa["pivote"][1] - 5, capa["pivote"][0] + 5,
                       capa["pivote"][1] + 5], fill=colores[i % 5] + (255,))
            i += 1
        fondo.convert("RGB").save(os.path.join(vista, pj + "_cuerpo.png"))
    return datos


def main():
    vista = None
    if "--vista" in sys.argv:
        vista = sys.argv[sys.argv.index("--vista") + 1]
        os.makedirs(vista, exist_ok=True)
    rig = {"_fuente": "docs/arte/rediseno/poses/<pj>/1-reposo.png, recortado con tools/recortar_campeones.py",
           "campeones": {}}
    for pj, cfg in CAMPEONES.items():
        rig["campeones"][pj] = procesar(pj, cfg, vista)
        print("ok", pj)
    with open(SALIDA_JSON, "w", encoding="utf-8") as f:
        json.dump(rig, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
