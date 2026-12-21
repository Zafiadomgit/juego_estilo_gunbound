"""Recorta el logo pintado y la hoja de iconos de menú (v0.6.7) para el juego.

  docs/arte/v0.6.7/originales/logo.png    -> game/assets/ui/logo.png (ya trae alfa)
  docs/arte/v0.6.7/originales/iconos.png  -> game/assets/ui/iconos/{ajustes,online,dos_jugadores}.png
                                             (fondo verde puro: se quita por croma)
"""
import os
from PIL import Image, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIG = os.path.join(RAIZ, "docs/arte/v0.6.7/originales")
DEST = os.path.join(RAIZ, "game/assets/ui")


def recortar(img, margen=6):
	caja = img.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
	x0, y0, x1, y1 = caja
	return img.crop((max(0, x0 - margen), max(0, y0 - margen), min(img.width, x1 + margen), min(img.height, y1 + margen)))


def sin_verde(img):
	"""Croma: el verde puro pasa a transparente y se le quita el reflejo verde al borde."""
	img = img.convert("RGBA")
	px = img.load()
	for y in range(img.height):
		for x in range(img.width):
			r, g, b, a = px[x, y]
			verdor = g - max(r, b)
			if verdor > 90:
				px[x, y] = (0, 0, 0, 0)
			elif verdor > 25:
				# Borde: semitransparente y sin el tinte verde.
				k = (verdor - 25) / 65.0
				px[x, y] = (r, max(r, b), b, int(255 * (1 - k)))
	return img


def main():
	logo = recortar(Image.open(os.path.join(ORIG, "logo.png")).convert("RGBA"))
	logo.thumbnail((900, 900), Image.LANCZOS)
	logo.save(os.path.join(DEST, "logo.png"))
	hoja = sin_verde(Image.open(os.path.join(ORIG, "iconos.png")))
	nombres = ["ajustes", "online", "dos_jugadores"]
	ancho = hoja.width // 3
	for i, n in enumerate(nombres):
		pieza = recortar(hoja.crop((i * ancho, 0, (i + 1) * ancho, hoja.height)))
		pieza.thumbnail((192, 192), Image.LANCZOS)
		pieza.save(os.path.join(DEST, "iconos", n + ".png"))
		print(n, pieza.size)
	print("logo", logo.size)


if __name__ == "__main__":
	main()
