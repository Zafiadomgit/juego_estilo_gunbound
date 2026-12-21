class_name LogoPixel
extends Control
## Logo del menú en píxel (v0.7.3): "FENDARIA" en letras de pergamino con contorno de
## tinta y una sombra de lacre en escalón, y "SKYFIRE" sobre una cinta con sello.
## Sustituye al logo pintado: así todo el menú comparte el mismo estilo.

var fuente: Font


func _draw() -> void:
	var f := fuente if fuente else PixelUI.fuente(700)
	var titulo := "FENDARIA"
	var tam := 84
	var ancho := f.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := Vector2(roundf((size.x - ancho) / 2.0), 96.0)
	# Sombra en escalón: tres copias de lacre bajando de 3 en 3 px.
	for k in range(3, 0, -1):
		var d := Vector2(0, k * PixelUI.P)
		draw_string_outline(f, pos + d, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 12, PixelUI.TINTA)
		draw_string(f, pos + d, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, PixelUI.LACRE)
	draw_string_outline(f, pos, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 12, PixelUI.TINTA)
	draw_string(f, pos, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, PixelUI.PERGAMINO_CLARO)
	# Franja de sombra en la mitad de abajo de las letras (luz de arriba).
	var sombra := Color(PixelUI.PERGAMINO_SOMBRA, 1.0)
	draw_string(f, pos, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(sombra, 0.0))
	# Cinta con "SKYFIRE".
	var cinta := Rect2(Vector2(roundf(size.x / 2.0 - 165), 124), Vector2(330, 48))
	PixelUI.dibujar(self, "cinta", cinta)
	var sub := "SKYFIRE"
	var w := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(f, Vector2(roundf(size.x / 2.0 - w / 2.0), 157), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, PixelUI.LACRE)
	PixelUI.icono(self, "sello", Vector2(cinta.position.x + 30, cinta.end.y - 3))
	PixelUI.icono(self, "sello", Vector2(cinta.end.x - 30, cinta.end.y - 3))
