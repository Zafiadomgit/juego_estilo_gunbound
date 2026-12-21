#!/usr/bin/env python3
"""Genera las piezas de interfaz en píxel-art "pergamino" (v0.7.3).

Todo se dibuja aquí píxel a píxel (formas y matrices escritas a mano), sin IA ni
recursos de terceros. Cada pieza se pinta a tamaño 1x y se amplía x3 con vecino más
cercano, así en el juego un píxel del dibujo son 3 px de pantalla.

Salida: game/assets/ui/pixel/*.png

Uso:  python3 tools/generar_ui_pixel.py
"""
from __future__ import annotations

import math
import os

from PIL import Image

ESCALA = 3
SALIDA = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "ui", "pixel")

# --- Paleta -------------------------------------------------------------------------
TINTA = (43, 29, 26, 255)
MADERA_O = (58, 40, 40, 255)
MADERA = (86, 60, 57, 255)
MADERA_C = (118, 86, 78, 255)
PERG_C = (252, 243, 224, 255)
PERG = (243, 224, 190, 255)
PERG_S = (226, 201, 160, 255)
PERG_O = (196, 164, 118, 255)
LACRE_O = (94, 18, 23, 255)
LACRE = (142, 31, 36, 255)
LACRE_C = (186, 52, 58, 255)
LACRE_B = (226, 104, 100, 255)
LATON_O = (122, 88, 40, 255)
LATON = (196, 150, 72, 255)
LATON_C = (240, 207, 133, 255)
PISTA = (42, 28, 28, 255)
PISTA_O = (28, 18, 18, 255)
NADA = (0, 0, 0, 0)
SOMBRA = (20, 12, 10, 110)

# Caras de los botones: (luz, base, sombra).
CARAS = {
	"crema": (PERG_C, PERG, PERG_S),
	"rojo": (LACRE_B, LACRE_C, LACRE),
	"verde": ((178, 206, 112, 255), (128, 164, 72, 255), (92, 122, 51, 255)),
	"azul": ((156, 195, 230, 255), (94, 147, 201, 255), (63, 110, 159, 255)),
	"violeta": ((190, 160, 248, 255), (138, 92, 240, 255), (98, 64, 184, 255)),
	"oro": ((255, 226, 150, 255), (232, 178, 76, 255), (178, 124, 44, 255)),
	"apagado": ((214, 205, 190, 255), (184, 174, 158, 255), (150, 140, 126, 255)),
	"oscuro": (MADERA_C, MADERA, MADERA_O),
}


def nueva(w: int, h: int) -> Image.Image:
	return Image.new("RGBA", (w, h), NADA)


def rect(im: Image.Image, x: int, y: int, w: int, h: int, c) -> None:
	for j in range(y, y + h):
		for i in range(x, x + w):
			if 0 <= i < im.width and 0 <= j < im.height:
				im.putpixel((i, j), c)


def rect_cortado(im, x, y, w, h, c, corte=1) -> None:
	"""Rectángulo con las esquinas recortadas en escalera (`corte` píxeles)."""
	for j in range(h):
		for i in range(w):
			dx = min(i, w - 1 - i)
			dy = min(j, h - 1 - j)
			if dx + dy < corte:
				continue
			im.putpixel((x + i, y + j), c)


def guardar(im: Image.Image, nombre: str, escala: int = ESCALA) -> None:
	grande = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
	grande.save(os.path.join(SALIDA, nombre + ".png"))


def contorno(im: Image.Image, c=TINTA) -> Image.Image:
	"""Añade un contorno de 1 píxel alrededor de todo lo opaco (vecinos en cruz)."""
	out = nueva(im.width + 2, im.height + 2)
	out.paste(im, (1, 1))
	px = out.load()
	opaco = {(i, j) for j in range(out.height) for i in range(out.width) if px[i, j][3] > 0}
	for (i, j) in list(opaco):
		for (a, b) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			p = (i + a, j + b)
			if 0 <= p[0] < out.width and 0 <= p[1] < out.height and p not in opaco:
				px[p] = c
	return out


def de_matriz(filas: list[str], colores: dict) -> Image.Image:
	ancho = len(filas[0])
	for f in filas:
		assert len(f) == ancho, f"fila de {len(f)} en vez de {ancho}: {f!r}"
	im = nueva(ancho, len(filas))
	for j, f in enumerate(filas):
		for i, ch in enumerate(f):
			if ch != ".":
				im.putpixel((i, j), colores[ch])
	return im


# --- Marcos (nine-patch) ------------------------------------------------------------

def marco_madera(w=30, h=30) -> Image.Image:
	"""Panel: madera con bisel, filete de tinta y pergamino dentro (margen 10)."""
	im = nueva(w, h)
	rect_cortado(im, 0, 0, w, h, TINTA, 2)
	rect_cortado(im, 1, 1, w - 2, h - 2, MADERA, 2)
	# Bisel: luz arriba e izquierda, sombra abajo y derecha.
	rect(im, 3, 1, w - 6, 1, MADERA_C)
	rect(im, 1, 3, 1, h - 6, MADERA_C)
	rect(im, 3, h - 2, w - 6, 1, MADERA_O)
	rect(im, w - 2, 3, 1, h - 6, MADERA_O)
	rect(im, 4, 4, w - 8, h - 8, TINTA)
	rect(im, 5, 5, w - 10, h - 10, PERG)
	# Sombra que deja el marco sobre el papel.
	rect(im, 5, 5, w - 10, 1, PERG_O)
	rect(im, 5, 6, w - 10, 1, PERG_S)
	rect(im, 5, 5, 1, h - 10, PERG_S)
	# Manchas de papel viejo solo en las esquinas (no se estiran).
	for (i, j) in ((7, 8), (8, 7), (w - 8, h - 9), (w - 9, h - 8), (7, h - 8), (w - 8, 8)):
		im.putpixel((i, j), PERG_S)
	return im


def esquinas_laton(w=30, h=30) -> Image.Image:
	"""Cantoneras de metal en las cuatro esquinas, en grises (se tiñen en el juego)."""
	gris = {"k": (40, 40, 40, 255), "d": (150, 150, 150, 255), "m": (205, 205, 205, 255),
			"l": (255, 255, 255, 255), "r": (90, 90, 90, 255)}
	esquina = de_matriz([
		"kkkkkkkk",
		"klllllmk",
		"klrmmmdk",
		"klmdkkkk",
		"klmk....",
		"klmk....",
		"kmdk....",
		"kkkk....",
	], gris)
	im = nueva(w, h)
	im.alpha_composite(esquina, (0, 0))
	im.alpha_composite(esquina.transpose(Image.FLIP_LEFT_RIGHT), (w - 8, 0))
	im.alpha_composite(esquina.transpose(Image.FLIP_TOP_BOTTOM), (0, h - 8))
	im.alpha_composite(esquina.transpose(Image.ROTATE_180), (w - 8, h - 8))
	return im


def pergamino(w=20, h=20) -> Image.Image:
	"""Hoja de pergamino suelta (tarjetas, avisos): tinta, papel y canto oscuro (margen 6)."""
	im = nueva(w, h)
	rect_cortado(im, 0, 0, w, h, TINTA, 2)
	rect_cortado(im, 1, 1, w - 2, h - 2, PERG, 2)
	rect(im, 3, 1, w - 6, 1, PERG_C)
	rect(im, 1, 3, 1, h - 6, PERG_C)
	rect(im, 3, h - 2, w - 6, 1, PERG_O)
	rect(im, w - 2, 3, 1, h - 6, PERG_S)
	rect(im, 2, h - 3, 1, 1, PERG_S)
	rect(im, w - 3, h - 3, 1, 1, PERG_O)
	return im


def placa(cara: str, pulsado=False, w=24, h=17) -> Image.Image:
	"""Botón: placa de madera con remaches y cara de color. La última fila es la
	sombra; pulsado, la placa baja un píxel y la tapa (margen 8 lados, 7 arriba/abajo)."""
	luz, base, sombra = CARAS[cara]
	im = nueva(w, h)
	alto = h - 1
	y = 1 if pulsado else 0
	if not pulsado:
		rect_cortado(im, 0, 1, w, alto, SOMBRA, 2)
	rect_cortado(im, 0, y, w, alto, TINTA, 2)
	rect_cortado(im, 1, y + 1, w - 2, alto - 2, MADERA, 1)
	rect(im, 2, y + 1, w - 4, 1, MADERA_C)
	rect(im, 2, y + alto - 2, w - 4, 1, MADERA_O)
	rect(im, 3, y + 3, w - 6, alto - 6, TINTA)
	rect(im, 4, y + 4, w - 8, alto - 8, sombra if pulsado else base)
	if not pulsado:
		rect(im, 4, y + 4, w - 8, 1, luz)
		rect(im, 4, y + alto - 5, w - 8, 1, sombra)
	# Remaches de latón en las esquinas de la madera.
	for (i, j) in ((1, 1), (w - 3, 1), (1, alto - 3), (w - 3, alto - 3)):
		rect(im, i, y + j, 2, 2, LATON)
		im.putpixel((i, y + j), LATON_C)
		im.putpixel((i + 1, y + j + 1), LATON_O)
	return im


def ranura(w=16, h=16) -> Image.Image:
	"""Hueco hundido para un objeto (margen 6)."""
	im = nueva(w, h)
	rect_cortado(im, 0, 0, w, h, TINTA, 1)
	rect(im, 1, 1, w - 2, h - 2, MADERA)
	rect(im, 1, 1, w - 2, 1, MADERA_C)
	rect(im, 1, h - 2, w - 2, 1, MADERA_O)
	rect(im, 3, 3, w - 6, h - 6, TINTA)
	rect(im, 4, 4, w - 8, h - 8, PERG_S)
	rect(im, 4, 4, w - 8, 1, PERG_O)
	rect(im, 4, 5, 1, h - 9, PERG_O)
	for (i, j) in ((1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)):
		im.putpixel((i, j), LATON_C)
	return im


def barra_fina(w=10, h=6) -> Image.Image:
	"""Pista de barra pequeña (vida, combustible): tinta y fondo oscuro (margen 2)."""
	im = nueva(w, h)
	rect_cortado(im, 0, 0, w, h, TINTA, 1)
	rect(im, 1, 1, w - 2, h - 2, PISTA)
	rect(im, 1, 1, w - 2, 1, PISTA_O)
	return im


def barra_gruesa(w=20, h=12) -> Image.Image:
	"""Pista de la barra de potencia: marco de madera y fondo oscuro (margen 4)."""
	im = nueva(w, h)
	rect_cortado(im, 0, 0, w, h, TINTA, 1)
	rect(im, 1, 1, w - 2, h - 2, MADERA)
	rect(im, 1, 1, w - 2, 1, MADERA_C)
	rect(im, 1, h - 2, w - 2, 1, MADERA_O)
	rect(im, 2, 2, w - 4, h - 4, TINTA)
	rect(im, 3, 3, w - 6, h - 6, PISTA)
	rect(im, 3, 3, w - 6, 1, PISTA_O)
	return im


def cinta(w=56, h=16) -> Image.Image:
	"""Cinta de título con las puntas dobladas (margen 16 a los lados, no se estira en alto)."""
	im = nueva(w, h)
	# Puntas de atrás (más oscuras), con muesca.
	for lado in (0, 1):
		x0 = 0 if lado == 0 else w - 12
		rect(im, x0, 5, 12, 10, TINTA)
		rect(im, x0 + 1, 6, 10, 8, PERG_O)
		rect(im, x0 + 1, 6, 10, 1, PERG_S)
		# Muesca en forma de V hacia fuera.
		for k in range(4):
			xm = x0 + k if lado == 0 else x0 + 11 - k
			rect(im, xm, 6 + k, 1, 8 - 2 * k, NADA)
			im.putpixel((xm, 5 + k), TINTA)
			im.putpixel((xm, 14 - k), TINTA)
		# Pliegue (triángulo de sombra bajo la banda).
		xp = x0 + 8 if lado == 0 else x0
		rect(im, xp, 13, 4, 2, MADERA_O)
	# Banda principal.
	rect(im, 6, 0, w - 12, 14, TINTA)
	rect(im, 7, 1, w - 14, 12, PERG)
	rect(im, 7, 1, w - 14, 1, PERG_C)
	rect(im, 7, 2, w - 14, 1, PERG_C)
	rect(im, 7, 11, w - 14, 1, PERG_S)
	rect(im, 7, 12, w - 14, 1, PERG_O)
	# Sello de lacre centrado abajo no: va en el juego, encima.
	return im


# --- Botones redondos ---------------------------------------------------------------

def redondo(d: int, cara: str, tachas=True) -> Image.Image:
	"""Medallón: aro de madera con tachas de latón y cara de color, con sombra abajo."""
	luz, base, sombra = CARAS[cara]
	im = nueva(d, d + 1)
	c = (d - 1) / 2.0
	r = d / 2.0

	def capa(radio, color_fn, dy=0):
		for j in range(d):
			for i in range(d):
				dx, dyy = i - c, j - c
				dist = math.hypot(dx, dyy)
				if dist <= radio - 0.1:
					col = color_fn(dx, dyy, dist)
					if col is not None:
						im.putpixel((i, j + dy), col)

	capa(r, lambda *_: SOMBRA, 1)
	capa(r, lambda *_: TINTA)

	def aro(dx, dy, dist):
		k = (-dx - dy) / max(dist, 0.01)
		return MADERA_C if k > 0.55 else (MADERA_O if k < -0.55 else MADERA)

	capa(r - 1, aro)
	grosor = 3 if d >= 24 else 2
	capa(r - 1 - grosor, lambda *_: TINTA)

	def cara_fn(dx, dy, dist):
		rr = r - 2 - grosor
		k = (-dx - dy) / max(rr, 0.01)
		if dist > rr - 1.6 and k < -0.2:
			return sombra
		if k > 0.75 and dist > rr * 0.45:
			return luz
		return base

	capa(r - 2 - grosor, cara_fn)
	if tachas:
		# Cuatro tachas de latón sobre el aro (arriba, abajo, izquierda, derecha).
		medio = r - 1 - grosor / 2.0
		for (ux, uy) in ((0, -1), (0, 1), (-1, 0), (1, 0)):
			px = int(round(c + ux * medio - 0.5))
			py = int(round(c + uy * medio - 0.5))
			rect(im, px, py, 2, 2, LATON)
			im.putpixel((px, py), LATON_C)
			im.putpixel((px + 1, py + 1), LATON_O)
	return im


# --- Esfera del ángulo y del reloj --------------------------------------------------

def dial(w=38, h=22) -> Image.Image:
	"""Medio reloj de pergamino con marcas cada 30° (la aguja se dibuja en el juego)."""
	im = nueva(w, h)
	c = ((w - 1) / 2.0, h - 3.0)
	r = w / 2.0
	for j in range(h):
		for i in range(w):
			dist = math.hypot(i - c[0], j - c[1])
			if j > c[1] + 2:
				continue
			if dist <= r - 0.1:
				im.putpixel((i, j), TINTA)
			if dist <= r - 1.1 and j <= c[1] + 1:
				k = -(i - c[0]) / r - (j - c[1]) / r
				im.putpixel((i, j), MADERA_C if k > 0.7 else MADERA)
			if dist <= r - 3.1 and j <= c[1]:
				im.putpixel((i, j), TINTA)
			if dist <= r - 4.1 and j <= c[1] - 1:
				im.putpixel((i, j), PERG if dist < r - 5.5 else PERG_S)
	for k in range(7):
		a = math.pi + math.pi * k / 6.0
		for t in (r - 5.0, r - 6.0, r - 7.0 if k % 3 == 0 else None):
			if t is None:
				continue
			x = int(round(c[0] + math.cos(a) * t))
			y = int(round(c[1] + math.sin(a) * t))
			if y <= c[1] - 1:
				im.putpixel((x, y), MADERA_O)
	return im


# --- Iconos (dibujados a mano en matrices; el contorno de tinta se añade solo) -----

def icono(filas, colores) -> Image.Image:
	return contorno(de_matriz(filas, colores))


C_FLECHA = {"m": (150, 54, 42, 255), "h": (196, 92, 70, 255), "d": (110, 36, 30, 255)}
FLECHA = [
	".....h........",
	"....hm........",
	"...hhm........",
	"..hhhmhhhhhhhh",
	".hhhhmmmmmmmmm",
	"mmmmmmmmmmmmmm",
	"mmmmmmmmmmmmmm",
	".mmmmmddddddddd"[:14],
	"..mmmmdddddddd",
	"...mmd........",
	"....md........",
	".....d........",
]

PAUSA = [
	"mmmm..mmmm",
	"mhhm..mhhm",
	"mhmm..mhmm",
	"mhmm..mhmm",
	"mhmm..mhmm",
	"mhmm..mhmm",
	"mhmm..mhmm",
	"mhmm..mhmm",
	"mmmm..mmmm",
	"mmmm..mmmm",
]

CRUZ = [
	"....hhgg....",
	"....hggg....",
	"....hggg....",
	"....hggg....",
	"hhhhhggggggg",
	"hgggggggggdd",
	"gggggggggddd",
	"ggggggggdddd",
	"....gggd....",
	"....gggd....",
	"....ggdd....",
	"....gddd....",
]
C_CRUZ = {"h": (196, 230, 130, 255), "g": (110, 170, 64, 255), "d": (72, 122, 44, 255)}

ESCUDO = [
	"bbbbbwwddddd",
	"bwbbbwwddddd",
	"bwbbbwwddddd",
	"bbbbbwwddddd",
	"bbbbbwwddddd",
	"bbbbbwwddddd",
	".bbbbwwdddd.",
	".bbbbwwdddd.",
	"..bbbwwddd..",
	"...bbwwdd...",
	"....bwwd....",
	".....ww.....",
]
C_ESCUDO = {"b": (94, 147, 201, 255), "d": (63, 110, 159, 255), "w": LATON_C}

RAYO = [
	"......yyyyy",
	".....yyyyo.",
	".....yyyo..",
	"....yyyo...",
	"...yyyyyyyy",
	"..yyyyyyyo.",
	"......yyo..",
	".....yyo...",
	".....yo....",
	"....yo.....",
	"....o......",
]
C_RAYO = {"y": (255, 224, 102, 255), "o": (232, 150, 40, 255)}

ESTRELLA = [
	".....y.....",
	".....y.....",
	"....yyy....",
	"yyyyyyyyyyy",
	".yyyyyyyyy.",
	"..yyyyyyo..",
	"..yyyyyoo..",
	".yyyo.yooo.",
	".yyo...ooo.",
	".yo.....oo.",
]

DESTELLO = [
	"......l......",
	"......l......",
	"..l...l...l..",
	"...l.lyl.l...",
	"....lyyyl....",
	"....yywyy....",
	"lllyywwwyylll",
	"....yywyy....",
	"....lyyyl....",
	"...l.lyl.l...",
	"..l...l...l..",
	"......l......",
	"......l......",
]
C_DESTELLO = {"l": (255, 240, 170, 255), "y": (255, 214, 90, 255), "w": (255, 255, 255, 255)}

MURO = [
	"..gg.ggg..gg",
	".gggggggggg.",
	"rrrrrrrrrrrr",
	"rrrdrrrrrdrr",
	"dddddddddddd",
	"rdrrrrrdrrrr",
	"rdrrrrrdrrrr",
	"dddddddddddd",
	"rrrdrrrrrdrr",
	"rrrdrrrrrdrr",
	"dddddddddddd",
]
C_MURO = {"r": (150, 104, 70, 255), "d": (98, 66, 46, 255), "g": (118, 170, 70, 255)}

RAFAGA = [
	"......wwww..",
	".....w....w.",
	"..........w.",
	"wwwwwwwwwww.",
	"............",
	".bbbbbbbbbb.",
	"..........b.",
	"wwwwwwww..b.",
	"........bb..",
	"..bbbbb.....",
	"......b.....",
	"....bb......",
]
C_RAFAGA = {"w": (240, 250, 255, 255), "b": (150, 205, 240, 255)}

RACIMO = [
	"....cccc....",
	"...cllccc...",
	"...cccccc...",
	"....cccc....",
	".....gg.....",
	".....g......",
	"............",
	".p...p...p..",
	"ppp.ppp.ppp.",
	".p...p...p..",
	"............",
	"...p...p....",
	"..ppp.ppp...",
	"...p...p....",
]
C_RACIMO = {"c": (230, 110, 110, 255), "l": (255, 190, 180, 255), "g": (110, 170, 64, 255),
		"p": (255, 160, 150, 255)}

ENGRANAJE = [
	"....mm....",
	".m.mmmm.m.",
	"..mmmmmm..",
	".mmm..mmm.",
	"mmm....mmm",
	"mmm....mmm",
	".mmm..mmm.",
	"..mmmmmm..",
	".m.mmmm.m.",
	"....mm....",
]
C_ENGRANAJE = {"m": (150, 150, 150, 255)}

CANDADO = [
	"...kkkk...",
	"..k....k..",
	"..k....k..",
	"..k....k..",
	"llllllllll",
	"lyyyyyyyyl",
	"lyyykkyyyl",
	"lyyykkyyyl",
	"lyyyykyyyl",
	"lyyyyyyyyl",
	"llllllllll",
]
C_CANDADO = {"k": (90, 90, 90, 255), "l": LATON_O, "y": LATON}

BOLSA = [
	"....kkkk....",
	"...k....k...",
	"...k....k...",
	".bbbbbbbbbb.",
	"bmmmmmmmmmmb",
	"bmmmyyyymmmb",
	"bmmyyddyymmb",
	"bmmyyddyymmb",
	"bmmmyyyymmmb",
	"bmmmmmmmmmmb",
	"bmmmmmmmmmmb",
	".bbbbbbbbbb.",
]
C_BOLSA = {"k": LATON_O, "b": MADERA_O, "m": LACRE, "y": LATON_C, "d": LATON}

RETOS = [
	".pppppppppp.",
	"pPPPPPPPPPPp",
	".pssssssssp.",
	".psgsskkkkp.",
	".psggskkkkp.",
	".psssssssp..",
	".psgsskkkkp.",
	".psggskkkkp.",
	".pssssssssp.",
	".psssskkkkp.",
	"pPPPPPPPPPPp",
	".pppppppppp.",
]
C_RETOS = {"p": PERG_O, "P": PERG_S, "s": PERG_C, "g": (110, 170, 64, 255), "k": TINTA}

CHECK = [
	"........gg",
	".......ggg",
	"......ggg.",
	"gg...ggg..",
	"ggg.ggg...",
	".ggggg....",
	"..ggg.....",
	"...g......",
]
C_CHECK = {"g": (110, 170, 64, 255)}

CHISPA = [
	"...yy...",
	"..yyyy..",
	".yywyyy.",
	"yywyyyyo",
	"yyyyyyoo",
	".yyyyoo.",
	"..yooo..",
	"...oo...",
]

SELLO = [
	"..llll..",
	".lccccl.",
	"lcbbccdl",
	"lcbccccd",
	"lccccccd",
	"lcccccdd",
	".ldcddd.",
	"..dddd..",
]
C_SELLO = {"l": LACRE_C, "c": LACRE, "b": LACRE_B, "d": LACRE_O}


GLOBO = [
	"....bbbb....",
	"..bbggbbbb..",
	".bgggggbbbb.",
	".bggggbbbgb.",
	"bbgggbbbggbb",
	"bbbggbbbgggb",
	"bbbbgbbbbggb",
	"bbbbbbbbbgbb",
	".bbbbggbbbb.",
	".bbbbgggbbb.",
	"..bbbbggbb..",
	"....bbbb....",
]
C_GLOBO = {"b": (94, 147, 201, 255), "g": (110, 170, 64, 255)}

DOS = [
	"..ss......ss..",
	".ssss....ssss.",
	".ssss....ssss.",
	"..ss......ss..",
	"..............",
	".RRRR....BBBB.",
	"RRRRRR..BBBBBB",
	"RRRRRR..BBBBBB",
	"RRRRRR..BBBBBB",
	"RR..RR..BB..BB",
	"RR..RR..BB..BB",
]
C_DOS = {"s": (240, 200, 160, 255), "R": LACRE_C, "B": (94, 147, 201, 255)}


ESPEJO = [
	"..ffff..",
	".fswwsf.",
	"fswssssf",
	"fwsssssf",
	"fsssssbf",
	"fssssbbf",
	".fsssbf.",
	"..ffff..",
	"...hh...",
	"..hhhh..",
]
C_ESPEJO = {"f": LATON, "s": (191, 227, 240, 255), "w": (255, 255, 255, 255), "b": (127, 176, 200, 255),
		"h": MADERA_C}

VAMPIRO = [
	"....r....",
	"...rrr...",
	"...rrr...",
	"..rrrrr..",
	".rrwrrrr.",
	"rrwrrrrrr",
	"rrrrrrrrd",
	"rrrrrrrdd",
	".rrrrrdd.",
	"..rdddd..",
]
C_VAMPIRO = {"r": LACRE_C, "w": LACRE_B, "d": LACRE}

CALMA = [
	"....www.....",
	"..wwwwww....",
	".wwwwwwwww..",
	"wwwwwwwwwwww",
	"wwwwwwwwwwww",
	".bbbbbbbbbb.",
	"............",
	"..kkkkkkkk..",
]
C_CALMA = {"w": (250, 250, 245, 255), "b": (190, 205, 220, 255), "k": (150, 205, 240, 255)}


def icono_salto() -> Image.Image:
	"""Arco de puntos que sale de un círculo (tú) y acaba en una flecha hacia abajo."""
	im = nueva(15, 12)
	cuerpo = (94, 147, 201, 255)
	trazo = (255, 240, 170, 255)
	rect(im, 0, 8, 3, 3, cuerpo)
	for k in range(25):
		t = k / 24.0
		x = int(round(2 + t * 10))
		y = int(round(9 - math.sin(t * math.pi) * 8))
		im.putpixel((x, y), trazo)
	for (i, j) in ((12, 8), (11, 7), (13, 7), (10, 6), (14, 6), (12, 9)):
		im.putpixel((i, j), (232, 150, 40, 255))
	return contorno(im)


def bola(im, x, y, colores):
	"""Proyectil redondo de 5x5 con brillo."""
	m, h, d = colores
	forma = [".mmm.", "mhhmm", "mhmmm", "mmmmd", ".mdd."]
	for j, f in enumerate(forma):
		for i, ch in enumerate(f):
			if ch != ".":
				im.putpixel((x + i, y + j), {"m": m, "h": h, "d": d}[ch])


def icono_doble() -> Image.Image:
	im = nueva(13, 13)
	col = ((224, 112, 42, 255), (255, 200, 90, 255), (160, 64, 28, 255))
	bola(im, 7, 0, col)
	bola(im, 0, 7, col)
	for k in range(3):
		im.putpixel((5 + k, 5 - k), (255, 214, 90, 255))
	return contorno(im)


def icono_lluvia() -> Image.Image:
	im = nueva(17, 13)
	col = ((224, 112, 42, 255), (255, 200, 90, 255), (160, 64, 28, 255))
	estela = (255, 214, 90, 255)
	for (x, y) in ((0, 7), (5, 3), (10, 8)):
		bola(im, x, y, col)
		for k in range(1, 3):
			if y - k >= 0:
				im.putpixel((x + 4 + k - 1, y - k), estela)
	return contorno(im)


# --- Emblemas de liga (v0.7.3) ------------------------------------------------------
# Metal de cada liga: oscuro, medio, claro, brillo.
METALES = {
	"bronce": [(94, 50, 26), (160, 92, 48), (204, 134, 80), (240, 190, 140)],
	"plata": [(84, 92, 108), (150, 160, 178), (204, 212, 226), (248, 250, 255)],
	"oro": [(122, 80, 20), (200, 146, 40), (242, 193, 78), (255, 236, 160)],
	"platino": [(24, 98, 96), (52, 162, 154), (110, 216, 204), (200, 248, 240)],
	"diamante": [(40, 60, 140), (80, 120, 220), (136, 172, 255), (220, 232, 255)],
	"maestro": [(78, 34, 120), (138, 76, 196), (190, 140, 255), (236, 214, 255)],
}


def emblema(metal: str, nivel: int) -> Image.Image:
	"""Escudo de 26x28 con borde de metal, campo de lacre y alas (más cuanto más alta
	la liga). Las estrellas de la división se pintan en el juego encima."""
	o, m, c, b = [tuple(list(x) + [255]) for x in METALES[metal]]
	w, h = 34, 30
	im = nueva(w, h)
	cx = w // 2
	# Alas: plumas escalonadas a cada lado (nivel 0 sin alas).
	for k in range(min(nivel, 4)):
		largo = 4 + k * 2
		y = 6 + k * 3
		for lado in (-1, 1):
			for i in range(largo):
				x = cx + lado * (9 + i)
				if 0 <= x < w:
					im.putpixel((x, y + i // 3), m if i < largo - 1 else o)
					im.putpixel((x, y + i // 3 + 1), o)
	# Silueta del escudo: ancho por fila (semi-ancho), punta abajo.
	semi = []
	for y in range(24):
		if y < 2:
			semi.append(8 + y)
		elif y < 13:
			semi.append(10)
		else:
			semi.append(max(1, 10 - (y - 12)))
	y0 = 3
	for y, sw in enumerate(semi):
		for x in range(cx - sw, cx + sw):
			im.putpixel((x, y0 + y), m)
	# Campo interior (lacre), dos píxeles dentro del borde de metal.
	for y, sw in enumerate(semi):
		if 2 <= y < len(semi) - 2 and sw > 2:
			for x in range(cx - sw + 2, cx + sw - 2):
				im.putpixel((x, y0 + y), LACRE if x >= cx else LACRE_O)
	# Brillo del borde (arriba e izquierda) y sombra (derecha).
	for x in range(cx - semi[0], cx + semi[0]):
		im.putpixel((x, y0), b if x < cx else c)
	for y, sw in enumerate(semi):
		im.putpixel((cx - sw, y0 + y), c)
		im.putpixel((cx + sw - 1, y0 + y), o)
	# Remache arriba al centro.
	rect(im, cx - 1, y0 + 1, 2, 1, b)
	return contorno(im)


def main() -> None:
	os.makedirs(SALIDA, exist_ok=True)
	guardar(marco_madera(), "marco")
	guardar(esquinas_laton(), "marco_esquinas")
	guardar(pergamino(), "pergamino")
	guardar(ranura(), "ranura")
	guardar(barra_fina(), "barra_fina")
	guardar(barra_gruesa(), "barra_gruesa")
	guardar(cinta(), "cinta")
	guardar(dial(), "dial")
	for i, metal in enumerate(["bronce", "plata", "oro", "platino", "diamante", "maestro"]):
		guardar(emblema(metal, i), "emblema_" + metal)
	for cara in CARAS:
		guardar(placa(cara), "placa_" + cara)
		guardar(placa(cara, True), "placa_%s_pulsada" % cara)
	for d in (14, 21, 26, 32, 35, 50):
		for cara in CARAS:
			guardar(redondo(d, cara), "redondo_%d_%s" % (d, cara))
	iconos = {
		"izquierda": icono(FLECHA, C_FLECHA),
		"pausa": icono(PAUSA, C_FLECHA),
		"curacion": icono(CRUZ, C_CRUZ),
		"escudo": icono(ESCUDO, C_ESCUDO),
		"doble": icono_doble(),
		"ulti": icono(RAYO, C_RAYO),
		"estrella": icono(ESTRELLA, C_RAYO),
		"destello": icono(DESTELLO, C_DESTELLO),
		"muro": icono(MURO, C_MURO),
		"rafaga": icono(RAFAGA, C_RAFAGA),
		"racimo": icono(RACIMO, C_RACIMO),
		"lluvia": icono_lluvia(),
		"ajustes": icono(ENGRANAJE, C_ENGRANAJE),
		"candado": icono(CANDADO, C_CANDADO),
		"check": icono(CHECK, C_CHECK),
		"chispa": icono(CHISPA, {**C_RAYO, "w": (255, 255, 255, 255)}),
		"sello": icono(SELLO, C_SELLO),
		"online": icono(GLOBO, C_GLOBO),
		"espejo": icono(ESPEJO, C_ESPEJO),
		"vampiro": icono(VAMPIRO, C_VAMPIRO),
		"calma": icono(CALMA, C_CALMA),
		"salto": icono_salto(),
		"dos_jugadores": icono(DOS, C_DOS),
		"bolsa": icono(BOLSA, C_BOLSA),
		"retos": icono(RETOS, C_RETOS),
	}
	for nombre, im in iconos.items():
		guardar(im, "icono_" + nombre)
	print("piezas en", os.path.normpath(SALIDA))


if __name__ == "__main__":
	main()
