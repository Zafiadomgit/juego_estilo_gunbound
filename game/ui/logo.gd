class_name Logo
extends Control
## Logotipo del juego dibujado por código: "FENDARIA" con sombra y contorno de tinta,
## y una cinta coral con "SKYFIRE" debajo. Brasas que suben detrás.
## (Es provisional, como el nombre: cuando haya logo final, se cambia aquí.)

var fuente: Font
var titulo: String = "FENDARIA"
var subtitulo: String = "SKYFIRE"

var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tam := 88
	var ancho := fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := Vector2((size.x - ancho) / 2.0, 92)
	# Brasas detrás de las letras.
	for k in 9:
		var fase := fmod(_t * 0.35 + k * 0.111, 1.0)
		var p := Vector2(size.x * (0.12 + k * 0.095) + sin(_t * 1.5 + k) * 8.0, 100 - fase * 90.0)
		draw_circle(p, 3.2 * (1.0 - fase) + 0.8, Color(Paleta.MAGMA, 0.8 * (1.0 - fase)))
	# Sombra dura desplazada (como un sello) y contorno grueso.
	draw_string_outline(fuente, base + Vector2(5, 7), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 22, Paleta.TINTA)
	draw_string_outline(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 22, Paleta.TINTA)
	# Relleno en dos tonos: oro abajo y crema arriba (la luz viene de arriba).
	draw_string(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Paleta.ORO_ATARDECER)
	draw_string(fuente, base + Vector2(0, -4), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Paleta.CREMA_SOL)
	# Cinta con las puntas dobladas.
	var tam_sub := 34
	var ancho_sub := fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_sub).x + 70.0
	var c := Vector2(size.x / 2.0, 128)
	var r := Rect2(c - Vector2(ancho_sub / 2.0, 22), Vector2(ancho_sub, 44))
	for lado in [-1.0, 1.0]:
		var x := r.position.x if lado < 0 else r.end.x
		var punta := PackedVector2Array([Vector2(x - lado * 6, r.position.y + 10), Vector2(x + lado * 34, r.position.y + 12),
				Vector2(x + lado * 22, r.position.y + 33), Vector2(x + lado * 34, r.end.y + 10), Vector2(x - lado * 6, r.end.y + 8)])
		draw_colored_polygon(_inflar(punta, 3.0), Paleta.TINTA)
		draw_colored_polygon(punta, Paleta.CORAL.darkened(0.3))
	draw_rect(r.grow(3.0), Paleta.TINTA)
	draw_rect(r, Paleta.CORAL)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 9)), Paleta.CORAL.lightened(0.2))
	var w := fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_sub).x
	draw_string(fuente, Vector2(c.x - w / 2.0, c.y + 12), subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_sub, Color.WHITE)


static func _inflar(puntos: PackedVector2Array, px: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in puntos:
		c += p
	c /= puntos.size()
	var salida := PackedVector2Array()
	for p in puntos:
		salida.append(p + (p - c).normalized() * px)
	return salida
