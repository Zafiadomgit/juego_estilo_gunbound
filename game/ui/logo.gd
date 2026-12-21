class_name Logo
extends Control
## Logotipo del juego (v0.6.6, rediseño del equipo de diseño): "FENDARIA" grande con
## contorno de tinta, sombra dura y relleno en degradado de crema a oro (lo pinta un
## shader sobre las letras), y debajo "S K Y F I R E" espaciado entre dos rayas.
## Sin cinta ni brasas dibujadas. Cuando haya un logo pintado, se cambia aquí.

const TINTA := Color("#26141C")
const CREMA := Color("#FFECC4")
const ORO := Color("#F4AA40")
const NARANJA := Color("#FF8C3C")
const TAM := 112
const TAM_SUB := 30

var fuente: Font
var titulo: String = "FENDARIA"
var subtitulo: String = "SKYFIRE"

## El relleno se dibuja en blanco puro y el shader lo cambia por el degradado según
## la altura (el contorno y la sombra, que no son blancos, no los toca).
const SHADER := """
shader_type canvas_item;
uniform vec4 crema : source_color;
uniform vec4 oro : source_color;
uniform float arriba;
uniform float abajo;
varying float alto;
void vertex() { alto = VERTEX.y; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (COLOR.r > 0.99 && COLOR.g > 0.99 && COLOR.b > 0.99) {
		float k = smoothstep(arriba, abajo, alto);
		c.rgb = mix(crema.rgb, oro.rgb, k);
	}
	COLOR = c;
}
"""


func _ready() -> void:
	var s := Shader.new()
	s.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("crema", CREMA)
	m.set_shader_parameter("oro", ORO)
	material = m


func _draw() -> void:
	if fuente == null:
		return
	var ancho := fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM).x
	var base := Vector2(0, 100)
	var m := material as ShaderMaterial
	# Degradado: crema en la parte alta de las letras y oro en el 45 % de abajo.
	m.set_shader_parameter("arriba", base.y - TAM * 0.45)
	m.set_shader_parameter("abajo", base.y - TAM * 0.05)
	draw_string_outline(fuente, base + Vector2(0, 8), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, 20, TINTA)
	draw_string(fuente, base + Vector2(0, 8), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, TINTA)
	draw_string_outline(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, 20, TINTA)
	draw_string(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, Color.WHITE)
	# Subtítulo espaciado y centrado bajo el título, entre dos rayas.
	var letras := subtitulo.split("")
	var hueco := 14.0
	var w := -hueco
	for l in letras:
		w += fuente.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB).x + hueco
	var x := (ancho - w) * 0.5
	var y := base.y + 50.0
	for lado in [-1.0, 1.0]:
		var x_raya := x - 24.0 - 90.0 if lado < 0 else x + w + 24.0
		draw_rect(Rect2(x_raya - 2, y - 13, 94, 8), TINTA)
		draw_rect(Rect2(x_raya, y - 11, 90, 4), NARANJA)
	for l in letras:
		draw_string_outline(fuente, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB, 8, TINTA)
		draw_string(fuente, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB, NARANJA)
		x += fuente.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB).x + hueco
