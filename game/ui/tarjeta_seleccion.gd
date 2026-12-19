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
	var r := Rect2(Vector2.ZERO, size)
	var fondo := Paleta.CREMA_SOL if seleccionada else Paleta.NUBE
	var subir := -6.0 if seleccionada else 0.0
	r.position.y += subir
	Hud.dibujar_caja(self, r, 26, fondo)
	if seleccionada:
		var borde := StyleBoxFlat.new()
		borde.draw_center = false
		borde.border_color = Paleta.CORAL
		borde.set_border_width_all(6)
		borde.set_corner_radius_all(30)
		borde.draw(get_canvas_item(), r.grow(5))
	match tipo:
		Tipo.PERSONAJE:
			_dibujar_personaje(r)
		Tipo.MAPA:
			_dibujar_mapa(r)
		Tipo.DIFICULTAD:
			_dibujar_dificultad(r)
		Tipo.MINI:
			_dibujar_mini(r)


## Retrato pequeño: el personaje sobre un círculo de su color y el nombre debajo.
func _dibujar_mini(r: Rect2) -> void:
	var centro := Vector2(size.x / 2.0, r.position.y + size.y * 0.42)
	var radio := minf(size.x, size.y) * 0.34
	var color := DibujoPersonajes.color_principal(id) if id != "" else Paleta.ROCA
	draw_circle(centro, radio + 4, Paleta.TINTA)
	draw_circle(centro, radio, color.lerp(Paleta.CIELO_CLARO, 0.55))
	draw_circle(centro + Vector2(0, radio * 0.75), radio * 0.62, Color(Paleta.MUSGO, 0.7))
	if id == "":
		_texto(Vector2(0, centro.y + 30), "?", 80, Paleta.CREMA_SOL, size.x)
	else:
		var e := radio / 40.0 * (1.08 if seleccionada else 1.0)
		e = minf(e, DibujoPersonajes.escala_para(id, radio * 1.9) * (1.08 if seleccionada else 1.0))
		var salto := -absf(sin(_t * 4.0)) * 3.0 if seleccionada else 0.0
		DibujoPersonajes.transformar(self, centro + Vector2(-2, radio * 0.62 + salto), 0.0, Vector2(e, e))
		DibujoPersonajes.dibujar(self, id, _t, 35.0, 0.0)
		draw_set_transform(Vector2.ZERO)
	var nombre := str(_datos.get("nombre", id)) if id != "" else Textos.t("ALEATORIO")
	_texto(Vector2(0, r.end.y - 16), nombre, 24, Paleta.TINTA, size.x)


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


func _dibujar_mapa(r: Rect2) -> void:
	var marco := Rect2(r.position + Vector2(14, 14), Vector2(size.x - 28, size.y - 80))
	draw_rect(marco.grow(3), Paleta.TINTA)
	if _vista:
		draw_texture_rect(_vista, marco, false)
	else:
		draw_rect(marco, Paleta.CIELO_DIA)
		_texto(Vector2(0, marco.position.y + marco.size.y / 2.0 + 40), "?", 110, Color.WHITE, size.x)
	var nombre := Textos.nombre_mapa(_datos) if id != "" else Textos.t("ALEATORIO")
	_texto(Vector2(0, r.end.y - 24), nombre, 28, Paleta.TINTA, size.x)


func _dibujar_dificultad(r: Rect2) -> void:
	var claves := ["FACIL", "NORMAL", "DIFICIL"]
	var colores := [Paleta.MUSGO, Paleta.ORO_ATARDECER, Paleta.CORAL]
	var c := Vector2(size.x / 2.0, r.position.y + 80)
	draw_circle(c, 52, Paleta.TINTA)
	draw_circle(c, 48, colores[nivel])
	# Estrellas según el nivel.
	for k in nivel + 1:
		var p := c + Vector2((k - nivel / 2.0) * 30.0, 0)
		_estrella(p, 14.0)
	_texto(Vector2(0, r.position.y + 176), Textos.t(claves[nivel]), 36, Paleta.TINTA, size.x)
	var lineas := _partir(Textos.t(claves[nivel] + "_DESC"), 21, size.x - 30)
	var y := r.position.y + 210
	for l in lineas:
		_texto(Vector2(0, y), l, 21, Paleta.ROCA, size.x)
		y += 26


func _estrella(c: Vector2, radio: float) -> void:
	var puntos := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := radio if i % 2 == 0 else radio * 0.45
		puntos.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(puntos, Color.WHITE)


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
## con la paleta del bioma.
static func vista_previa(id_mapa: String) -> ImageTexture:
	if _cache_vistas.has(id_mapa):
		return _cache_vistas[id_mapa]
	var mapa := Datos.mapa(id_mapa)
	var t := Terreno.generar(7, mapa)
	var paleta: Dictionary = mapa.get("paleta", {})
	var cielo_a := Color(str(paleta.get("cielo_arriba", "#5EA3B9")))
	var cielo_b := Color(str(paleta.get("cielo_abajo", "#C3D4CF")))
	var roca := Color(str(paleta.get("roca", "#675951")))
	var musgo := Color(str(paleta.get("musgo", "#7FB04A")))
	var escala := 8
	var w: int = t.ancho / escala
	var h: int = t.alto / escala
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var cielo := cielo_a.lerp(cielo_b, float(y) / h)
		for x in w:
			var solido := t.es_solido(x * escala, y * escala)
			if not solido:
				img.set_pixel(x, y, cielo)
			elif not t.es_solido(x * escala, (y - 1) * escala):
				img.set_pixel(x, y, musgo)
			else:
				img.set_pixel(x, y, roca)
	var tex := ImageTexture.create_from_image(img)
	_cache_vistas[id_mapa] = tex
	return tex
