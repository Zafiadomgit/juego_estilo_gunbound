class_name PantallaPase
extends Control
## Pantalla del pase de temporada (v0.7.1): nivel y experiencia arriba, y debajo la
## pista de niveles que se desliza en horizontal, con la recompensa libre encima de
## la línea y la dorada debajo. Tocar una recompensa lista la reclama.

signal reclamada

var fuente: Font
var _resumen: Control
var _scroll: ScrollContainer
var _pista: Pista


func _ready() -> void:
	PaseBatalla.cargar()
	_resumen = Resumen.new()
	_resumen.pantalla = self
	_resumen.position = Vector2(40, 0)
	_resumen.size = Vector2(1200, 120)
	add_child(_resumen)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 138)
	_scroll.size = Vector2(1280, 420)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_pista = Pista.new()
	_pista.pantalla = self
	_pista.custom_minimum_size = Vector2(80 + PaseBatalla.nivel_max() * Pista.ANCHO + 60, 410)
	_scroll.add_child(_pista)
	# Empieza mostrando el nivel actual (un poco a la izquierda del centro).
	_scroll.set_deferred("scroll_horizontal", maxi(0, int(PaseBatalla.nivel() * Pista.ANCHO - 400)))


func _process(_delta: float) -> void:
	_resumen.queue_redraw()
	_pista.queue_redraw()


## Dibuja el icono de una recompensa centrado en `c`, cabiendo en `lado` px.
static func dibujar_recompensa(ci: CanvasItem, r: Dictionary, c: Vector2, lado: float, t: float) -> void:
	match str(r.get("tipo", "")):
		"chispas":
			# Tres gemas de fuego.
			for k in 3:
				var p := c + Vector2((k - 1) * lado * 0.24, (absf(k - 1) * 0.1 - 0.02) * lado)
				_gema(ci, p, lado * (0.2 if k == 1 else 0.15), Color("#FFB347"))
			var brillo := 0.5 + 0.5 * sin(t * 3.0)
			_destello(ci, c + Vector2(lado * 0.22, -lado * 0.22), lado * 0.08 * (0.6 + brillo * 0.6))
		"aspecto":
			var id := str(r["campeon"])
			var e := DibujoPersonajes.escala_para(id, lado * 0.95)
			DibujoPersonajes.transformar(ci, c + Vector2(0, lado * 0.46), 0.0, Vector2(e, e))
			DibujoPersonajes.dibujar(ci, id, t, 35.0, 0.0, 1.0, 0.0, str(r["aspecto"]))
			ci.draw_set_transform(Vector2.ZERO)
		"emblema":
			var colores := {"llama": Color("#FF7A3A"), "pluma": Color("#7FC8F0"), "bellota": Color("#9BC45A"),
					"farol": Color("#FFD45A"), "concha": Color("#F08A9A"), "corona": Color("#E9B44C")}
			var col: Color = colores.get(str(r.get("id", "")), Estilo.FILO)
			var s := lado * 0.42
			var escudo := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.85, -s * 0.6),
					c + Vector2(s * 0.7, s * 0.3), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.3),
					c + Vector2(-s * 0.85, -s * 0.6)])
			var borde := PackedVector2Array()
			for q in escudo:
				borde.append(c + (q - c) * 1.15)
			ci.draw_colored_polygon(borde, Estilo.FILO_OSCURO)
			ci.draw_colored_polygon(escudo, col.darkened(0.2))
			ci.draw_circle(c + Vector2(0, -s * 0.1), s * 0.38, col.lightened(0.25))
			ci.draw_circle(c + Vector2(-s * 0.1, -s * 0.22), s * 0.12, Color(1, 1, 1, 0.6))
		"titulo":
			# Pergamino con cintas.
			var w := lado * 0.86
			var h := lado * 0.34
			var caja := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
			for lado_x in [-1.0, 1.0]:
				var x0: float = c.x + lado_x * w * 0.5
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, c.y - h * 0.2),
						Vector2(x0 + lado_x * h * 0.7, c.y - h * 0.1), Vector2(x0 + lado_x * h * 0.45, c.y + h * 0.25),
						Vector2(x0 + lado_x * h * 0.7, c.y + h * 0.6), Vector2(x0, c.y + h * 0.5)]), Paleta.CORAL.darkened(0.3))
			ci.draw_rect(caja.grow(3), Estilo.FILO_OSCURO)
			ci.draw_rect(caja, Color("#F3E4CB"))
			for k in 3:
				ci.draw_line(caja.position + Vector2(w * 0.15, h * (0.3 + k * 0.2)),
						caja.position + Vector2(w * (0.85 - k * 0.12), h * (0.3 + k * 0.2)), Color("#B89A72"), 2.0)
		"marco":
			var colores_m := {"bronce": Color("#C27A42"), "plata": Color("#C9D2DE"), "oro": Color("#F2C14E"),
					"brasa": Color("#FF6A2A")}
			var col_m: Color = colores_m.get(str(r.get("id", "")), Estilo.FILO)
			var caja_m := Rect2(c - Vector2(lado, lado) * 0.36, Vector2(lado, lado) * 0.72)
			var e2 := StyleBoxFlat.new()
			e2.draw_center = false
			e2.set_border_width_all(int(lado * 0.09))
			e2.set_corner_radius_all(int(lado * 0.14))
			e2.border_color = col_m.darkened(0.35)
			e2.draw(ci.get_canvas_item(), caja_m.grow(2))
			e2.border_color = col_m
			e2.draw(ci.get_canvas_item(), caja_m)
			for q in [caja_m.position, Vector2(caja_m.end.x, caja_m.position.y), caja_m.end,
					Vector2(caja_m.position.x, caja_m.end.y)]:
				_gema(ci, q, lado * 0.07, col_m.lightened(0.3))


static func _gema(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var forma := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, -r * 0.25),
			c + Vector2(0, r), c + Vector2(-r * 0.8, -r * 0.25)])
	var borde := PackedVector2Array()
	for q in forma:
		borde.append(c + (q - c) * 1.25)
	ci.draw_colored_polygon(borde, color.darkened(0.6))
	ci.draw_colored_polygon(forma, color)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, -r * 0.25),
			c + Vector2(0, -r * 0.1)]), color.lightened(0.4))


static func _destello(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 2), c + Vector2(r * 0.4, -r * 0.4),
			c + Vector2(r * 2, 0), c + Vector2(r * 0.4, r * 0.4), c + Vector2(0, r * 2),
			c + Vector2(-r * 0.4, r * 0.4), c + Vector2(-r * 2, 0), c + Vector2(-r * 0.4, -r * 0.4)]), Color.WHITE)


## Cabecera de la pantalla: medallón de nivel, barra de XP, chispas y el Pase Dorado.
class Resumen extends Control:
	var pantalla: PantallaPase

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f := pantalla.fuente
		var t := Time.get_ticks_msec() / 1000.0
		Estilo.panel(self, Rect2(Vector2.ZERO, Vector2(760, 118)), 22)
		# Medallón de nivel.
		var c := Vector2(72, 59)
		for k in 10:
			var a := t * 0.5 + TAU * k / 10.0
			draw_line(c + Vector2(cos(a), sin(a)) * 44.0, c + Vector2(cos(a), sin(a)) * 54.0, Color(Estilo.FILO, 0.4), 4.0)
		draw_circle(c, 44, Estilo.FILO_OSCURO)
		draw_circle(c, 40, Estilo.FILO)
		draw_circle(c, 34, Color("#2A1E10"))
		Estilo.texto(self, f, c + Vector2(-40, 14), str(PaseBatalla.nivel()), 38, Estilo.FILO, 80,
				HORIZONTAL_ALIGNMENT_CENTER)
		var nombre_t := Textos.de_datos(PaseBatalla.datos().get("nombre", ""))
		Estilo.texto(self, f, Vector2(140, 40), Textos.t("TEMPORADA_N", [int(PaseBatalla.datos().get("temporada", 1))])
				+ " · " + nombre_t, 24, Estilo.TEXTO)
		var tope := PaseBatalla.nivel() >= PaseBatalla.nivel_max()
		var txt_xp := Textos.t("PASE_COMPLETO") if tope else "%d / %d XP" % [PaseBatalla.xp % PaseBatalla.xp_por_nivel(),
				PaseBatalla.xp_por_nivel()]
		Estilo.barra(self, Rect2(140, 60, 440, 22), PaseBatalla.progreso(), Color("#F2B84B"))
		Estilo.texto(self, f, Vector2(140, 104), Textos.t("NIVEL_N", [mini(PaseBatalla.nivel() + 1, PaseBatalla.nivel_max())])
				if not tope else "", 18, Estilo.TEXTO_SUAVE)
		Estilo.texto(self, f, Vector2(140, 104), txt_xp, 18, Estilo.TEXTO_SUAVE, 440, HORIZONTAL_ALIGNMENT_RIGHT)
		# Chispas.
		PantallaPase._gema(self, Vector2(626, 58), 16, Color("#FFB347"))
		Estilo.texto(self, f, Vector2(650, 70), str(PaseBatalla.chispas), 30, Estilo.TEXTO)
		# Pase Dorado (aún no se vende: solo cosmético y bloqueado).
		var dorado := Rect2(Vector2(780, 0), Vector2(420, 118))
		Estilo.panel(self, dorado, 22, Color("#B58CFF"))
		Estilo.texto(self, f, dorado.position + Vector2(24, 44), Textos.t("PASE_DORADO").to_upper(), 30, Color("#E3D2FF"))
		Estilo.texto(self, f, dorado.position + Vector2(24, 74), Textos.t("PASE_DORADO_DESC"), 16, Estilo.TEXTO_SUAVE)
		var chip := Rect2(dorado.position + Vector2(24, 84), Vector2(170, 26))
		var e := StyleBoxFlat.new()
		e.bg_color = Color("#B58CFF", 0.25)
		e.set_corner_radius_all(13)
		e.draw(get_canvas_item(), chip)
		Estilo.texto(self, f, chip.position + Vector2(0, 19), Textos.t("PROXIMAMENTE"), 16, Color("#E3D2FF"),
				chip.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		Pista.candado(self, Vector2(dorado.end.x - 44, dorado.position.y + 44), 20.0)


## Pista de niveles: columnas de ANCHO px con la recompensa libre arriba, el nodo del
## nivel en la línea y la dorada abajo.
class Pista extends Control:
	const ANCHO := 150.0
	const CARTA := Vector2(126, 150)
	var pantalla: PantallaPase
	## Recompensas recién reclamadas: clave → segundos (para el estallido).
	var _estallidos: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _carta(n: int, pista: String) -> Rect2:
		var x := 80.0 + (n - 1) * ANCHO + (ANCHO - CARTA.x) / 2.0
		return Rect2(Vector2(x, 8.0 if pista == "libre" else 236.0), CARTA)

	func _gui_input(e: InputEvent) -> void:
		if not (e is InputEventMouseButton) or e.pressed or (e as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
			return
		for n in range(1, PaseBatalla.nivel_max() + 1):
			for pista in ["libre", "dorado"]:
				if _carta(n, pista).has_point(e.position) and PaseBatalla.reclamar(n, pista):
					_estallidos[PaseBatalla.clave(n, pista)] = 0.0
					pantalla.reclamada.emit()

	func _draw() -> void:
		var f := pantalla.fuente
		var t := Time.get_ticks_msec() / 1000.0
		var nivel := PaseBatalla.nivel()
		var y_linea := 200.0
		# Etiquetas de las pistas.
		Estilo.texto(self, f, Vector2(12, 90), Textos.t("LIBRE"), 18, Estilo.TEXTO_SUAVE)
		Estilo.texto(self, f, Vector2(8, 318), Textos.t("DORADO"), 18, Color("#C9B0FF"))
		# Línea de progreso.
		var x0 := 80.0 + ANCHO / 2.0
		var x1 := 80.0 + (PaseBatalla.nivel_max() - 0.5) * ANCHO
		draw_line(Vector2(x0, y_linea), Vector2(x1, y_linea), Color("#05070F"), 14.0)
		draw_line(Vector2(x0, y_linea), Vector2(x1, y_linea), Estilo.PISTA.lightened(0.1), 8.0)
		var x_prog := x0 + (nivel - 1 + PaseBatalla.progreso()) * ANCHO if nivel < PaseBatalla.nivel_max() else x1
		if nivel > 0 or PaseBatalla.progreso() > 0.0:
			draw_line(Vector2(x0 - ANCHO / 2.0, y_linea), Vector2(maxf(x0 - ANCHO / 2.0, x_prog), y_linea), Color("#F2B84B"), 8.0)
		for n in range(1, PaseBatalla.nivel_max() + 1):
			var cx := 80.0 + (n - 0.5) * ANCHO
			var alcanzado := n <= nivel
			draw_circle(Vector2(cx, y_linea), 22, Color("#05070F"))
			draw_circle(Vector2(cx, y_linea), 19, Estilo.FILO if alcanzado else Estilo.FONDO_ALTO)
			Estilo.texto(self, f, Vector2(cx - 22, y_linea + 8), str(n), 20,
					Color("#2A1E10") if alcanzado else Estilo.TEXTO_SUAVE, 44, HORIZONTAL_ALIGNMENT_CENTER)
			for pista in ["libre", "dorado"]:
				_dibujar_carta(n, pista, t)
		for k in _estallidos.keys():
			_estallidos[k] = float(_estallidos[k]) + 1.0 / 60.0
			if _estallidos[k] > 0.8:
				_estallidos.erase(k)

	func _dibujar_carta(n: int, pista: String, t: float) -> void:
		var f := pantalla.fuente
		var r := _carta(n, pista)
		var estado := PaseBatalla.estado(n, pista)
		var rec := PaseBatalla.recompensa(n, pista)
		var acento := Estilo.FILO if pista == "libre" else Color("#B58CFF")
		if estado == "lista":
			var pulso := 0.5 + 0.5 * sin(t * 5.0)
			var halo := StyleBoxFlat.new()
			halo.bg_color = Color(acento, 0.2 + 0.2 * pulso)
			halo.set_corner_radius_all(24)
			halo.draw(get_canvas_item(), r.grow(7))
		Estilo.panel(self, r, 18, acento if estado == "lista" else acento.darkened(0.35), 0.92,
				3.0 if estado != "lista" else 4.0)
		# Fondo interior del color de la pista.
		var dentro := r.grow(-7)
		var e := StyleBoxFlat.new()
		e.bg_color = Color(acento, 0.1)
		e.set_corner_radius_all(12)
		e.draw(get_canvas_item(), Rect2(dentro.position, Vector2(dentro.size.x, dentro.size.y - 34)))
		var c := Vector2(dentro.get_center().x, dentro.position.y + (dentro.size.y - 34) / 2.0)
		var apagado := estado == "bloqueada" or estado == "dorado"
		PantallaPase.dibujar_recompensa(self, rec, c, 76.0, t)
		if apagado:
			e.bg_color = Color(Estilo.FONDO, 0.45)
			e.draw(get_canvas_item(), dentro)
		var nombre_r := PaseBatalla.nombre(rec)
		var tam_r := 15 if f.get_string_size(nombre_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < dentro.size.x - 6 else 12
		Estilo.texto(self, f, Vector2(dentro.position.x + 2, dentro.end.y - 10), nombre_r, tam_r,
				Estilo.TEXTO if not apagado else Estilo.TEXTO_SUAVE, dentro.size.x - 4, HORIZONTAL_ALIGNMENT_CENTER)
		match estado:
			"reclamada":
				var q := Vector2(r.end.x - 18, r.position.y + 18)
				draw_circle(q, 14, Estilo.FONDO)
				draw_circle(q, 11, Color("#6FCF5A"))
				draw_polyline(PackedVector2Array([q + Vector2(-5, 0), q + Vector2(-1, 4), q + Vector2(6, -4)]),
						Color.WHITE, 3.0, true)
			"lista":
				var chip := Rect2(Vector2(r.position.x + 14, r.position.y - 12), Vector2(r.size.x - 28, 24))
				var e2 := StyleBoxFlat.new()
				e2.bg_color = Paleta.CORAL
				e2.set_corner_radius_all(12)
				e2.draw(get_canvas_item(), chip)
				Estilo.texto(self, f, chip.position + Vector2(0, 18), Textos.t("RECLAMAR"), 15, Color.WHITE,
						chip.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			"dorado", "bloqueada":
				Pista.candado(self, Vector2(r.end.x - 20, r.position.y + 22), 12.0)
		var k := PaseBatalla.clave(n, pista)
		if _estallidos.has(k):
			var a := float(_estallidos[k]) / 0.8
			for i in 10:
				var ang := TAU * i / 10.0
				draw_circle(c + Vector2(cos(ang), sin(ang)) * (20.0 + a * 70.0), 6.0 * (1.0 - a),
						Color(acento.lightened(0.4), 1.0 - a))

	static func candado(ci: CanvasItem, c: Vector2, s: float) -> void:
		ci.draw_arc(c + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 16, Color("#0B1020"), s * 0.32, true)
		ci.draw_arc(c + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 16, Color("#C9D2DE"), s * 0.18, true)
		ci.draw_rect(Rect2(c + Vector2(-s * 0.75, -s * 0.4), Vector2(s * 1.5, s * 1.2)).grow(2), Color("#0B1020"))
		ci.draw_rect(Rect2(c + Vector2(-s * 0.75, -s * 0.4), Vector2(s * 1.5, s * 1.2)), Color("#E9B44C"))
		ci.draw_circle(c + Vector2(0, s * 0.15), s * 0.18, Color("#2A1E10"))
