class_name IntroLumen
extends Control
## Intro del estudio Lumen al abrir el juego (≈5 s; se salta tocando la pantalla).
## Es la misma presentación de Fendaria (www/js/lumen.js), pasada a Godot:
##   1) partículas de luz que llegan en espiral al centro (0 → 1,25 s)
##   2) estallido: destello blanco, onda y temblor
##   3) el farol dorado (con la llama animada en 8 fotogramas) aparece con rayos girando
##   4) «LUMEN» en oro antiguo se forja de izquierda a derecha, con chispas
##   5) «STUDIO» entre filetes con rombos, brillo final y fundido a negro
## El reloj es propio y avanza como mucho 1/30 s por fotograma: si el móvil se atasca
## al cargar, la intro se pausa en vez de "consumirse" sin que se vea.

## Se emite al empezar a desvanecerse (el menú ya puede construirse debajo).
signal terminando

const DURACION := 5.0
const FONDO := Color("#040408")
const DORADO := Color("#FFD68C")

var _t: float = 0.0
var _s: float = 1.0
var _particulas: Array[Dictionary] = []
var _chispas: Array[Dictionary] = []
var _estallido: bool = false
var _forjado: bool = false
var _terminado: bool = false
var _rng := RandomNumberGenerator.new()
var _farol: Texture2D
var _fuente_rotulo: FontVariation
var _fuente_studio: Font

# Capas hijas (se dibujan encima del fondo, en este orden).
var _recorte: Control
var _sombra: Rotulo
var _oro: Rotulo
var _studio: Studio
var _encima: Encima


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = 1337
	_farol = load("res://assets/reciclado_fendaria/lumen/lumen_farol.webp")
	var cinzel: Font = load("res://assets/reciclado_fendaria/lumen/cinzel-decorative-latin-900-normal.woff2")
	_fuente_rotulo = FontVariation.new()
	_fuente_rotulo.base_font = cinzel
	_fuente_studio = load("res://assets/reciclado_fendaria/lumen/cinzel-decorative-latin-700-normal.woff2")
	for i in 170:
		_particulas.append({"a": _rng.randf() * TAU, "r": 0.75 + _rng.randf() * 0.6,
				"v": 0.6 + _rng.randf() * 0.8, "d": _rng.randf() * 0.5, "w": 0.8 + _rng.randf() * 2.2})
	# El rótulo se revela con un recorte que crece de izquierda a derecha.
	_recorte = Control.new()
	_recorte.clip_contents = true
	_recorte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_recorte)
	_sombra = Rotulo.new()
	_sombra.intro = self
	_sombra.capa_sombra = true
	_recorte.add_child(_sombra)
	_oro = Rotulo.new()
	_oro.intro = self
	var material_oro := ShaderMaterial.new()
	material_oro.shader = load("res://render/rotulo_oro.gdshader")
	_oro.material = material_oro
	_recorte.add_child(_oro)
	_studio = Studio.new()
	_studio.intro = self
	add_child(_studio)
	_encima = Encima.new()
	_encima.intro = self
	add_child(_encima)
	_encima.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in [_sombra, _oro, _studio, _encima]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Red de seguridad: nunca tapa el juego más de 12 s.
	get_tree().create_timer(12.0).timeout.connect(terminar)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		terminar()
		accept_event()


## Termina la intro: avisa (para abrir el menú debajo) y se desvanece.
func terminar() -> void:
	if _terminado:
		return
	_terminado = true
	terminando.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.7)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 30.0)
	_s = minf(size.x, size.y) / 400.0
	if _t >= DURACION:
		terminar()
	var centro := _centro()
	if _t >= 1.25 and not _estallido:
		_estallido = true
		_soltar_chispas(centro, 90, 260.0 * _s, DORADO.lightened(0.3))
	# Temblor tras el estallido.
	var temblor := Vector2.ZERO
	if _estallido:
		var fuerza := maxf(0.0, 1.0 - (_t - 1.25) / 0.45) * 7.0 * _s
		temblor = Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * fuerza
	# Rótulo: tamaño, recorte que avanza y chispas en el borde que se forja.
	var ancho := _sombra.medir()
	var alto_rotulo := 66.0 * _s * 1.7
	var y_rotulo := centro.y + 112.0 * _s
	var revelado := _suave((_t - 1.95) / 1.0) if _t > 1.9 else 0.0
	var x_izq := centro.x - ancho / 2.0
	_recorte.visible = revelado > 0.0
	_recorte.position = Vector2(x_izq - 30.0 * _s, y_rotulo - alto_rotulo) + temblor
	_recorte.size = Vector2(30.0 * _s + ancho * revelado + (40.0 * _s if revelado >= 1.0 else 0.0), alto_rotulo * 2.0)
	for capa in [_sombra, _oro]:
		capa.position = Vector2(30.0 * _s, 0)
		capa.size = Vector2(ancho + 60.0 * _s, alto_rotulo * 2.0)
	var mat := _oro.material as ShaderMaterial
	mat.set_shader_parameter("y_arriba", alto_rotulo - 66.0 * _s * 0.42)
	mat.set_shader_parameter("y_abajo", alto_rotulo + 66.0 * _s * 0.38)
	mat.set_shader_parameter("escala_patina", 1.6 * _s)
	mat.set_shader_parameter("brillo_ancho", 40.0 * _s)
	var brillo := -10000.0
	if _t > 3.3 and _t < 4.3:
		brillo = (_t - 3.3) / 0.9 * (ancho + 80.0 * _s) - 40.0 * _s
	mat.set_shader_parameter("brillo_x", brillo)
	if _t > 1.9 and revelado < 1.0 and _rng.randf() < 0.9:
		_soltar_chispas(Vector2(x_izq + ancho * revelado, y_rotulo + _rng.randf_range(-0.4, 0.4) * 66.0 * _s), 3,
				90.0 * _s, DORADO)
	if revelado >= 1.0 and not _forjado:
		_forjado = true
		_soltar_chispas(Vector2(centro.x, y_rotulo), 30, 140.0 * _s, DORADO.lightened(0.3))
	_studio.position = Vector2(0, y_rotulo + 66.0 * _s * 0.9) + temblor
	_studio.size = Vector2(size.x, 1)
	_studio.modulate.a = _suave((_t - 3.0) / 0.6)
	_studio.ancho_rotulo = ancho
	# Chispas: caen con gravedad y se frenan.
	var dt := 1.0 / 60.0
	for c in _chispas:
		c["vida"] -= dt
		c["pos"] += c["vel"] * dt
		c["vel"].y += 120.0 * _s * dt
		c["vel"].x *= 0.985
	_chispas = _chispas.filter(func(c: Dictionary) -> bool: return c["vida"] > 0.0)
	_temblor = temblor
	queue_redraw()
	_encima.queue_redraw()
	_sombra.queue_redraw()
	_oro.queue_redraw()
	_studio.queue_redraw()


var _temblor := Vector2.ZERO


func _centro() -> Vector2:
	return Vector2(size.x / 2.0, size.y * 0.36)


static func _suave(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _soltar_chispas(pos: Vector2, cantidad: int, velocidad: float, color: Color) -> void:
	for i in cantidad:
		var a := _rng.randf() * TAU
		var v := velocidad * (0.3 + _rng.randf())
		_chispas.append({"pos": pos, "vel": Vector2(cos(a) * v, sin(a) * v - velocidad * 0.2),
				"vida": 0.5 + _rng.randf() * 0.7, "color": color})


func _draw() -> void:
	draw_rect(Rect2(Vector2(-20, -20), size + Vector2(40, 40)), FONDO)
	draw_set_transform(_temblor)
	var c := _centro()
	var lado := maxf(size.x, size.y)
	# 1) Convergencia: trazos de luz que giran hacia el centro.
	if _t < 1.35:
		for p in _particulas:
			var k := _suave((_t - p["d"] * 0.6) / (1.2 - p["d"] * 0.6))
			if k <= 0.0:
				continue
			var rr: float = (1.0 - k) * p["r"] * lado * 0.6
			var a: float = p["a"] + k * 2.6 * p["v"]
			var punto := c + Vector2(cos(a) * rr, sin(a) * rr * 0.8)
			var cola := c + Vector2(cos(a - 0.12) * (rr + 30.0 * _s), sin(a - 0.12) * (rr + 30.0 * _s) * 0.8)
			draw_line(cola, punto, Color(DORADO, 0.25 + 0.6 * k), p["w"])
		# Núcleo que crece (degradado radial con círculos superpuestos).
		var nucleo := _suave(_t / 1.25) * 26.0 * _s
		_halo(c, nucleo * 3.0, Color(1.0, 0.85, 0.55), 0.6)
		draw_circle(c, nucleo * 0.7, Color(1.0, 1.0, 0.94, 0.95))
	if _estallido:
		var bt := _t - 1.25
		# Onda expansiva.
		if bt < 0.9:
			draw_arc(c, _suave(bt / 0.9) * lado * 0.7, 0.0, TAU, 96,
					Color(1.0, 0.94, 0.78, (1.0 - bt / 0.9) * 0.9), (10.0 - bt * 9.0) * _s, true)
		# Rayos girando detrás del farol.
		var ra := minf(1.0, bt / 0.6) * ((DURACION - _t) / 0.7 if _t > DURACION - 0.7 else 1.0)
		for j in 14:
			var giro := _t * 0.25 + TAU * (j + 1) / 14.0
			var largo := (190.0 + 40.0 * sin(_t * 2.0 + j)) * _s
			var d := Vector2(cos(giro), sin(giro))
			var n := d.orthogonal() * 9.0 * _s
			draw_polygon(PackedVector2Array([c, c + d * largo - n, c + d * largo + n]),
					PackedColorArray([Color(DORADO, 0.32 * ra), Color(DORADO, 0.0), Color(DORADO, 0.0)]))
		_halo(c, 150.0 * _s, Color(1.0, 0.78, 0.43), 0.35 * ra)
		# 3) El farol: crece con un pequeño rebote y su llama late a 10 fps.
		var ea := _suave((_t - 1.3) / 0.5)
		var fotograma := int(_t * 10.0) % 8
		var tam := 150.0 * _s * (0.6 + 0.4 * ea) * (1.0 + sin(ea * PI) * 0.12 if ea < 1.0 else 1.0)
		draw_texture_rect_region(_farol, Rect2(c.x - tam / 2.0, c.y - tam * 0.56, tam, tam),
				Rect2(fotograma * 256, 0, 256, 256), Color(1, 1, 1, ea))
	draw_set_transform(Vector2.ZERO)


## Brillo radial: círculos concéntricos cada vez más transparentes.
func _halo(c: Vector2, radio: float, color: Color, alfa: float) -> void:
	for i in 10:
		var k := float(i) / 10.0
		draw_circle(c, radio * (1.0 - k), Color(color, alfa * 0.1 * (0.4 + k)))


# --- Capas --------------------------------------------------------------------------

## Texto «LUMEN». Hay dos: la sombra/halo/borde de bronce (normal) y el oro (con el
## shader `rotulo_oro.gdshader`).
class Rotulo extends Control:
	var intro: IntroLumen
	var capa_sombra: bool = false
	const PALABRA := "LUMEN"

	func _tam() -> int:
		return int(round(66.0 * intro._s))

	func _separacion() -> float:
		return _tam() * 0.16

	## Ancho total del rótulo (letras + separación).
	func medir() -> float:
		var total := 0.0
		for letra in PALABRA:
			total += intro._fuente_rotulo.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, _tam()).x
		return total + _separacion() * (PALABRA.length() - 1)

	func _draw() -> void:
		var f := intro._fuente_rotulo
		var tam := _tam()
		var s := intro._s
		var base_y := size.y / 2.0 + tam * 0.36
		var x := 0.0
		for letra in PALABRA:
			var p := Vector2(x, base_y)
			if capa_sombra:
				# Halo cálido (contornos anchos y transparentes), relieve y bronce envejecido.
				var latido := 0.55 + sin(intro._t * 3.0) * 0.08
				for k in 3:
					draw_string_outline(f, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int((44 - k * 12) * s),
							Color(1.0, 0.67, 0.27, 0.07 * latido * (k + 1)))
				draw_string(f, p + Vector2(2, 4) * s, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#1c0e05"))
				draw_string_outline(f, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(7 * s), Color("#2e1a0a"))
				draw_string_outline(f, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(3.2 * s), Color("#7a5022"))
			else:
				draw_string(f, p, letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
			x += f.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + _separacion()


## «S T U D I O» entre dos filetes con flechas y rombos.
class Studio extends Control:
	var intro: IntroLumen
	var ancho_rotulo: float = 300.0

	func _draw() -> void:
		var s := intro._s
		var tam := int(round(15.0 * s))
		var f := intro._fuente_studio
		var etiqueta := "S T U D I O"
		var w := f.get_string_size(etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var cx := size.x / 2.0
		var base := Vector2(cx - w / 2.0, tam * 0.36)
		draw_string(f, base + Vector2(s, s), etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#2a1708"))
		draw_string(f, base, etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#d6b06a"))
		var linea := Color("#b48a46")
		var rombo := Color("#e6c27a")
		for d: float in [-1.0, 1.0]:
			var x1 := cx + d * (w / 2.0 + 10.0 * s)
			var x2 := cx + d * (ancho_rotulo / 2.0)
			draw_line(Vector2(x1, 0), Vector2(x2, 0), linea, 1.2 * s)
			draw_polyline(PackedVector2Array([Vector2(x2 - d * 6.0 * s, -3.0 * s), Vector2(x2 - d * 2.0 * s, 0),
					Vector2(x2 - d * 6.0 * s, 3.0 * s)]), linea, 1.2 * s)
			for rx: float in [x1 + d * 4.0 * s, (x1 + x2) / 2.0]:
				var r := 3.5 * s
				draw_colored_polygon(PackedVector2Array([Vector2(rx, -r), Vector2(rx + r, 0), Vector2(rx, r),
						Vector2(rx - r, 0)]), rombo)


## Lo que va por encima de todo: chispas, destello blanco del estallido y fundido final.
class Encima extends Control:
	var intro: IntroLumen

	func _draw() -> void:
		var s := intro._s
		for c in intro._chispas:
			var col: Color = c["color"]
			draw_rect(Rect2(c["pos"], Vector2(2.6, 2.6) * maxf(s * 0.7, 1.0)), Color(col, minf(1.0, c["vida"] * 1.6)))
		var t := intro._t
		if intro._estallido and t - 1.25 < 0.35:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.92, (1.0 - (t - 1.25) / 0.35) * 0.85))
		if t > DURACION - 0.6:
			draw_rect(Rect2(Vector2.ZERO, size), Color(FONDO, clampf((t - (DURACION - 0.6)) / 0.6, 0.0, 1.0)))
