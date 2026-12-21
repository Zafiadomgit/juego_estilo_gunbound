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
	# v0.7.3: todo en píxel (piezas de tools/generar_ui_pixel.py), sin vectores suaves.
	match str(r.get("tipo", "")):
		"chispas":
			# Tres chispas; la del medio parpadea a saltos (nada de brillos suaves).
			PixelUI.icono(ci, "chispa", c + Vector2(-lado * 0.22, lado * 0.08))
			PixelUI.icono(ci, "chispa", c + Vector2(lado * 0.22, lado * 0.08))
			PixelUI.icono(ci, "chispa", c + Vector2(0, -lado * 0.1), 2 if int(t * 2.0) % 2 == 0 else 1)
		"aspecto":
			var id := str(r["campeon"])
			var e := DibujoPersonajes.escala_para(id, lado * 0.95)
			DibujoPersonajes.transformar(ci, c + Vector2(0, lado * 0.46), 0.0, Vector2(e, e))
			DibujoPersonajes.dibujar(ci, id, t, 35.0, 0.0, 1.0, 0.0, str(r["aspecto"]))
			ci.draw_set_transform(Vector2.ZERO)
		"emblema":
			# Medallón del color del emblema con el sello encima.
			var colores := {"llama": "rojo", "pluma": "azul", "bellota": "verde",
					"farol": "oro", "concha": "rojo", "corona": "oro"}
			PixelUI.redondo(ci, c, lado * 0.9, str(colores.get(str(r.get("id", "")), "crema")))
			PixelUI.icono(ci, "sello", c)
		"titulo":
			# Cinta de pergamino con dos líneas de tinta.
			var caja := Rect2(c - Vector2(lado * 0.52, 24), Vector2(lado * 1.04, 48))
			PixelUI.dibujar(ci, "cinta", caja)
			for k in 2:
				var y := c.y - 6.0 + k * 9.0
				ci.draw_rect(Rect2(c.x - lado * 0.2, y, lado * (0.4 - k * 0.12), 3), PixelUI.TINTA)
		"rastro", "explosion":
			Cosmeticos.dibujar_muestra(ci, str(r["tipo"]), str(r.get("id", "")), c, lado, t)
		"marco":
			# Marco de madera con las esquinas del metal del premio.
			var colores_m := {"bronce": Color("#C27A42"), "plata": Color("#C9D2DE"), "oro": Color("#F2C14E"),
					"brasa": Color("#FF6A2A")}
			var col_m: Color = colores_m.get(str(r.get("id", "")), Estilo.FILO)
			var caja_m := Rect2(c - Vector2(lado, lado) * 0.42, Vector2(lado, lado) * 0.84)
			PixelUI.dibujar(ci, "marco", caja_m)
			PixelUI.dibujar(ci, "marco_esquinas", caja_m, col_m)


## Contador de chispas (moneda del pase) en píxel.
static func _gema(ci: CanvasItem, c: Vector2, _r: float, _color: Color) -> void:
	PixelUI.icono(ci, "chispa", c)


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
		PixelUI.redondo(self, c, 96, "oro")
		Estilo.texto(self, f, c + Vector2(-40, 14), str(PaseBatalla.nivel()), 38, PixelUI.TINTA, 80,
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
		PixelUI.dibujar(self, "placa_violeta", chip)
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
		PixelUI.dibujar(self, "barra_fina", Rect2(x0, y_linea - 9, x1 - x0, 18))
		var x_prog := x0 + (nivel - 1 + PaseBatalla.progreso()) * ANCHO if nivel < PaseBatalla.nivel_max() else x1
		if nivel > 0 or PaseBatalla.progreso() > 0.0:
			var largo := floorf(maxf(0.0, x_prog - x0) / 3.0) * 3.0
			draw_rect(Rect2(x0, y_linea - 3, largo, 6), Color("#F2B84B"))
			draw_rect(Rect2(x0, y_linea - 3, largo, 3), Color("#FFE08A"))
		for n in range(1, PaseBatalla.nivel_max() + 1):
			var cx := 80.0 + (n - 0.5) * ANCHO
			var alcanzado := n <= nivel
			PixelUI.redondo(self, Vector2(cx, y_linea), 48, "oro" if alcanzado else "crema")
			Estilo.texto(self, f, Vector2(cx - 22, y_linea + 8), str(n), 20,
					PixelUI.TINTA if alcanzado else Estilo.TEXTO_SUAVE, 44, HORIZONTAL_ALIGNMENT_CENTER)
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
			# Halo a escalones: un filo de 3 px que se enciende y se apaga.
			if pulso > 0.5:
				for lado_r in [Rect2(r.position - Vector2(6, 6), Vector2(r.size.x + 12, 3)),
						Rect2(Vector2(r.position.x - 6, r.end.y + 3), Vector2(r.size.x + 12, 3)),
						Rect2(r.position - Vector2(6, 6), Vector2(3, r.size.y + 12)),
						Rect2(Vector2(r.end.x + 3, r.position.y - 6), Vector2(3, r.size.y + 12))]:
					draw_rect(lado_r, acento.lightened(0.3))
		Estilo.panel(self, r, 18, acento if estado == "lista" else acento.darkened(0.35), 0.92,
				3.0 if estado != "lista" else 4.0)
		# Fondo interior del color de la pista.
		var dentro := r.grow(-7)
		draw_rect(Rect2(dentro.position, Vector2(dentro.size.x, dentro.size.y - 34)), Color(acento, 0.1))
		var c := Vector2(dentro.get_center().x, dentro.position.y + (dentro.size.y - 34) / 2.0)
		var apagado := estado == "bloqueada" or estado == "dorado"
		PantallaPase.dibujar_recompensa(self, rec, c, 76.0, t)
		if apagado:
			draw_rect(dentro, Color(Estilo.FONDO, 0.45))
		var nombre_r := PaseBatalla.nombre(rec)
		var tam_r := 15 if f.get_string_size(nombre_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < dentro.size.x - 6 else 12
		Estilo.texto(self, f, Vector2(dentro.position.x + 2, dentro.end.y - 10), nombre_r, tam_r,
				Estilo.TEXTO if not apagado else Estilo.TEXTO_SUAVE, dentro.size.x - 4, HORIZONTAL_ALIGNMENT_CENTER)
		match estado:
			"reclamada":
				var q := Vector2(r.end.x - 18, r.position.y + 18)
				PixelUI.redondo(self, q, 42, "verde")
				PixelUI.icono(self, "check", q)
			"lista":
				var chip := Rect2(Vector2(r.position.x + 14, r.position.y - 12), Vector2(r.size.x - 28, 24))
				PixelUI.dibujar(self, "placa_rojo", chip.grow_individual(0, 2, 0, 6))
				Estilo.texto(self, f, chip.position + Vector2(0, 18), Textos.t("RECLAMAR"), 15, Color.WHITE,
						chip.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			"dorado", "bloqueada":
				Pista.candado(self, Vector2(r.end.x - 20, r.position.y + 22), 12.0)
		var k := PaseBatalla.clave(n, pista)
		if _estallidos.has(k):
			var a := float(_estallidos[k]) / 0.8
			for i in 10:
				var ang := TAU * i / 10.0
				var lado_e := floorf(4.0 * (1.0 - a)) * 3.0
				draw_rect(Rect2((c + Vector2(cos(ang), sin(ang)) * (20.0 + a * 70.0)).snapped(Vector2(3, 3))
						- Vector2(lado_e, lado_e) / 2.0, Vector2(lado_e, lado_e)), acento.lightened(0.4))

	static func candado(ci: CanvasItem, c: Vector2, _s: float) -> void:
		PixelUI.icono(ci, "candado", c)
