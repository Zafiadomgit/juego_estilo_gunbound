class_name Estilo
## Estilo "Skyfire" de la interfaz (v0.7.1): paneles de cristal oscuro con filo de
## oro, textos claros con sombra y acentos de color por pieza. Sustituye a las cajas
## crema de las pantallas de selección y del HUD de combate, que se perdían sobre los
## fondos pintados y parecían de plantilla. Todo dibujado por código (sin texturas).

const FONDO := Color("#141B2E")
const FONDO_ALTO := Color("#26314F")
const FILO := Color("#E9B44C")
const FILO_OSCURO := Color("#7A5420")
const TEXTO := Color("#F6EEDD")
const TEXTO_SUAVE := Color("#A9B4CF")
const SOMBRA := Color(0.02, 0.03, 0.08, 0.45)
const PISTA := Color("#0B1020")


## Panel de cristal oscuro: sombra, degradado vertical, brillo arriba y doble filo
## (oro oscuro fuera, oro claro dentro). `acento` tiñe el filo (equipo, selección…).
static func panel(ci: CanvasItem, r: Rect2, radio: float = 18.0, acento: Color = FILO,
		alfa: float = 0.88, grosor: float = 3.0) -> void:
	var rid := ci.get_canvas_item()
	var sombra := StyleBoxFlat.new()
	sombra.bg_color = SOMBRA
	sombra.set_corner_radius_all(int(radio + 2))
	sombra.draw(rid, Rect2(r.position + Vector2(0, 6), r.size))
	var base := StyleBoxFlat.new()
	base.bg_color = Color(FONDO, alfa)
	base.set_corner_radius_all(int(radio))
	base.border_color = acento.darkened(0.45)
	base.set_border_width_all(int(grosor + 1))
	base.draw(rid, r)
	# Degradado: la mitad de arriba más clara (cristal iluminado desde arriba).
	var alto := StyleBoxFlat.new()
	alto.bg_color = Color(FONDO_ALTO, alfa * 0.55)
	alto.set_corner_radius_all(int(radio - grosor))
	alto.corner_radius_bottom_left = int(radio * 0.4)
	alto.corner_radius_bottom_right = int(radio * 0.4)
	var dentro := r.grow(-grosor - 1)
	alto.draw(rid, Rect2(dentro.position, Vector2(dentro.size.x, dentro.size.y * 0.5)))
	# Filo claro interior.
	var filo := StyleBoxFlat.new()
	filo.draw_center = false
	filo.border_color = Color(acento, 0.9)
	filo.set_border_width_all(int(maxf(1.0, grosor - 1.0)))
	filo.set_corner_radius_all(int(radio - 2))
	filo.draw(rid, r.grow(-2))
	# Línea de brillo arriba.
	ci.draw_line(r.position + Vector2(radio, grosor + 3), Vector2(r.end.x - radio, r.position.y + grosor + 3),
			Color(1, 1, 1, 0.12), 2.0)


## StyleBox equivalente (para PanelContainer y Button). No lleva el degradado.
static func estilo_panel(radio: int = 22, acento: Color = FILO, fondo: Color = FONDO,
		alfa: float = 0.92, margen: int = 24) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = Color(fondo, alfa)
	e.set_corner_radius_all(radio)
	e.border_color = acento
	e.set_border_width_all(3)
	e.shadow_color = SOMBRA
	e.shadow_size = 8
	e.shadow_offset = Vector2(0, 6)
	e.set_content_margin_all(margen)
	return e


## Botón redondo de cristal (controles del HUD): disco oscuro, aro de oro y brillo.
static func boton_redondo(ci: CanvasItem, c: Vector2, radio: float, cara: Color = FONDO,
		acento: Color = FILO, apagado: bool = false) -> void:
	var aro := acento if not apagado else acento.lerp(TEXTO_SUAVE, 0.7).darkened(0.3)
	ci.draw_circle(c + Vector2(0, 5), radio, SOMBRA)
	ci.draw_circle(c, radio, aro.darkened(0.5))
	ci.draw_circle(c, radio - 2.0, aro)
	ci.draw_circle(c, radio - 5.0, cara.darkened(0.25) if not apagado else Color(FONDO, 0.8))
	ci.draw_circle(c + Vector2(0, -radio * 0.12), radio - 8.0, cara.lightened(0.08) if not apagado else Color(FONDO_ALTO, 0.7))
	ci.draw_arc(c, radio - 9.0, PI * 1.15, PI * 1.85, 20, Color(1, 1, 1, 0.16), 3.0, true)


## Pastilla brillante de color (botón principal): contorno oscuro, cara de color,
## mitad de arriba más clara y canto inferior más oscuro.
static func pastilla(ci: CanvasItem, r: Rect2, color: Color, hundido: bool = false) -> void:
	var rid := ci.get_canvas_item()
	var radio := int(r.size.y / 2.0)
	var dy := 3.0 if hundido else 0.0
	var e := StyleBoxFlat.new()
	e.set_corner_radius_all(radio)
	e.bg_color = SOMBRA
	e.draw(rid, Rect2(r.position + Vector2(0, 7), r.size))
	e.bg_color = color.darkened(0.55)
	e.draw(rid, r.grow(2))
	e.bg_color = color.darkened(0.25)
	e.draw(rid, Rect2(r.position + Vector2(0, dy), r.size))
	e.bg_color = color
	e.draw(rid, Rect2(r.position + Vector2(3, 3 + dy), r.size - Vector2(6, 10)))
	e.bg_color = color.lightened(0.18)
	e.set_corner_radius_all(int(radio * 0.8))
	e.draw(rid, Rect2(r.position + Vector2(10, 6 + dy), Vector2(r.size.x - 20, r.size.y * 0.34)))


## Texto claro con sombra dura y contorno (se lee sobre cualquier fondo).
static func texto(ci: CanvasItem, fuente: Font, pos: Vector2, cadena: String, tam: int,
		color: Color = TEXTO, ancho: float = -1.0,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, contorno: int = 0) -> void:
	ci.draw_string(fuente, pos + Vector2(0, maxf(2.0, tam * 0.08)), cadena, alineacion, ancho, tam, SOMBRA)
	if contorno > 0:
		ci.draw_string_outline(fuente, pos, cadena, alineacion, ancho, tam, contorno, Color("#0B1020"))
	ci.draw_string(fuente, pos, cadena, alineacion, ancho, tam, color)


## Barra con pista hundida, relleno redondeado y brillo. `k` en 0..1.
static func barra(ci: CanvasItem, r: Rect2, k: float, color: Color, minimo: float = 0.0) -> void:
	var rid := ci.get_canvas_item()
	var radio := int(r.size.y / 2.0)
	var e := StyleBoxFlat.new()
	e.set_corner_radius_all(radio + 2)
	e.bg_color = Color("#05070F")
	e.draw(rid, r.grow(2))
	e.set_corner_radius_all(radio)
	e.bg_color = PISTA.lightened(0.06)
	e.draw(rid, r)
	var kk := clampf(k, 0.0, 1.0)
	if kk <= 0.0 and minimo <= 0.0:
		return
	kk = maxf(kk, minimo)
	var lleno := Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * kk), r.size.y))
	e.bg_color = color
	e.draw(rid, lleno)
	if r.size.y >= 8.0:
		e.bg_color = Color(1, 1, 1, 0.28)
		e.set_corner_radius_all(int(radio * 0.6))
		e.draw(rid, Rect2(lleno.position + Vector2(3, 2), Vector2(maxf(0.0, lleno.size.x - 6), r.size.y * 0.32)))


## Fondo de las pantallas de menú: velo oscuro con viñeta, para que los paneles y los
## títulos destaquen sobre el cielo pintado.
class Velo extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.04, 0.06, 0.14, 0.38))
		# Franja superior más oscura detrás del título y viñeta abajo.
		for k in 12:
			var a := 0.035 * (12 - k) / 12.0
			draw_rect(Rect2(0, k * 10.0, size.x, 10.0), Color(0.02, 0.03, 0.08, a * 3.0))
			draw_rect(Rect2(0, size.y - (k + 1) * 14.0, size.x, 14.0), Color(0.02, 0.03, 0.08, a * 4.0))
