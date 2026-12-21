class_name TarjetaSeleccion
extends Control
## Tarjeta táctil de las pantallas de selección: personaje (retrato animado y barras
## de estadísticas), mapa (vista previa del terreno real) o dificultad.
## Todo dibujado por código con la paleta del juego.

signal elegida

## MINI = retrato pequeño de la cuadrícula de personajes (la ficha grande va aparte).
enum Tipo { PERSONAJE, MAPA, DIFICULTAD, MINI }

var tipo: Tipo = Tipo.PERSONAJE
## Id del personaje o del mapa ("" = aleatorio), o nivel de dificultad (0..2).
var id: String = ""
var nivel: int = 0
var seleccionada: bool = false
var fuente: Font

var _datos: Dictionary = {}
var _t: float = 0.0
var _vista: ImageTexture

## Vistas previas de mapas ya calculadas (generarlas cuesta unos milisegundos).
static var _cache_vistas: Dictionary = {}


func configurar(p_tipo: Tipo, p_id: String, p_fuente: Font) -> void:
	tipo = p_tipo
	id = p_id
	fuente = p_fuente
	mouse_filter = Control.MOUSE_FILTER_STOP
	if (tipo == Tipo.PERSONAJE or tipo == Tipo.MINI) and id != "":
		_datos = Datos.personaje(id)
	elif tipo == Tipo.MAPA and id != "":
		_datos = Datos.mapa(id)
		_vista = vista_previa(id)
	elif tipo == Tipo.DIFICULTAD:
		nivel = int(id)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		elegida.emit()
		accept_event()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Estilo Skyfire (v0.7.1): cristal oscuro con filo de oro; la elegida sube, se
	# agranda un poco y su filo brilla con el color de acento.
	var r := Rect2(Vector2.ZERO, size)
	var acento := _acento()
	if seleccionada:
		var pulso := 0.5 + 0.5 * sin(_t * 4.0)
		r = r.grow(4)
		r.position.y -= 6
		var halo := StyleBoxFlat.new()
		halo.bg_color = Color(acento, 0.22 + 0.12 * pulso)
		halo.set_corner_radius_all(30)
		halo.draw(get_canvas_item(), r.grow(8))
	Estilo.panel(self, r, 22, acento if seleccionada else Estilo.FILO_OSCURO.lightened(0.25),
			0.9, 4.0 if seleccionada else 3.0)
	match tipo:
		Tipo.PERSONAJE:
			_dibujar_personaje(r)
		Tipo.MAPA:
			_dibujar_mapa(r)
		Tipo.DIFICULTAD:
			_dibujar_dificultad(r)
		Tipo.MINI:
			_dibujar_mini(r)
	if seleccionada and tipo != Tipo.DIFICULTAD:
		# Marca de elegida arriba a la derecha.
		var c := Vector2(r.end.x - 20, r.position.y + 20)
		draw_circle(c, 15, Estilo.FONDO)
		draw_circle(c, 12, acento)
		draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1, 5), c + Vector2(7, -5)]),
				Color.WHITE, 3.5, true)


## Color de acento de la tarjeta (el de la dificultad, el del campeón u oro).
func _acento() -> Color:
	match tipo:
		Tipo.DIFICULTAD:
			return COLORES_NIVEL[nivel]
		Tipo.MINI, Tipo.PERSONAJE:
			return DibujoPersonajes.color_principal(id).lightened(0.15) if id != "" else Estilo.FILO
	return Estilo.FILO


const COLORES_NIVEL := [Color("#6FCF5A"), Color("#F2B84B"), Color("#F0604A")]


## Retrato de la cuadrícula: el campeón sobre un resplandor de su color, con el
## nombre en una placa abajo.
func _dibujar_mini(r: Rect2) -> void:
	var interior := r.grow(-7)
	var color := DibujoPersonajes.color_principal(id) if id != "" else Estilo.TEXTO_SUAVE
	var centro := Vector2(interior.get_center().x, interior.position.y + interior.size.y * 0.44)
	# Resplandor radial (anillos concéntricos) y suelo.
	for k in 6:
		draw_circle(centro, interior.size.x * (0.5 - k * 0.06), Color(color, 0.07 + k * 0.025))
	DibujoPersonajes.elipse(self, Vector2(centro.x, interior.end.y - 50), Vector2(interior.size.x * 0.36, 9),
			Color(0, 0, 0, 0.35))
	if id == "":
		Estilo.texto(self, fuente, Vector2(interior.position.x, centro.y + 34), "?", 92, Estilo.TEXTO,
				interior.size.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
	else:
		var alto_hueco := interior.size.y * 0.66
		var e := DibujoPersonajes.escala_para(id, alto_hueco) * (1.06 if seleccionada else 1.0)
		var salto := -absf(sin(_t * 4.0)) * 4.0 if seleccionada else 0.0
		DibujoPersonajes.transformar(self, Vector2(centro.x - 2, interior.end.y - 50 + salto), 0.0, Vector2(e, e))
		DibujoPersonajes.dibujar(self, id, _t, 35.0, 0.0)
		draw_set_transform(Vector2.ZERO)
	# Placa del nombre.
	var placa := Rect2(Vector2(interior.position.x, interior.end.y - 38), Vector2(interior.size.x, 38))
	var e2 := StyleBoxFlat.new()
	e2.bg_color = Color(Estilo.PISTA, 0.85)
	e2.corner_radius_bottom_left = 16
	e2.corner_radius_bottom_right = 16
	e2.draw(get_canvas_item(), placa)
	draw_rect(Rect2(placa.position, Vector2(placa.size.x, 3)), Color(color.lightened(0.2), 0.9))
	var nombre := str(_datos.get("nombre", id)) if id != "" else Textos.t("ALEATORIO")
	Estilo.texto(self, fuente, Vector2(placa.position.x, placa.end.y - 11), nombre, 22,
			Estilo.TEXTO, placa.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _texto(pos: Vector2, cadena: String, tam: int, color: Color, ancho: float = -1.0,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(fuente, pos, cadena, alineacion, ancho, tam, color)


func _dibujar_personaje(r: Rect2) -> void:
	if id == "":
		_texto(Vector2(0, r.position.y + r.size.y / 2.0 + 30), "?", 120, Paleta.ROCA, size.x)
		_texto(Vector2(0, r.end.y - 30), Textos.t("ALEATORIO"), 28, Paleta.TINTA, size.x)
		return
	# Retrato: el mismo dibujo del combate, a escala 2,4, sobre un círculo de cielo.
	var centro := Vector2(size.x / 2.0, r.position.y + 112)
	draw_circle(centro, 84, Paleta.TINTA)
	draw_circle(centro, 80, Paleta.CIELO_CLARO)
	draw_circle(centro + Vector2(0, 60), 60, Color(Paleta.MUSGO, 0.6))
	var e := minf(2.3, DibujoPersonajes.escala_para(id, 176.0))
	DibujoPersonajes.transformar(self, centro + Vector2(-6, 54), 0.0, Vector2(e, e))
	DibujoPersonajes.dibujar(self, id, _t, 40.0 + sin(_t * 1.5) * 10.0, 0.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var y := r.position.y + 228
	_texto(Vector2(0, y), str(_datos.get("nombre", id)), 36, Paleta.TINTA, size.x)
	y += 30
	var desc := Textos.de_datos(_datos.get("descripcion", ""))
	var lineas := _partir(desc, 22, size.x - 36)
	for l in lineas:
		_texto(Vector2(0, y), l, 19, Paleta.ROCA, size.x)
		y += 23
	# Barras de estadísticas (relativas al rango de los tres personajes).
	y = r.end.y - 154
	_estadistica(y, Textos.t("VIDA"), (float(_datos["vida"]) - 700.0) / 450.0, Paleta.MUSGO)
	_estadistica(y + 28, Textos.t("MOVILIDAD"), float(_datos["combustible"]) / 170.0, Paleta.ORO_ATARDECER)
	_estadistica(y + 56, Textos.t("BLINDAJE"), float(_datos.get("blindaje", 0)) / 300.0, Paleta.AZUL_EQUIPO)
	# Ataques.
	var disparo := Textos.nombre_ataque(_datos["disparo"])
	var especial := Textos.nombre_ataque(_datos["especial"])
	var ulti := Textos.nombre_ataque(_datos["ulti"])
	_texto(Vector2(18, r.end.y - 56), "● " + disparo, 18, Paleta.TINTA, size.x - 36, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(Vector2(18, r.end.y - 34), "★ " + especial, 18, Paleta.CORAL.darkened(0.15), size.x - 36, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(Vector2(18, r.end.y - 12), "◆ " + ulti, 18, Hud.BotonHud.COLOR_ULTI.darkened(0.2), size.x - 36, HORIZONTAL_ALIGNMENT_LEFT)


func _estadistica(y: float, nombre: String, k: float, color: Color) -> void:
	_texto(Vector2(18, y), nombre, 17, Paleta.ROCA, -1, HORIZONTAL_ALIGNMENT_LEFT)
	var barra := Rect2(Vector2(128, y - 13), Vector2(size.x - 146, 14))
	draw_rect(barra.grow(2), Paleta.TINTA)
	draw_rect(barra, Paleta.ROCA_SOMBRA.lerp(Paleta.ROCA, 0.3))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(k, 0.05, 1.0), barra.size.y)), color)


## Mapa: la ilustración pintada del bioma con el relieve real del mapa delante, y el
## nombre en una franja oscura abajo.
func _dibujar_mapa(r: Rect2) -> void:
	var marco := r.grow(-7)
	var imagen := Rect2(marco.position, Vector2(marco.size.x, marco.size.y - 46))
	var pintado := _fondo_mapa()
	if pintado:
		# "Cubrir": recorte central de la ilustración con la proporción del hueco.
		var t := pintado.get_size()
		var k := maxf(imagen.size.x / t.x, imagen.size.y / t.y)
		var trozo := Rect2((t - imagen.size / k) / 2.0, imagen.size / k)
		draw_texture_rect_region(pintado, imagen, trozo)
		if _vista:
			# Relieve del mapa (cielo transparente) apoyado abajo.
			var h := imagen.size.x * _vista.get_size().y / _vista.get_size().x * 0.5
			var zona := Rect2(Vector2(imagen.position.x, imagen.end.y - h), Vector2(imagen.size.x, h))
			# Contorno claro (la silueta desplazada) y el relieve encima.
			draw_texture_rect(_vista, Rect2(zona.position - Vector2(0, 2), zona.size), false, Color(2, 2, 2, 0.55))
			draw_texture_rect(_vista, zona, false)
	else:
		draw_rect(imagen, Estilo.FONDO_ALTO)
		for k in 5:
			draw_circle(imagen.get_center(), imagen.size.y * (0.5 - k * 0.08), Color(Estilo.FILO, 0.04 + k * 0.02))
		Estilo.texto(self, fuente, Vector2(imagen.position.x, imagen.get_center().y + 36), "?", 100,
				Estilo.TEXTO, imagen.size.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
	# Franja del nombre.
	var franja := Rect2(Vector2(marco.position.x, imagen.end.y), Vector2(marco.size.x, marco.end.y - imagen.end.y))
	var e := StyleBoxFlat.new()
	e.bg_color = Color(Estilo.PISTA, 0.92)
	e.corner_radius_bottom_left = 16
	e.corner_radius_bottom_right = 16
	e.draw(get_canvas_item(), franja)
	draw_rect(Rect2(franja.position, Vector2(franja.size.x, 3)), Color(_acento(), 0.8))
	var nombre := Textos.nombre_mapa(_datos) if id != "" else Textos.t("ALEATORIO")
	Estilo.texto(self, fuente, Vector2(franja.position.x, franja.end.y - 13), nombre, 26, Estilo.TEXTO,
			franja.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _fondo_mapa() -> Texture2D:
	if id == "":
		return null
	var carpeta: String = Fondo.CARPETAS.get(str(_datos.get("ambiente", "polen")), "pradera")
	return ArteHud.textura("res://assets/mapas/%s/fondo.jpg" % carpeta)


## Dificultad: medallón con estrellas del color del nivel, nombre, descripción y la
## recompensa de experiencia del pase (más dificultad, más XP).
func _dibujar_dificultad(r: Rect2) -> void:
	var claves := ["FACIL", "NORMAL", "DIFICIL"]
	var color: Color = COLORES_NIVEL[nivel]
	var interior := r.grow(-7)
	# Cabecera con degradado del color del nivel.
	var cab := Rect2(interior.position, Vector2(interior.size.x, 150))
	for k in 10:
		var e := StyleBoxFlat.new()
		e.bg_color = Color(color, 0.05 + 0.025 * (10 - k))
		e.corner_radius_top_left = 16
		e.corner_radius_top_right = 16
		e.draw(get_canvas_item(), Rect2(cab.position, Vector2(cab.size.x, cab.size.y * (1.0 - k * 0.08))))
	var c := Vector2(interior.get_center().x, cab.position.y + 78)
	var giro := _t * (0.4 + nivel * 0.3)
	# Rayos alrededor del medallón.
	for k in 12:
		var a := giro + TAU * k / 12.0
		draw_line(c + Vector2(cos(a), sin(a)) * 50.0, c + Vector2(cos(a), sin(a)) * 66.0, Color(color, 0.35), 4.0, true)
	draw_circle(c, 50, color.darkened(0.55))
	draw_circle(c, 46, color.darkened(0.1))
	draw_circle(c + Vector2(0, -6), 38, color)
	for k in nivel + 1:
		# Con tres estrellas, la del medio un poco más alta (corona).
		var alta := 6.0 if nivel == 2 and k == 1 else 0.0
		var p := c + Vector2((k - nivel / 2.0) * 28.0, 2.0 - alta)
		_estrella(p + Vector2(0, 2), 15.0, Color(0, 0, 0, 0.35))
		_estrella(p, 15.0, Color.WHITE)
	Estilo.texto(self, fuente, Vector2(interior.position.x, cab.end.y + 40), Textos.t(claves[nivel]).to_upper(), 36,
			color.lightened(0.25), interior.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var y := cab.end.y + 76
	for l in _partir(Textos.t(claves[nivel] + "_DESC"), 20, interior.size.x - 36):
		Estilo.texto(self, fuente, Vector2(interior.position.x, y), l, 20, Estilo.TEXTO_SUAVE,
				interior.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		y += 26
	# Recompensa de experiencia del pase.
	var xp := Textos.t("XP_POR", [PaseBatalla.XP_VICTORIA[nivel]])
	var chip := Rect2(Vector2(interior.position.x + 26, interior.end.y - 54), Vector2(interior.size.x - 52, 40))
	var e2 := StyleBoxFlat.new()
	e2.bg_color = Color(color, 0.22)
	e2.border_color = Color(color, 0.8)
	e2.set_border_width_all(2)
	e2.set_corner_radius_all(20)
	e2.draw(get_canvas_item(), chip)
	Estilo.texto(self, fuente, Vector2(chip.position.x, chip.end.y - 12), xp, 20, Estilo.TEXTO,
			chip.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _estrella(c: Vector2, radio: float, color: Color = Color.WHITE) -> void:
	var puntos := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := radio if i % 2 == 0 else radio * 0.45
		puntos.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(puntos, color)


## Parte un texto en líneas que quepan en `ancho` píxeles.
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


## Vista previa del mapa: el terreno real (semilla fija) reducido 8 veces y pintado
## con la paleta del bioma; el cielo queda transparente (va sobre la ilustración).
static func vista_previa(id_mapa: String) -> ImageTexture:
	if _cache_vistas.has(id_mapa):
		return _cache_vistas[id_mapa]
	var mapa := Datos.mapa(id_mapa)
	var t := Terreno.generar(7, mapa)
	var paleta: Dictionary = mapa.get("paleta", {})
	var roca := Color(str(paleta.get("roca", "#675951")))
	var musgo := Color(str(paleta.get("musgo", "#7FB04A")))
	var escala := 8
	var w: int = t.ancho / escala
	var h: int = t.alto / escala
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var cielo := Color(0, 0, 0, 0)
		for x in w:
			var solido := t.es_solido(x * escala, y * escala)
			if not solido:
				img.set_pixel(x, y, cielo)
			elif not t.es_solido(x * escala, (y - 2) * escala):
				img.set_pixel(x, y, musgo)
			else:
				# Roca más oscura cuanto más abajo (da volumen a la silueta).
				img.set_pixel(x, y, roca.darkened(0.45 * float(y) / h))
	var tex := ImageTexture.create_from_image(img)
	_cache_vistas[id_mapa] = tex
	return tex
