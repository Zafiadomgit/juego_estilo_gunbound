class_name FichaPersonaje
extends Control
## Ficha grande del personaje elegido (pantalla de selección y de campeones):
## retrato animado en una ventana de cielo, nombre, rol, descripción, estadísticas y
## los dos ataques con su explicación. Se actualiza con `mostrar(id)`.
## Arriba del retrato está el selector de aspecto (skin): flechas para pasar de uno a
## otro; el elegido se guarda en `Config` y es el que se lleva a las partidas.

## Se emite al cambiar de aspecto (para el sonido del menú).
signal aspecto_cambiado(id: String, aspecto: String)

var fuente: Font
var _id: String = ""
var _datos: Dictionary = {}
var _t: float = 0.0
## Al cambiar de personaje, el retrato entra con un pequeño rebote.
var _entrada: float = 1.0
## Zonas táctiles de las flechas del selector de aspecto (se calculan al dibujar).
var _flecha_izq := Rect2()
var _flecha_der := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(evento: InputEvent) -> void:
	var toque := evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed \
			and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		toque = true
	if not toque or _id == "":
		return
	var pos: Vector2 = evento.position
	if _flecha_izq.grow(10).has_point(pos):
		_cambiar_aspecto(-1)
		accept_event()
	elif _flecha_der.grow(10).has_point(pos):
		_cambiar_aspecto(1)
		accept_event()


func _cambiar_aspecto(paso: int) -> void:
	var lista := Aspectos.ids(_id)
	if lista.size() < 2:
		return
	var i := lista.find(Config.aspecto(_id))
	i = posmod(i + paso, lista.size())
	Config.elegir_aspecto(_id, lista[i])
	_entrada = 0.4
	aspecto_cambiado.emit(_id, lista[i])


func mostrar(id: String) -> void:
	if id == _id:
		return
	_id = id
	_datos = Datos.personaje(id) if id != "" else {}
	_entrada = 0.0


func _process(delta: float) -> void:
	_t += delta
	_entrada = minf(_entrada + delta * 3.5, 1.0)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	Hud.dibujar_caja(self, r, 28, Paleta.CREMA_SOL)
	# Ventana del retrato.
	var ventana := Rect2(Vector2(20, 20), Vector2(230, size.y - 160))
	var color := DibujoPersonajes.color_principal(_id) if _id != "" else Paleta.ROCA
	_caja_redonda(ventana.grow(4), 22, Paleta.TINTA)
	_caja_redonda(ventana, 18, Paleta.CIELO_CLARO)
	# Rayos de sol detrás del personaje (color del personaje).
	var centro := ventana.get_center() + Vector2(0, -10)
	for k in 8:
		var a := _t * 0.2 + TAU * k / 8.0
		var rayo := PackedVector2Array([centro, centro + Vector2(cos(a - 0.12), sin(a - 0.12)) * 140.0,
				centro + Vector2(cos(a + 0.12), sin(a + 0.12)) * 140.0])
		var recorte := _recortar(rayo, ventana)
		if recorte.size() >= 3:
			draw_colored_polygon(recorte, Color(color, 0.16))
	# Montículo de hierba.
	var suelo := ventana.end.y - 34
	DibujoPersonajes.elipse(self, Vector2(ventana.get_center().x, suelo + 18), Vector2(100, 30), Paleta.TINTA)
	DibujoPersonajes.elipse(self, Vector2(ventana.get_center().x, suelo + 18), Vector2(96, 27), Paleta.MUSGO)
	DibujoPersonajes.elipse(self, Vector2(ventana.get_center().x + 8, suelo + 14), Vector2(70, 14), Paleta.MUSGO.lightened(0.2))
	if _id == "":
		_texto(Vector2(ventana.position.x, ventana.get_center().y + 30), "?", 130, Paleta.CREMA_SOL, ventana.size.x)
		_texto(Vector2(270, 74), Textos.t("ALEATORIO"), 46, Paleta.TINTA, -1, HORIZONTAL_ALIGNMENT_LEFT)
		_texto(Vector2(270, 112), Textos.t("ALEATORIO_DESC"), 22, Paleta.ROCA, -1, HORIZONTAL_ALIGNMENT_LEFT)
		return
	var rebote := 1.0 + sin(_entrada * PI) * 0.12
	var escala := 3.0 * rebote
	DibujoPersonajes.transformar(self, Vector2(ventana.get_center().x - 4, suelo + 10), 0.0, Vector2(escala, escala))
	DibujoPersonajes.dibujar(self, _id, _t, 35.0 + sin(_t * 1.2) * 12.0, 0.0)
	draw_set_transform(Vector2.ZERO)
	_selector_aspecto(ventana)
	# Nombre y rol.
	var x := 272.0
	_texto(Vector2(x, 66), str(_datos.get("nombre", _id)), 50, Paleta.TINTA, -1, HORIZONTAL_ALIGNMENT_LEFT)
	var rol := Textos.de_datos(_datos.get("rol", ""))
	var ancho_rol := fuente.get_string_size(rol, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0
	var pastilla := Rect2(Vector2(x, 82), Vector2(ancho_rol, 32))
	_caja_redonda(pastilla, 16, color)
	_texto(pastilla.position + Vector2(13, 23), rol, 20, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT)
	# Descripción.
	var y := 146.0
	for l in _partir(Textos.de_datos(_datos.get("descripcion", "")), 22, size.x - x - 24):
		_texto(Vector2(x, y), l, 22, Paleta.ROCA, -1, HORIZONTAL_ALIGNMENT_LEFT)
		y += 27
	# Estadísticas.
	y = maxf(y + 14, 214)
	_estadistica(x, y, Textos.t("VIDA"), (float(_datos["vida"]) - 700.0) / 450.0, Paleta.MUSGO)
	_estadistica(x, y + 32, Textos.t("MOVILIDAD"), float(_datos["combustible"]) / 170.0, Paleta.ORO_ATARDECER)
	_estadistica(x, y + 64, Textos.t("BLINDAJE"), float(_datos.get("blindaje", 0)) / 300.0, Paleta.AZUL_EQUIPO)
	# Ataques, a todo el ancho abajo.
	var ya := size.y - 166
	_ataque(Vector2(20, ya), _datos["disparo"], Partida.MODO_NORMAL)
	_ataque(Vector2(20, ya + 52), _datos["especial"], Partida.MODO_ESPECIAL)
	_ataque(Vector2(20, ya + 104), _datos["ulti"], Partida.MODO_ULTI)


## Pastilla con el nombre del aspecto, flechas a los lados y un punto por aspecto.
func _selector_aspecto(ventana: Rect2) -> void:
	var lista := Aspectos.ids(_id)
	if lista.size() < 2:
		_flecha_izq = Rect2()
		_flecha_der = Rect2()
		return
	var actual := Config.aspecto(_id)
	var caja := Rect2(ventana.position + Vector2(10, 10), Vector2(ventana.size.x - 20, 40))
	_caja_redonda(caja, 20, Color(Paleta.TINTA, 0.55))
	_texto(caja.position + Vector2(0, 21), Aspectos.nombre(_id, actual), 19, Paleta.CREMA_SOL, caja.size.x)
	var n := lista.size()
	for k in n:
		var punto := caja.position + Vector2(caja.size.x / 2.0 + (k - (n - 1) / 2.0) * 12.0, 32)
		draw_circle(punto, 3.5 if lista[k] == actual else 2.5,
				Paleta.CREMA_SOL if lista[k] == actual else Color(Paleta.CREMA_SOL, 0.45))
	_flecha_izq = Rect2(caja.position + Vector2(4, 4), Vector2(32, 32))
	_flecha_der = Rect2(caja.end - Vector2(36, 36), Vector2(32, 32))
	for r in [_flecha_izq, _flecha_der]:
		var c: Vector2 = (r as Rect2).get_center()
		var dir := -1.0 if r == _flecha_izq else 1.0
		draw_circle(c, 15, Paleta.CREMA_SOL)
		draw_colored_polygon(PackedVector2Array([c + Vector2(6 * dir, 0), c + Vector2(-4 * dir, -7),
				c + Vector2(-4 * dir, 7)]), Paleta.TINTA)


## Una fila de ataque: disparo normal (●), especial (★) o ulti (⚡, violeta).
func _ataque(pos: Vector2, datos: Dictionary, modo: int) -> void:
	var caja := Rect2(pos, Vector2(size.x - 40, 48))
	var fondos := [Paleta.NUBE, Paleta.CORAL.lerp(Paleta.CREMA_SOL, 0.75),
			Hud.BotonHud.COLOR_ULTI.lerp(Paleta.CREMA_SOL, 0.72)]
	var colores := [Paleta.ROCA, Paleta.CORAL, Hud.BotonHud.COLOR_ULTI]
	_caja_redonda(caja, 14, fondos[modo])
	var icono := pos + Vector2(28, 24)
	draw_circle(icono, 17, Paleta.TINTA)
	draw_circle(icono, 14, colores[modo])
	if modo == Partida.MODO_ULTI:
		# Rayo dibujado (la fuente no trae el símbolo ⚡).
		draw_colored_polygon(PackedVector2Array([icono + Vector2(3, -11), icono + Vector2(-6, 1),
				icono + Vector2(0, 1), icono + Vector2(-3, 11), icono + Vector2(7, -3),
				icono + Vector2(1, -3)]), Color.WHITE)
	else:
		_texto(icono + Vector2(-17, 8), ["●", "★"][modo], 20, Color.WHITE, 34)
	var nombre := Textos.nombre_ataque(datos)
	if modo == Partida.MODO_ESPECIAL:
		nombre += "  ·  " + Textos.t("RECARGA", [int(datos.get("enfriamiento_turnos", 0))])
	elif modo == Partida.MODO_ULTI:
		nombre = Textos.t("ULTI").to_upper() + ": " + nombre
	_texto(pos + Vector2(56, 20), nombre, 21, Paleta.TINTA, -1, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(pos + Vector2(56, 41), Textos.de_datos(datos.get("descripcion", "")), 18, Paleta.ROCA,
			caja.size.x - 66, HORIZONTAL_ALIGNMENT_LEFT)


func _estadistica(x: float, y: float, nombre: String, k: float, color: Color) -> void:
	_texto(Vector2(x, y), nombre, 19, Paleta.ROCA, -1, HORIZONTAL_ALIGNMENT_LEFT)
	var barra := Rect2(Vector2(x + 118, y - 15), Vector2(size.x - x - 142, 16))
	_caja_redonda(barra.grow(2.5), 9, Paleta.TINTA)
	_caja_redonda(barra, 7, Paleta.ROCA_SOMBRA.lerp(Paleta.ROCA, 0.3))
	var lleno := Rect2(barra.position, Vector2(barra.size.x * clampf(k, 0.06, 1.0), barra.size.y))
	_caja_redonda(lleno, 7, color)
	draw_rect(Rect2(lleno.position + Vector2(4, 2), Vector2(maxf(lleno.size.x - 8, 0), 4)), Color(Color.WHITE, 0.3))


func _caja_redonda(r: Rect2, radio: int, color: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(radio)
	estilo.draw(get_canvas_item(), r)


func _texto(pos: Vector2, cadena: String, tam: int, color: Color, ancho: float = -1.0,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(fuente, pos, cadena, alineacion, ancho, tam, color)


## Recorta un triángulo (rayo de sol) al rectángulo de la ventana.
func _recortar(poligono: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var caja := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var partes := Geometry2D.intersect_polygons(poligono, caja)
	return partes[0] if not partes.is_empty() else PackedVector2Array()


func _partir(texto: String, tam: int, ancho: float) -> PackedStringArray:
	var lineas := PackedStringArray()
	var actual := ""
	for palabra in texto.split(" "):
		var prueba := palabra if actual == "" else actual + " " + palabra
		if fuente.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho and actual != "":
			lineas.append(actual)
			actual = palabra
		else:
			actual = prueba
	if actual != "":
		lineas.append(actual)
	return lineas
