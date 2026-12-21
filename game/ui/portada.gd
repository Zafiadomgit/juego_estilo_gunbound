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

const CAMPEONES := ["brasa", "lumen", "cirro", "coral", "raiz"]
## Cielo de cada campeón (carpeta de assets/mapas).
const CIELO := {"brasa": "ceniza", "lumen": "cristal", "cirro": "pradera", "coral": "pradera",
		"raiz": "pradera"}
const CAMBIO := 7.0
const FUNDIDO_HEROE := 0.4
const FUNDIDO_CIELO := 0.6
const CADA_DISPARO := 3.5
const DISPARO := 0.6

var fuente: Font
var _t: float = 0.0
var _indice: int = 0
var _desde_cambio: float = 0.0
## Campeón y cielo anteriores, para los fundidos.
var _anterior: int = -1
var _texturas: Dictionary = {}
var _brasas: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = 7
	for i in 40:
		_brasas.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf_range(0.6, 1.4)))


func _tex(ruta: String) -> Texture2D:
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[ruta]


func _process(delta: float) -> void:
	_t += delta
	_desde_cambio += delta
	if _desde_cambio >= CAMBIO:
		_siguiente()
	queue_redraw()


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
	_degradados()
	_dibujar_brasas(actual)
	var k_heroe := clampf(_desde_cambio / FUNDIDO_HEROE, 0.0, 1.0) if _anterior >= 0 else 1.0
	if k_heroe < 1.0:
		_heroe(CAMPEONES[_anterior], 1.0 - k_heroe, 0.0)
	_heroe(actual, k_heroe, _desde_cambio)
	_placa(actual)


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


## Pose grande del campeón, anclada abajo a la derecha.
func _heroe(id: String, alfa: float, tiempo: float) -> void:
	var disparando := fmod(tiempo, CADA_DISPARO) > CADA_DISPARO - DISPARO and tiempo > 1.0
	var tex := _tex("res://assets/portada/%s-%s.png" % [id, "disparo" if disparando else "reposo"])
	if tex == null:
		return
	var alto := size.y * 0.9
	var tam := tex.get_size() * (alto / tex.get_height())
	# Respira: se estira un poco en vertical desde los pies.
	var respira := 1.0 + sin(_t * TAU / 2.4) * 0.0075
	var sacudida := Vector2(sin(_t * 90.0), cos(_t * 70.0)) * 4.0 if disparando else Vector2.ZERO
	var deriva := -sin(_t * TAU / 20.0) * 4.0
	var pies := Vector2(size.x - 40.0 - tam.x * 0.5 + deriva, size.y + 20.0) + sacudida
	# Entra desde un poco a la derecha.
	pies.x += (1.0 - alfa) * 40.0
	draw_set_transform(pies, 0.0, Vector2(1.0, respira))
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
