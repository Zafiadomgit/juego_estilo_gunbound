class_name Portada
extends Control
## Fondo y héroe de la pantalla de inicio (v0.6.6, rediseño del equipo de diseño).
##
## Un solo campeón grande, en su pose pintada, abajo a la derecha, delante del
## cielo de su bioma. Cada 7 s se funde al siguiente (y el cielo con él); tocarlo
## también pasa al siguiente. En reposo "respira" y cada 3,5 s dispara un instante.
## Encima, un degradado oscuro a la izquierda para que se lea el menú, una viñeta
## abajo, brasas que suben y la placa con el nombre y el rol.
##
## Todo el arte ya existía: fondos de v0.6.0 y poses de docs/arte/rediseno/poses
## (copiadas en assets/portada).
##
## v0.6.9 (menos plano): el héroe mira hacia el centro y, al disparar, su proyectil
## (meteoro, estrella, perla…) cruza el cielo por encima del menú con estela; rayos de
## luz que se mecen desde arriba a la derecha; nubes en dos capas que pasan a distinta
## velocidad (paralaje); y el héroe nuevo entra de un salto con rebote.

const CAMPEONES := ["brasa", "lumen", "cirro", "coral", "raiz"]
## Cielo de cada campeón (carpeta de assets/mapas).
const CIELO := {"brasa": "ceniza", "lumen": "cristal", "cirro": "pradera", "coral": "pradera",
		"raiz": "pradera"}
const CAMBIO := 7.0
const FUNDIDO_HEROE := 0.4
const FUNDIDO_CIELO := 0.6
const CADA_DISPARO := 3.5
const DISPARO := 0.6
## Boca del arma en cada pose de disparo (fracción de la imagen, sin voltear), dirección
## del tiro y textura del proyectil (efectos de las ultis).
const BOCA := {
	"brasa": [Vector2(0.86, 0.12), Vector2(1.0, -0.75), "meteoro"],
	"lumen": [Vector2(0.9, 0.64), Vector2(1.0, -0.35), "estrella"],
	"cirro": [Vector2(0.92, 0.47), Vector2(1.0, -0.4), "remolino"],
	"coral": [Vector2(0.84, 0.14), Vector2(0.55, -1.0), "perlas"],
	"raiz": [Vector2(0.93, 0.08), Vector2(1.0, -0.6), "estrella"],
}
const NUBES := 9

var fuente: Font
var _t: float = 0.0
var _indice: int = 0
var _desde_cambio: float = 0.0
## Campeón y cielo anteriores, para los fundidos.
var _anterior: int = -1
var _texturas: Dictionary = {}
var _brasas: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
## Proyectiles en vuelo: {pos, vel, tex, color, t, estela: PackedVector2Array}.
var _tiros: Array[Dictionary] = []
var _disparaba: bool = false
## Nubes: x (0..1), y (0..1), tamaño, capa (0 detrás del héroe, 1 delante).
var _nubes: Array[Vector4] = []
var _nube: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = 7
	for i in 40:
		_brasas.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf_range(0.6, 1.4)))
	for i in NUBES:
		_nubes.append(Vector4(_rng.randf(), _rng.randf_range(0.72, 0.98), _rng.randf_range(0.7, 1.3),
				1.0 if i < 3 else 0.0))
	# Textura de nube: mancha radial suave (se estira al dibujarla).
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_nube = t


func _tex(ruta: String) -> Texture2D:
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[ruta]


func _process(delta: float) -> void:
	_t += delta
	_desde_cambio += delta
	if _desde_cambio >= CAMBIO:
		_siguiente()
	# ¿Acaba de empezar a disparar el héroe? Sale el proyectil.
	var disparando := _disparando(_desde_cambio)
	if disparando and not _disparaba:
		_lanzar(CAMPEONES[_indice])
	_disparaba = disparando
	for tiro in _tiros:
		var vel: Vector2 = tiro["vel"]
		vel.y += 520.0 * delta
		tiro["vel"] = vel
		tiro["pos"] = (tiro["pos"] as Vector2) + vel * delta
		tiro["t"] = float(tiro["t"]) + delta
		var estela: PackedVector2Array = tiro["estela"]
		estela.insert(0, tiro["pos"])
		if estela.size() > 16:
			estela.resize(16)
		tiro["estela"] = estela
	_tiros = _tiros.filter(func(tiro: Dictionary) -> bool:
		var p: Vector2 = tiro["pos"]
		return float(tiro["t"]) < 4.0 and p.x > -200.0 and p.y < size.y + 200.0)
	for i in _nubes.size():
		var n := _nubes[i]
		# Las de delante van más deprisa (paralaje).
		n.x -= delta * (0.012 if n.w > 0.5 else 0.006) / n.z
		if n.x < -0.3:
			n.x += 1.6
		_nubes[i] = n
	queue_redraw()


func _disparando(tiempo: float) -> bool:
	return fmod(tiempo, CADA_DISPARO) > CADA_DISPARO - DISPARO and tiempo > 1.0


## Geometría del héroe en pantalla: pies, tamaño y si está volteado (mira a la izquierda).
func _caja_heroe(tex: Texture2D) -> Dictionary:
	var alto := size.y * 0.9
	var tam := tex.get_size() * (alto / tex.get_height())
	var deriva := -sin(_t * TAU / 20.0) * 4.0
	var pies := Vector2(size.x - 40.0 - tam.x * 0.5 + deriva, size.y + 20.0)
	return {"pies": pies, "tam": tam}


func _lanzar(id: String) -> void:
	var tex := _tex("res://assets/portada/%s-disparo.png" % id)
	if tex == null or not BOCA.has(id):
		return
	var caja := _caja_heroe(tex)
	var tam: Vector2 = caja["tam"]
	var datos: Array = BOCA[id]
	var f: Vector2 = datos[0]
	# Volteado: la x se refleja alrededor del centro de la imagen.
	var boca: Vector2 = caja["pies"] + Vector2((0.5 - f.x) * tam.x, -tam.y + f.y * tam.y)
	var dir: Vector2 = (datos[1] as Vector2) * Vector2(-1, 1)
	_tiros.append({"pos": boca, "vel": dir.normalized() * 980.0,
			"tex": _tex("res://assets/efectos/ulti/%s.png" % datos[2]),
			"color": DibujoPersonajes.color_principal(id).lerp(Color("#FFD27A"), 0.4), "t": 0.0,
			"estela": PackedVector2Array()})


func _siguiente() -> void:
	_anterior = _indice
	_indice = (_indice + 1) % CAMPEONES.size()
	_desde_cambio = 0.0


func _gui_input(evento: InputEvent) -> void:
	# Tocar al héroe (mitad derecha) pasa al siguiente campeón.
	var toque: bool = (evento is InputEventScreenTouch and evento.pressed) \
			or (evento is InputEventMouseButton and evento.pressed)
	if toque and evento.position.x > size.x * 0.5:
		_siguiente()


func _draw() -> void:
	var actual: String = CAMPEONES[_indice]
	# Cielo: el anterior debajo y el actual fundiéndose encima.
	var k_cielo := clampf(_desde_cambio / FUNDIDO_CIELO, 0.0, 1.0) if _anterior >= 0 else 1.0
	if k_cielo < 1.0:
		_cielo(CIELO[CAMPEONES[_anterior]], 1.0)
	_cielo(CIELO[actual], k_cielo)
	_rayos()
	_dibujar_nubes(0.0)
	_degradados()
	_dibujar_brasas(actual)
	var k_heroe := clampf(_desde_cambio / FUNDIDO_HEROE, 0.0, 1.0) if _anterior >= 0 else 1.0
	if k_heroe < 1.0:
		_heroe(CAMPEONES[_anterior], 1.0 - k_heroe, 1.5)
	_heroe(actual, k_heroe, _desde_cambio)
	_dibujar_nubes(1.0)
	_dibujar_tiros()
	_placa(actual)


## Rayos de luz que bajan desde arriba a la derecha y se mecen despacio.
func _rayos() -> void:
	var origen := Vector2(size.x * 0.86, -60.0)
	for i in 6:
		var a := deg_to_rad(105.0 + i * 13.0 + sin(_t * 0.35 + i * 1.7) * 4.0)
		var ancho := deg_to_rad(3.0 + (i % 3) * 1.6)
		var largo := size.y * 1.5
		var p1 := origen + Vector2(cos(a - ancho), sin(a - ancho)) * largo
		var p2 := origen + Vector2(cos(a + ancho), sin(a + ancho)) * largo
		var alfa := 0.05 + 0.03 * sin(_t * 0.6 + i * 2.3)
		var claro := Color("#FFE3B0")
		draw_polygon(PackedVector2Array([origen, p1, p2]),
				PackedColorArray([Color(claro, alfa), Color(claro, 0.0), Color(claro, 0.0)]))


## Nubes suaves; `capa` 0 = detrás del héroe, 1 = delante (más grandes y rápidas).
func _dibujar_nubes(capa: float) -> void:
	for n in _nubes:
		if absf(n.w - capa) > 0.1:
			continue
		var ancho := (420.0 if capa > 0.5 else 300.0) * n.z
		var c := Vector2(n.x * size.x, n.y * size.y + (40.0 if capa > 0.5 else 0.0))
		var color := Color(1.0, 0.86, 0.8, 0.22 if capa > 0.5 else 0.16)
		for k in 3:
			var dx := (float(k) - 1.0) * ancho * 0.32
			var dy := -absf(float(k) - 1.0) * -12.0 - (24.0 if k == 1 else 0.0)
			var r := Vector2(ancho * 0.45, ancho * 0.22)
			draw_texture_rect(_nube, Rect2(c + Vector2(dx, dy) - r, r * 2.0), false, color)


## Proyectiles del héroe: estela que se afina, halo y la textura girando.
func _dibujar_tiros() -> void:
	for tiro in _tiros:
		var color: Color = tiro["color"]
		var estela: PackedVector2Array = tiro["estela"]
		for i in range(estela.size() - 1, 0, -1):
			var k := 1.0 - float(i) / estela.size()
			draw_line(estela[i], estela[i - 1], Color(color, 0.55 * k), 3.0 + 26.0 * k, true)
		var p: Vector2 = tiro["pos"]
		draw_texture_rect(_nube, Rect2(p - Vector2(70, 70), Vector2(140, 140)), false, Color(color, 0.6))
		var tex: Texture2D = tiro["tex"]
		if tex:
			var lado := 100.0
			draw_set_transform(p, float(tiro["t"]) * 7.0, Vector2.ONE)
			draw_texture_rect(tex, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), false)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(p, 12.0, color)


## Cielo a pantalla completa (cubriendo, sin deformar), con una deriva lenta.
func _cielo(carpeta: String, alfa: float) -> void:
	var tex := _tex("res://assets/mapas/%s/fondo.jpg" % carpeta)
	if tex == null:
		return
	var escala := maxf(size.x / tex.get_width(), size.y / tex.get_height()) * 1.09
	var tam := tex.get_size() * escala
	var deriva := sin(_t * TAU / 20.0) * 12.0
	var pos := (size - tam) * 0.5 + Vector2(deriva, 0)
	draw_texture_rect(tex, Rect2(pos, tam), false, Color(1, 1, 1, alfa))


## Oscurece la izquierda (para leer el menú) y el borde de abajo.
func _degradados() -> void:
	var oscuro := Color("#20121E")
	var pasos := 16
	for i in pasos:
		var x0 := 700.0 * i / pasos
		var x1 := 700.0 * (i + 1) / pasos
		var a0 := 0.78 * pow(1.0 - float(i) / pasos, 1.4)
		var a1 := 0.78 * pow(1.0 - float(i + 1) / pasos, 1.4)
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]),
				PackedColorArray([Color(oscuro, a0), Color(oscuro, a1), Color(oscuro, a1), Color(oscuro, a0)]))
	var y0 := size.y - 200.0
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, size.y), Vector2(0, size.y)]),
			PackedColorArray([Color(oscuro, 0.0), Color(oscuro, 0.0), Color(oscuro, 0.6), Color(oscuro, 0.6)]))


## Brasas que suben por la mitad derecha, del color del campeón.
func _dibujar_brasas(id: String) -> void:
	var color := DibujoPersonajes.color_principal(id).lerp(Color("#FFB04A"), 0.5)
	for b in _brasas:
		var f := fmod(_t * 0.08 * b.z + b.y, 1.0)
		var p := Vector2(size.x * (0.45 + b.x * 0.55) + sin(_t * 1.3 + b.x * 20.0) * 10.0, size.y * (1.05 - f * 1.1))
		var vida := sin(f * PI)
		draw_circle(p, 5.0 * b.z, Color(color, 0.12 * vida))
		draw_circle(p, 1.8 * b.z, Color(color.lightened(0.4), 0.85 * vida))


## Pose grande del campeón, anclada abajo a la derecha y mirando hacia el centro.
## Al aparecer entra de un salto: cae desde arriba y rebota aplastándose un poco.
func _heroe(id: String, alfa: float, tiempo: float) -> void:
	var disparando := _disparando(tiempo)
	var tex := _tex("res://assets/portada/%s-%s.png" % [id, "disparo" if disparando else "reposo"])
	if tex == null:
		return
	var caja := _caja_heroe(tex)
	var tam: Vector2 = caja["tam"]
	var pies: Vector2 = caja["pies"]
	# Respira: se estira un poco en vertical desde los pies.
	var respira := 1.0 + sin(_t * TAU / 2.4) * 0.0075
	var aplasta := 1.0
	if tiempo < 0.7 and _anterior >= 0:
		# Salto de entrada: 0..0.35 s cae, luego rebota amortiguado.
		var k := clampf(tiempo / 0.35, 0.0, 1.0)
		pies.y -= (1.0 - k * k) * 160.0
		if tiempo > 0.35:
			var r := tiempo - 0.35
			aplasta = 1.0 - exp(-r * 9.0) * cos(r * 26.0) * 0.12
	var sacudida := Vector2(sin(_t * 90.0), cos(_t * 70.0)) * 4.0 if disparando else Vector2.ZERO
	# Culatazo hacia atrás (a la derecha, porque mira a la izquierda).
	var culatazo := 0.0
	if disparando:
		var d := fmod(tiempo, CADA_DISPARO) - (CADA_DISPARO - DISPARO)
		culatazo = exp(-d * 8.0) * 22.0
	pies += sacudida + Vector2(culatazo, 0)
	draw_set_transform(pies, 0.0, Vector2(-1.0 / aplasta, respira * aplasta))
	draw_texture_rect(tex, Rect2(-tam.x * 0.5, -tam.y, tam.x, tam.y), false, Color(1, 1, 1, alfa))
	draw_set_transform(Vector2.ZERO)


## Nombre y rol del campeón, con puntos de paginación.
func _placa(id: String) -> void:
	if fuente == null:
		return
	var datos := Datos.personaje(id)
	var nombre := str(datos.get("nombre", id)).to_upper()
	var rol := str((datos.get("rol", {}) as Dictionary).get(Config.idioma, ""))
	var derecha := size.x - 40.0
	var w := fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var p := Vector2(derecha - w, size.y - 62)
	draw_string_outline(fuente, p, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 8, Color("#26141C"))
	draw_string(fuente, p, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#FFECC4"))
	var w2 := fuente.get_string_size(rol, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var p2 := Vector2(derecha - w2, size.y - 36)
	draw_string_outline(fuente, p2, rol, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color("#26141C"))
	draw_string(fuente, p2, rol, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#FF8C3C"))
	for i in CAMPEONES.size():
		var c := Vector2(derecha - (CAMPEONES.size() - 1 - i) * 18.0 - 5.0, size.y - 16)
		draw_circle(c, 5.0, Color("#26141C", 0.8))
		draw_circle(c, 3.5, Color("#FFECC4") if i == _indice else Color(1, 1, 1, 0.3))
