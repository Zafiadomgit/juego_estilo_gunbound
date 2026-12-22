extends Node
## Punto de entrada: menús (inicio, dificultad, personajes, mapa, ajustes) y arranque
## del combate. Las pantallas se construyen por código y se cambian con `_ir_a()`.
##
## Flujo:
##   Inicio ─┬─ Contra la IA → Dificultad → Tu personaje → Personaje de la IA → Mapa → Juego
##           ├─ 2 jugadores  → Personaje J1 → Personaje J2 → Mapa → Juego
##           ├─ Online       → Partida rápida / Crear sala / Unirse con código → Juego
##           ├─ Campeones (ficha de cada personaje, solo para mirar)
##           └─ Ajustes (idioma, música, efectos, tutorial)

var _fuente: Font
var _negrita: Font
var _tema: Theme
var _capa_menu: CanvasLayer
var _fondo: Fondo
var _menu: Control
var _sonido: Sonido
var _juego: Juego
## Sala online en curso (se crea al pulsar un botón de la pantalla online).
var _sala: SalaOnline
var _pj_online: String = "brasa"
var _estado_online: Label

## Lo que se va eligiendo en los menús.
var _modo_ia: bool = true
var _nivel_ia: int = 1
var _personajes: Array[String] = ["", ""]
## Potenciadores elegidos por cada jugador (se empieza con los de la última vez).
var _potenciadores: Array = [[], []]
var _mapa: String = ""
## Pila de pantallas para el botón "Volver" (y el "atrás" de Android).
var _historial: Array[Callable] = []
var _pantalla_actual: Callable


func _ready() -> void:
	Textos.registrar()
	Config.cargar()
	_potenciadores = [Config.potenciadores.duplicate(), Config.potenciadores.duplicate()]
	_nivel_ia = Config.dificultad
	# v0.7.3: fuente de píxel (Pixelify Sans, licencia OFL) en toda la interfaz.
	_fuente = PixelUI.fuente(500)
	_negrita = PixelUI.fuente(700)
	# Tema global: la misma fuente en todos los textos.
	_tema = Theme.new()
	_tema.default_font = _negrita
	_tema.default_font_size = 26
	# Intro del estudio Lumen (como en Fendaria). Al empezar a desvanecerse se abre el
	# menú debajo. Las capturas automáticas la saltan (meta "sin_intro").
	if Engine.has_meta("sin_intro"):
		_abrir_menu()
		return
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	var intro := IntroLumen.new()
	intro.terminando.connect(_abrir_menu)
	intro.tree_exited.connect(capa.queue_free)
	capa.add_child(intro)


func _abrir_menu() -> void:
	if _juego:
		_juego.queue_free()
		_juego = null
	_capa_menu = CanvasLayer.new()
	add_child(_capa_menu)
	_fondo = Fondo.new()
	_fondo.configurar(Datos.mapa("pradera_flotante"))
	# El fondo va en su propia capa, por debajo del acabado y de los botones.
	var capa_fondo := CanvasLayer.new()
	capa_fondo.layer = -1
	_capa_menu.add_child(capa_fondo)
	capa_fondo.add_child(_fondo)
	var acabado := Acabado.new()
	acabado.capa = 0
	_capa_menu.add_child(acabado)
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.theme = _tema
	_capa_menu.add_child(_menu)
	_sonido = Sonido.new()
	_capa_menu.add_child(_sonido)
	_sonido.musica.call_deferred("res://assets/audio/music/title.ogg")
	_historial.clear()
	_pantalla_actual = _pantalla_inicio
	_pantalla_inicio()


## Cambia de pantalla guardando la actual para poder volver.
func _ir_a(pantalla: Callable) -> void:
	_sonido.sfx("click", -6.0)
	_historial.append(_pantalla_actual)
	_pantalla_actual = pantalla
	pantalla.call()


func _volver() -> void:
	if _historial.is_empty():
		return
	_sonido.sfx("click", -6.0)
	_pantalla_actual = _historial.pop_back()
	_pantalla_actual.call()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST and _juego == null:
		if _historial.is_empty():
			get_tree().quit()
		else:
			_volver()


func _limpiar() -> VBoxContainer:
	for c in _menu.get_children():
		c.queue_free()
	# Velo oscuro: los paneles y títulos destacan sobre el cielo pintado (la portada
	# del inicio va encima y lo tapa).
	_menu.add_child(Estilo.Velo.new())
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.offset_top = 26
	caja.offset_bottom = -26
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 20)
	_menu.add_child(caja)
	return caja


# --- Pantallas -------------------------------------------------------------------

func _pantalla_inicio() -> void:
	_cancelar_sala()
	for c in _menu.get_children():
		c.queue_free()
	# Rediseño v0.6.6 (equipo de diseño): un campeón grande pintado a la derecha que
	# va rotando, logo arriba a la izquierda y botones por jerarquía: JUGAR grande,
	# dos modos medianos y dos redondos de utilidad abajo.
	var portada := Portada.new()
	portada.fuente = _negrita
	portada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(portada)
	# Logo en píxel (v0.7.3), del mismo estilo que los botones.
	var logo := LogoPixel.new()
	logo.fuente = _negrita
	logo.position = Vector2(40, 40)
	logo.size = Vector2(470, 190)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(logo)
	_animar_logo(logo)
	var jugar := _boton_pintado(Textos.t("JUGAR").to_upper(), Textos.t("CONTRA_LA_IA"), Color("#F2643E"),
			Color.WHITE, Vector2(430, 144), 58, func() -> void:
				_modo_ia = true
				_ir_a(_pantalla_dificultad))
	jugar.position = Vector2(66, 280)
	_menu.add_child(jugar)
	# Late despacio para decir "aquí".
	jugar.pivot_offset = jugar.size * 0.5
	var latido := jugar.create_tween().set_loops()
	latido.tween_property(jugar, "scale", Vector2(1.03, 1.03), 0.8).set_trans(Tween.TRANS_SINE)
	latido.tween_property(jugar, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	var local := _boton_pintado(Textos.t("DOS_JUGADORES").to_upper(), "", Paleta.CREMA_SOL, Paleta.TINTA,
			Vector2(210, 72), 18, func() -> void:
				_modo_ia = false
				_ir_a(_pantalla_personaje.bind(0)))
	local.position = Vector2(66, 444)
	_poner_icono(local, "dos_jugadores")
	_menu.add_child(local)
	var online := _boton_pintado(Textos.t("JUGAR_ONLINE").to_upper(), "", Paleta.CREMA_SOL, Color("#3C6FD8"),
			Vector2(210, 72), 22, func() -> void: _ir_a(_pantalla_online))
	online.position = Vector2(286, 444)
	_poner_icono(online, "online")
	_menu.add_child(online)
	var campeones := _boton_redondo("escudo", Textos.t("CAMPEONES"), func() -> void: _ir_a(_pantalla_campeones))
	campeones.position = Vector2(72, 570)
	_menu.add_child(campeones)
	var ajustes := _boton_redondo("ajustes", Textos.t("AJUSTES"), func() -> void: _ir_a(_pantalla_ajustes))
	ajustes.position = Vector2(192, 570)
	_menu.add_child(ajustes)
	# Pase de temporada (v0.7.1), con un aviso si hay recompensas por reclamar.
	var pase := _boton_redondo("destello", Textos.t("PASE"), func() -> void: _ir_a(_pantalla_pase))
	pase.position = Vector2(312, 570)
	var pendientes := PaseBatalla.pendientes()
	if pendientes > 0:
		var aviso := Label.new()
		aviso.text = str(pendientes)
		aviso.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		aviso.add_theme_font_override("font", _negrita)
		aviso.add_theme_font_size_override("font_size", 18)
		aviso.add_theme_color_override("font_color", PixelUI.PERGAMINO_CLARO)
		aviso.add_theme_color_override("font_outline_color", PixelUI.TINTA)
		aviso.add_theme_constant_override("outline_size", 5)

		aviso.position = Vector2(60, -4)
		aviso.size = Vector2(30, 30)
		aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var insignia := Control.new()
		insignia.position = aviso.position
		insignia.size = aviso.size
		insignia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		insignia.draw.connect(func() -> void: PixelUI.redondo(insignia, Vector2(15, 15), 42, "rojo"))
		pase.add_child(insignia)
		pase.add_child(aviso)
	_menu.add_child(pase)
	# Tienda de chispas y retos (v0.7.5).
	var tienda := _boton_redondo("bolsa", Textos.t("TIENDA"), func() -> void: _ir_a(_pantalla_tienda))
	tienda.position = Vector2(432, 570)
	_menu.add_child(tienda)
	var retos := _boton_redondo("retos", Textos.t("RETOS"), func() -> void: _ir_a(_pantalla_retos))
	retos.position = Vector2(552, 570)
	_menu.add_child(retos)
	# Los botones entran escalonados desde la izquierda.
	for i in [jugar, local, online, campeones, ajustes, pase, tienda, retos].size():
		var b: Control = [jugar, local, online, campeones, ajustes, pase, tienda, retos][i]
		_entrar_desde_izquierda(b, 0.25 + i * 0.07)
	var version := Label.new()
	version.text = "v" + str(ProjectSettings.get_setting("application/config/version", ""))
	version.add_theme_font_override("font", _negrita)
	version.add_theme_font_size_override("font_size", 15)
	version.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	version.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	version.offset_left = -120
	version.offset_right = -24
	version.offset_top = 14
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(version)


const _SOMBREADOR_BRILLO := preload("res://ui/brillo_logo.gdshader")


## El logo cae desde arriba con rebote, luego flota y se mece despacio.
func _animar_logo(logo: Control) -> void:
	var reposo := logo.position
	logo.pivot_offset = logo.size * 0.5
	logo.position = reposo + Vector2(0, -60)
	logo.modulate.a = 0.0
	var entrada := logo.create_tween().set_parallel()
	entrada.tween_property(logo, "position", reposo, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(logo, "modulate:a", 1.0, 0.3)
	entrada.chain().tween_callback(func() -> void:
		var flota := logo.create_tween().set_loops()
		# Flota a saltos de un píxel del dibujo (3 px), como en los juegos de píxel.
		flota.tween_property(logo, "position:y", reposo.y - 3.0, 0.9).set_delay(0.9)
		flota.tween_property(logo, "position:y", reposo.y, 0.9).set_delay(0.9)
		pass)


## Entrada de un botón: se desliza desde la izquierda con un pequeño rebote.
func _entrar_desde_izquierda(b: Control, retraso: float) -> void:
	var destino := b.position
	b.position = destino - Vector2(120, 0)
	b.modulate.a = 0.0
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "position", destino, 0.45).set_delay(retraso) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "modulate:a", 1.0, 0.25).set_delay(retraso)


## Botón de placa de madera (píxel, v0.7.3) con la cara del color más parecido a
## `color` y el texto encima; `sub` es una línea pequeña opcional debajo.
func _boton_pintado(texto: String, sub: String, color: Color, _color_texto: Color, tam: Vector2,
		tam_texto: int, accion: Callable) -> Button:
	var b := Button.new()
	var cara := Estilo.cara_de(color)
	b.add_theme_stylebox_override("normal", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("hover", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("pressed", PixelUI.caja_placa(cara, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.size = tam
	b.custom_minimum_size = tam
	b.pressed.connect(accion)
	var claro := cara in ["crema", "oro", "apagado"]
	var col := PixelUI.TINTA if claro else PixelUI.PERGAMINO_CLARO
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.offset_bottom = -6
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", -4)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caja)
	caja.add_child(_etiqueta(texto, tam_texto, col))
	if sub != "":
		caja.add_child(_etiqueta(sub, 18, col))
	return b


func _etiqueta(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	# Sin auto-traducción: el texto ya viene traducido y en mayúsculas ("JUGAR" u
	# "ONLINE" son también claves y Godot las volvería a traducir).
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _negrita)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if color.get_luminance() > 0.6:
		# Texto claro sobre color: contorno de tinta para que se lea.
		l.add_theme_color_override("font_outline_color", PixelUI.TINTA)
		l.add_theme_constant_override("outline_size", maxi(6, tam / 6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Icono de píxel a la izquierda de una placa; el texto se corre a la derecha.
func _poner_icono(boton: Control, nombre: String) -> void:
	var icono := Control.new()
	icono.position = Vector2(8, 10)
	icono.size = Vector2(48, 48)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono.draw.connect(func() -> void: PixelUI.icono(icono, nombre, Vector2(24, 24)))
	boton.add_child(icono)
	var caja := boton.get_child(0) as Control
	caja.offset_left = 44
	caja.offset_right = -6


## Botón redondo de utilidad (medallón de píxel) con su icono y el nombre debajo.
func _boton_redondo(icono: String, texto: String, accion: Callable) -> Control:
	var raiz := Control.new()
	raiz.size = Vector2(84, 112)
	var b := BaseButton.new()
	b.size = Vector2(84, 84)
	b.pressed.connect(accion)
	b.draw.connect(func() -> void:
		var abajo := 3.0 if b.button_pressed or b.get_draw_mode() == BaseButton.DRAW_PRESSED else 0.0
		PixelUI.redondo(b, Vector2(42, 42 + abajo), 78)
		PixelUI.icono(b, icono, Vector2(42, 40 + abajo)))
	raiz.add_child(b)
	var l := _etiqueta(texto, 17, PixelUI.PERGAMINO_CLARO)
	l.position = Vector2(-20, 86)
	l.size = Vector2(124, 24)
	raiz.add_child(l)
	return raiz


static func _engranaje(ci: CanvasItem, c: Vector2, r: float) -> void:
	var puntos := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var diente := r if (i / 3) % 2 == 0 else r * 0.74
		puntos.append(c + Vector2(cos(a), sin(a)) * diente)
	var contorno := PackedVector2Array()
	for p in puntos:
		contorno.append(c + (p - c) * 1.12)
	ci.draw_colored_polygon(contorno, Color("#3A2418"))
	ci.draw_colored_polygon(puntos, Color("#8A6A4A"))
	ci.draw_circle(c, r * 0.62, Color("#6E5238"))
	ci.draw_circle(c, r * 0.3, Color("#3A2418"))


func _pantalla_dificultad() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("DIFICULTAD"), Textos.t("DIFICULTAD_SUB"))
	var fila := _fila_tarjetas(caja)
	var tarjetas: Array[TarjetaSeleccion] = []
	for nivel in 3:
		var t := _tarjeta(TarjetaSeleccion.Tipo.DIFICULTAD, str(nivel), Vector2(300, 400))
		t.seleccionada = nivel == _nivel_ia
		t.elegida.connect(func() -> void:
			_nivel_ia = nivel
			Config.dificultad = nivel
			Config.guardar()
			_ir_a(_pantalla_personaje.bind(0)))
		fila.add_child(t)
		tarjetas.append(t)
	caja.add_child(_barra_inferior(Callable()))


## Elección de personaje del jugador `indice` (0 o 1; con IA, el 1 es el de la IA).
## A la izquierda la ficha del elegido; a la derecha la cuadrícula de retratos.
func _pantalla_personaje(indice: int) -> void:
	var titulo: String
	if _modo_ia:
		titulo = Textos.t("ELIGE_PERSONAJE") if indice == 0 else Textos.t("ELIGE_RIVAL")
	else:
		titulo = Textos.t("ELIGE_PERSONAJE_J", [indice + 1])
	if _personajes[indice] == "" and indice == 0:
		_personajes[indice] = "brasa"
	var caja := _plantel(titulo, _personajes[indice], indice == 1, func(id: String) -> void:
		_personajes[indice] = id)
	var barra := _barra_inferior(func() -> void:
		if indice == 0:
			_ir_a(_pantalla_personaje.bind(1))
		else:
			_ir_a(_pantalla_mapa))
	# Potenciadores de este jugador (la IA elige los suyos sola).
	if not (_modo_ia and indice == 1):
		_poner_selector(barra, _potenciadores[indice], func(lista: Array[String]) -> void:
			_potenciadores[indice] = lista
			Config.potenciadores = lista
			Config.guardar())
	caja.add_child(barra)


## Selector de potenciadores a la izquierda de la barra de abajo.
func _poner_selector(barra: Control, elegidos: Array, al_cambiar: Callable) -> void:
	var sel := SelectorPotenciadores.new()
	sel.fuente = _negrita
	sel.anfitrion = _capa_menu
	sel.elegidos = Partida.potenciadores_validos(elegidos)
	sel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sel.cambiado.connect(func(lista: Array[String]) -> void:
		_sonido.sfx("click", -6.0)
		al_cambiar.call(lista))
	var hueco := Control.new()
	hueco.custom_minimum_size = Vector2(48, 0)
	barra.add_child(hueco)
	barra.move_child(hueco, 0)
	barra.add_child(sel)
	barra.move_child(sel, 1)
	var empuje := Control.new()
	empuje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(empuje)
	barra.move_child(empuje, 2)


## Galería de campeones: la misma ficha, solo para mirar.
func _pantalla_campeones() -> void:
	var caja := _plantel(Textos.t("CAMPEONES"), Datos.PERSONAJES[0], false, func(_id: String) -> void: pass)
	caja.add_child(_barra_inferior(Callable()))


## Ficha + cuadrícula. `al_elegir` recibe el id tocado ("" = aleatorio).
func _plantel(titulo: String, elegido: String, con_aleatorio: bool, al_elegir: Callable) -> VBoxContainer:
	var caja := _limpiar()
	caja.add_theme_constant_override("separation", 16)
	_cabecera(caja, titulo, Textos.t("ELIGE_SUB"))
	var fila := _fila_tarjetas(caja)
	fila.add_theme_constant_override("separation", 22)
	var ficha := FichaPersonaje.new()
	ficha.fuente = _negrita
	ficha.custom_minimum_size = Vector2(640, 470)
	ficha.mostrar(elegido)
	ficha.aspecto_cambiado.connect(func(_pj: String, _aspecto: String) -> void: _sonido.sfx("click", -6.0))
	fila.add_child(ficha)
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 14)
	fila.add_child(rejilla)
	var opciones: Array[String] = Datos.PERSONAJES.duplicate()
	if con_aleatorio:
		opciones.append("")
	var tarjetas: Array[TarjetaSeleccion] = []
	for id in opciones:
		var t := _tarjeta(TarjetaSeleccion.Tipo.MINI, id, Vector2(160, 228))
		t.seleccionada = id == elegido
		t.elegida.connect(func() -> void:
			al_elegir.call(id)
			ficha.mostrar(id)
			_sonido.sfx("click", -6.0)
			for otra in tarjetas:
				otra.seleccionada = otra.id == id)
		rejilla.add_child(t)
		tarjetas.append(t)
	return caja


func _pantalla_mapa() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("ELIGE_MAPA"), Textos.t("MAPA_SUB"))
	var fila := _fila_tarjetas(caja)
	var tarjetas: Array[TarjetaSeleccion] = []
	var opciones: Array[String] = Datos.MAPAS.duplicate()
	opciones.append("")
	for id in opciones:
		var tam := Vector2(310, 300) if id != "" else Vector2(150, 300)
		var t := _tarjeta(TarjetaSeleccion.Tipo.MAPA, id, tam)
		t.seleccionada = id == _mapa
		t.elegida.connect(func() -> void:
			_mapa = id
			_sonido.sfx("click", -6.0)
			if id != "":
				_fondo.configurar(Datos.mapa(id))
			for otra in tarjetas:
				otra.seleccionada = otra.id == id)
		fila.add_child(t)
		tarjetas.append(t)
	caja.add_child(_barra_inferior(_jugar, Textos.t("EMPEZAR")))


## Tienda de chispas (v0.7.5).
func _pantalla_tienda() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("TIENDA_TITULO"), Textos.t("TIENDA_SUB"))
	var tienda := PantallaTienda.new()
	tienda.fuente = _negrita
	tienda.position = Vector2(0, 128)
	tienda.size = Vector2(1280, 592)
	tienda.comprado.connect(func() -> void: _sonido.sfx("click", -2.0, 1.3))
	_menu.add_child(tienda)


## Retos diarios y semanales del pase (v0.7.5).
func _pantalla_retos() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("RETOS_TITULO"), Textos.t("RETOS_SUB"))
	var retos := PantallaRetos.new()
	retos.fuente = _negrita
	retos.position = Vector2(0, 140)
	retos.size = Vector2(1280, 560)
	retos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(retos)


## Pase de temporada: nivel, experiencia y la pista de recompensas.
func _pantalla_pase() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("PASE_TITULO"), Textos.t("PASE_SUB"))
	var pantalla := PantallaPase.new()
	pantalla.fuente = _negrita
	pantalla.position = Vector2(0, 128)
	pantalla.size = Vector2(1280, 580)
	pantalla.reclamada.connect(func() -> void: _sonido.sfx("click", -2.0, 1.3))
	_menu.add_child(pantalla)


func _pantalla_ajustes() -> void:
	var caja := _limpiar()
	_cabecera(caja, Textos.t("AJUSTES"))
	var idioma := "Español" if Config.idioma == "es" else "English"
	caja.add_child(_centrado(_boton("%s: %s" % [Textos.t("IDIOMA"), idioma], Paleta.CREMA_SOL, Paleta.TINTA,
			func() -> void:
				Config.idioma = "en" if Config.idioma == "es" else "es"
				Textos.cambiar_idioma(Config.idioma)
				Config.guardar()
				_pantalla_ajustes(), Vector2(460, 76))))
	caja.add_child(_centrado(_boton("%s: %s" % [Textos.t("MUSICA"), Textos.t("SI" if Config.musica else "NO")],
			Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
				Config.musica = not Config.musica
				Config.aplicar_sonido()
				Config.guardar()
				_pantalla_ajustes(), Vector2(460, 76))))
	caja.add_child(_centrado(_boton("%s: %s" % [Textos.t("EFECTOS"), Textos.t("SI" if Config.efectos else "NO")],
			Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
				Config.efectos = not Config.efectos
				Config.aplicar_sonido()
				Config.guardar()
				_pantalla_ajustes(), Vector2(460, 76))))
	var modos_cine := ["CINE_SIEMPRE", "CINE_PRIMERA", "CINE_NUNCA"]
	caja.add_child(_centrado(_boton("%s: %s" % [Textos.t("CINEMATICAS"), Textos.t(modos_cine[Config.cinematicas])],
			Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
				Config.cinematicas = (Config.cinematicas + 1) % 3
				Config.guardar()
				_pantalla_ajustes(), Vector2(460, 76))))
	caja.add_child(_centrado(_boton(Textos.t("VER_TUTORIAL"), Paleta.NUBE, Paleta.TINTA, func() -> void:
		var t := Tutorial.new()
		t.fuente = _negrita
		_menu.add_child(t), Vector2(460, 76))))
	caja.add_child(_barra_inferior(Callable()))


## Online: campeón elegido, partida rápida, crear sala o unirse con un código.
func _pantalla_online() -> void:
	_cancelar_sala()
	var caja := _limpiar()
	_cabecera(caja, Textos.t("ONLINE"))
	var fila_pj := HBoxContainer.new()
	fila_pj.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_pj.add_theme_constant_override("separation", 18)
	var tarjeta := _tarjeta(TarjetaSeleccion.Tipo.MINI, _pj_online, Vector2(130, 150))
	tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_pj.add_child(tarjeta)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_titulo(Textos.t("ONLINE_CON", [Datos.personaje(_pj_online).get("nombre", _pj_online)]), 30, 8, Color.WHITE))
	col.add_child(_boton(Textos.t("ONLINE_CAMBIAR"), Paleta.NUBE, Paleta.TINTA, func() -> void:
		_ir_a(_pantalla_personaje_online), Vector2(300, 60), 24))
	fila_pj.add_child(col)
	# Clasificatoria (v0.7.2): liga, puntos y botón de buscar rival por puntos.
	if Clasificatoria.ACTIVA:
		var liga := TarjetaLiga.new()
		liga.fuente = _negrita
		liga.custom_minimum_size = Vector2(430, 150)
		liga.pressed.connect(func() -> void:
			_sonido.sfx("click", -6.0)
			_nueva_sala().clasificatoria())
		fila_pj.add_child(liga)
	caja.add_child(fila_pj)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 18)
	botones.add_child(_boton(Textos.t("ONLINE_RAPIDA"), Paleta.CORAL, Color.WHITE, func() -> void:
		_nueva_sala().partida_rapida(), Vector2(300, 76), 28))
	botones.add_child(_boton(Textos.t("ONLINE_CREAR"), Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
		_nueva_sala().crear_sala(), Vector2(260, 76), 28))
	caja.add_child(botones)
	var fila_codigo := HBoxContainer.new()
	fila_codigo.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_codigo.add_theme_constant_override("separation", 12)
	var campo := LineEdit.new()
	campo.placeholder_text = Textos.t("ONLINE_CODIGO")
	campo.max_length = SalaOnline.LARGO_CODIGO
	campo.custom_minimum_size = Vector2(260, 64)
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.add_theme_font_size_override("font_size", 30)
	# Ranura de pergamino hundida (píxel); el cursor ya marca el foco.
	campo.add_theme_stylebox_override("normal", PixelUI.caja("ranura", 18))
	campo.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	campo.add_theme_color_override("font_color", Estilo.TEXTO)
	campo.add_theme_color_override("font_placeholder_color", Estilo.TEXTO_SUAVE)
	campo.add_theme_color_override("caret_color", Estilo.FILO)
	campo.text_changed.connect(func(t: String) -> void:
		var col_campo := campo.caret_column
		campo.text = t.to_upper()
		campo.caret_column = col_campo)
	fila_codigo.add_child(campo)
	fila_codigo.add_child(_boton(Textos.t("ONLINE_UNIRSE"), Paleta.AZUL_EQUIPO, Color.WHITE, func() -> void:
		if campo.text.strip_edges().length() == SalaOnline.LARGO_CODIGO:
			_nueva_sala().unirse_a(campo.text), Vector2(200, 64), 28))
	caja.add_child(fila_codigo)
	_estado_online = _titulo("", 26, 8, Color.WHITE)
	_estado_online.custom_minimum_size = Vector2(0, 40)
	caja.add_child(_estado_online)
	caja.add_child(_barra_inferior(Callable()))


func _pantalla_personaje_online() -> void:
	var caja := _plantel(Textos.t("ELIGE_PERSONAJE"), _pj_online, false, func(id: String) -> void:
		_pj_online = id)
	var barra := _barra_inferior(_volver, Textos.t("LISTO"))
	_poner_selector(barra, Config.potenciadores, func(lista: Array[String]) -> void:
		Config.potenciadores = lista
		Config.guardar())
	caja.add_child(barra)


## Crea una sala nueva (cierra la anterior, si la había) y engancha sus señales.
func _nueva_sala() -> SalaOnline:
	_cancelar_sala()
	_sala = SalaOnline.new()
	add_child(_sala)
	_sala.personaje = _pj_online
	_sala.estado.connect(func(t: String) -> void:
		if is_instance_valid(_estado_online):
			_estado_online.text = t)
	_sala.fallo.connect(func(t: String) -> void:
		if is_instance_valid(_estado_online) and _juego == null:
			_estado_online.text = t)
	_sala.empezar.connect(_jugar_online)
	return _sala


func _cancelar_sala() -> void:
	if _sala and is_instance_valid(_sala) and _juego == null:
		_sala.cancelar()
		_sala.queue_free()
	_sala = null


func _jugar_online(cfg: Dictionary) -> void:
	_capa_menu.queue_free()
	_juego = Juego.new()
	add_child(_juego)
	_juego.salir_al_menu.connect(func() -> void:
		if _sala and is_instance_valid(_sala):
			_sala.queue_free()
		_sala = null
		_abrir_menu())
	_juego.iniciar_online(_sala, cfg, _fuente, _negrita)


func _jugar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var ids: Array[String] = _personajes.duplicate()
	for i in ids.size():
		if ids[i] == "":
			ids[i] = Datos.PERSONAJES[rng.randi() % Datos.PERSONAJES.size()]
	var mapa := _mapa if _mapa != "" else Datos.MAPAS[rng.randi() % Datos.MAPAS.size()]
	# Potenciadores: los elegidos por cada jugador; la IA coge tres al azar.
	var pots: Array = [Partida.potenciadores_validos(_potenciadores[0]), Partida.potenciadores_validos(_potenciadores[1])]
	if _modo_ia:
		var bolsa: Array = Partida.ITEMS.duplicate()
		var ia_pots: Array[String] = []
		while ia_pots.size() < Partida.POTENCIADORES_A_ELEGIR:
			ia_pots.append(bolsa.pop_at(rng.randi() % bolsa.size()))
		pots[1] = ia_pots
	var config := {"mapa": mapa, "personajes": ids, "ia": _nivel_ia if _modo_ia else -1, "potenciadores": pots}
	_capa_menu.queue_free()
	_juego = Juego.new()
	add_child(_juego)
	_juego.salir_al_menu.connect(_abrir_menu)
	_juego.iniciar(Time.get_ticks_usec() & 0x7FFFFFFF, config, _fuente, _negrita)


# --- Piezas ------------------------------------------------------------------------

func _titulo(texto: String, tam: int, contorno: int, color: Color = Paleta.CREMA_SOL) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Paleta.TINTA)
	l.add_theme_constant_override("outline_size", contorno)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Botón de texto: placa de madera con remaches y la cara del color más parecido a
## `fondo` (crema, rojo, azul, verde…). Texto de tinta en las claras y de papel con
## contorno en las de color.
func _boton(texto: String, fondo: Color, _color_texto: Color, accion: Callable,
		tam: Vector2 = Vector2(260, 72), tam_texto: int = 28) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tam
	b.add_theme_font_size_override("font_size", tam_texto)
	var cara := Estilo.cara_de(fondo)
	var claro := cara in ["crema", "oro", "apagado"]
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, PixelUI.TINTA if claro else PixelUI.PERGAMINO_CLARO)
	if not claro:
		b.add_theme_color_override("font_outline_color", PixelUI.TINTA)
		b.add_theme_constant_override("outline_size", 6)
	b.add_theme_stylebox_override("normal", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("hover", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("pressed", PixelUI.caja_placa(cara, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(accion)
	return b


func _centrado(c: Control) -> CenterContainer:
	var centro := CenterContainer.new()
	centro.add_child(c)
	return centro


func _fila_tarjetas(caja: VBoxContainer) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 26)
	caja.add_child(fila)
	return fila


func _tarjeta(tipo: TarjetaSeleccion.Tipo, id: String, tam: Vector2) -> TarjetaSeleccion:
	var t := TarjetaSeleccion.new()
	t.custom_minimum_size = tam
	t.configurar(tipo, id, _negrita)
	return t


## Cabecera de las pantallas de menú: botón redondo de volver, título grande y una
## línea de ayuda debajo. Va fuera de la caja (posición fija arriba a la izquierda).
func _cabecera(caja: VBoxContainer, titulo: String, sub: String = "") -> void:
	caja.offset_top = 118
	var volver := BotonVolver.new()
	volver.position = Vector2(30, 22)
	volver.size = Vector2(78, 78)
	volver.pressed.connect(_volver)
	_menu.add_child(volver)
	var t := _etiqueta(titulo.to_upper(), 50, PixelUI.PERGAMINO_CLARO)
	t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_outline_color", PixelUI.TINTA)
	t.add_theme_color_override("font_shadow_color", PixelUI.LACRE)
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", 6)
	t.add_theme_constant_override("shadow_outline_size", 12)
	t.position = Vector2(128, 14)
	_menu.add_child(t)
	if sub != "":
		var l := _etiqueta(sub, 22, PixelUI.LATON_CLARO)
		l.position = Vector2(132, 76)
		_menu.add_child(l)
	# Línea de puntos de tinta que remata la cabecera.
	var linea := Control.new()
	linea.position = Vector2(129, 108)
	linea.size = Vector2(420, 6)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linea.draw.connect(func() -> void:
		for x in range(0, 420, 12):
			linea.draw_rect(Rect2(Vector2(x, 0), Vector2(6, 6)), PixelUI.TINTA)
			linea.draw_rect(Rect2(Vector2(x, 0), Vector2(3, 3)), PixelUI.LATON_CLARO))
	_menu.add_child(linea)


## Fila de abajo con el botón de avanzar a la derecha (volver está en la cabecera).
func _barra_inferior(siguiente: Callable, texto: String = "") -> Control:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_END
	fila.custom_minimum_size = Vector2(0, 84)
	if siguiente.is_valid():
		var b := BotonPrincipal.new()
		b.texto = (texto if texto != "" else Textos.t("SIGUIENTE")).to_upper()
		b.fuente = _negrita
		b.custom_minimum_size = Vector2(330, 80)
		b.pressed.connect(siguiente)
		fila.add_child(b)
		var margen := Control.new()
		margen.custom_minimum_size = Vector2(40, 0)
		fila.add_child(margen)
	return fila


## Botón redondo de volver (cristal oscuro con flecha pintada).
class BotonVolver extends Control:
	signal pressed
	var _abajo := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_abajo = e.pressed
			queue_redraw()
			if not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
				pressed.emit()
			accept_event()

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, 3.0 if _abajo else 0.0)
		Estilo.boton_redondo(self, c, size.x / 2.0)
		PixelUI.icono(self, "izquierda", c)


## Botón principal de avanzar: pastilla coral brillante con texto y flecha, que late.
class BotonPrincipal extends Control:
	signal pressed
	var texto := ""
	var fuente: Font
	var _abajo := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_abajo = e.pressed
			if not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
				pressed.emit()
			accept_event()

	func _draw() -> void:
		# Placa roja; la flecha avanza y vuelve a saltos de un píxel para decir "aquí".
		var r := Rect2(Vector2.ZERO, size)
		Estilo.pastilla(self, r, Paleta.CORAL, _abajo)
		var dy := 3.0 if _abajo else -1.0
		var tam := 32
		var w := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var x := roundf(r.get_center().x - (w + 34) / 2.0)
		Estilo.texto(self, fuente, Vector2(x, r.get_center().y + 11 + dy), texto, tam, PixelUI.PERGAMINO_CLARO, -1,
				HORIZONTAL_ALIGNMENT_LEFT, 6)
		var p := Vector2(x + w + 18 + (3.0 if int(_t * 3.0) % 2 == 0 else 0.0), r.get_center().y - 13 + dy).round()
		for k in 5:
			var alto := 27 - k * 6
			draw_rect(Rect2(p + Vector2(k * 3 - 3, 13 - alto / 2.0 - 3), Vector2(6, alto + 6)).abs(), PixelUI.TINTA)
		for k in 4:
			var alto := 21 - k * 6
			draw_rect(Rect2(p + Vector2(k * 3, 13 - alto / 2.0), Vector2(3, alto)), PixelUI.PERGAMINO_CLARO)


## Tarjeta de la clasificatoria: emblema de la liga, puntos, récord y botón de jugar.
## Toda la tarjeta es el botón.
class TarjetaLiga extends Control:
	signal pressed
	var fuente: Font
	var _abajo := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		Clasificatoria.cargar()

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_abajo = e.pressed
			if not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
				pressed.emit()
			accept_event()

	func _draw() -> void:
		var p := Clasificatoria.puntos
		var col := Clasificatoria.color(p)
		var r := Rect2(Vector2(0, 3.0 if _abajo else 0.0), size)
		Estilo.panel(self, r, 22, col, 0.92, 4.0)
		# El emblema sube y baja a saltos de 3 px (nada de giros suaves).
		var c := Vector2(74, r.get_center().y - (3.0 if int(_t * 1.5) % 2 == 0 else 0.0))
		Clasificatoria.dibujar_emblema(self, c, 38.0, p)
		var x := 140.0
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 36), Textos.t("CLASIFICATORIA").to_upper(), 20, Estilo.FILO)
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 70), Clasificatoria.nombre(p), 30, col.darkened(0.45))
		var linea := Textos.t("COLOCACION", [Clasificatoria.partidas, Clasificatoria.PARTIDAS_COLOCACION]) \
				if Clasificatoria.en_colocacion() else Textos.t("PL_N", [p]) + " · " + \
				Textos.t("VICTORIAS_N", [Clasificatoria.victorias, Clasificatoria.partidas])
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 96), linea, 17, Estilo.TEXTO_SUAVE)
		var boton := Rect2(Vector2(x, r.position.y + 106), Vector2(size.x - x - 20, 34))
		Estilo.pastilla(self, boton, Color("#8A5CF0"), _abajo)
		Estilo.texto(self, fuente, Vector2(boton.position.x, boton.position.y + 25), Textos.t("ONLINE_BUSCAR_LIGA"),
				19, Color.WHITE, boton.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
