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
var _mapa: String = ""
## Pila de pantallas para el botón "Volver" (y el "atrás" de Android).
var _historial: Array[Callable] = []
var _pantalla_actual: Callable


func _ready() -> void:
	Textos.registrar()
	Config.cargar()
	_nivel_ia = Config.dificultad
	_fuente = load("res://assets/fuentes/Fredoka-latin.woff2")
	var variacion := FontVariation.new()
	variacion.base_font = _fuente
	variacion.variation_embolden = 0.6
	_negrita = variacion
	# Tema global: Fredoka en todos los textos.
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
	var caja := _limpiar()
	caja.offset_top = 0
	caja.offset_bottom = 0
	# Dos columnas: a la izquierda el logo y los botones; a la derecha la isla con
	# los campeones.
	var columnas := HBoxContainer.new()
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columnas.add_theme_constant_override("separation", 0)
	caja.add_child(columnas)
	var izquierda := VBoxContainer.new()
	izquierda.custom_minimum_size = Vector2(560, 0)
	izquierda.alignment = BoxContainer.ALIGNMENT_CENTER
	izquierda.add_theme_constant_override("separation", 16)
	columnas.add_child(izquierda)
	var logo := Logo.new()
	logo.fuente = _negrita
	logo.custom_minimum_size = Vector2(560, 170)
	izquierda.add_child(logo)
	izquierda.add_child(_centrado(_boton(Textos.t("JUGAR_IA"), Paleta.CORAL, Color.WHITE, func() -> void:
		_modo_ia = true
		_ir_a(_pantalla_dificultad), Vector2(440, 84), 34)))
	var fila_modos := HBoxContainer.new()
	fila_modos.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_modos.add_theme_constant_override("separation", 16)
	fila_modos.add_child(_boton(Textos.t("JUGAR_LOCAL"), Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
		_modo_ia = false
		_ir_a(_pantalla_personaje.bind(0)), Vector2(258, 70), 22))
	fila_modos.add_child(_boton(Textos.t("JUGAR_ONLINE"), Paleta.AZUL_EQUIPO, Color.WHITE,
			func() -> void: _ir_a(_pantalla_online), Vector2(166, 70), 27))
	izquierda.add_child(fila_modos)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 16)
	fila.add_child(_boton(Textos.t("CAMPEONES"), Paleta.NUBE, Paleta.TINTA,
			func() -> void: _ir_a(_pantalla_campeones), Vector2(212, 62), 25))
	fila.add_child(_boton(Textos.t("AJUSTES"), Paleta.NUBE, Paleta.TINTA,
			func() -> void: _ir_a(_pantalla_ajustes), Vector2(212, 62), 25))
	izquierda.add_child(fila)
	izquierda.add_child(_titulo(Textos.t("SUBTITULO") + "  ·  v" + str(ProjectSettings.get_setting(
			"application/config/version", "")), 20, 6, Color.WHITE))
	var isla := Escaparate.new()
	isla.ids.assign(["cirro", "lumen", "brasa", "coral", "raiz"])
	isla.destacado = 2
	isla.escala = 1.45
	isla.ancho_isla = 0.9
	isla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	isla.custom_minimum_size = Vector2(0, 420)
	var centro := CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var marco := Control.new()
	marco.custom_minimum_size = Vector2(680, 440)
	isla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.add_child(isla)
	centro.add_child(marco)
	columnas.add_child(centro)


func _pantalla_dificultad() -> void:
	var caja := _limpiar()
	caja.add_child(_titulo(Textos.t("DIFICULTAD"), 56, 14))
	var fila := _fila_tarjetas(caja)
	var tarjetas: Array[TarjetaSeleccion] = []
	for nivel in 3:
		var t := _tarjeta(TarjetaSeleccion.Tipo.DIFICULTAD, str(nivel), Vector2(290, 290))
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
	caja.add_child(_barra_inferior(func() -> void:
		if indice == 0:
			_ir_a(_pantalla_personaje.bind(1))
		else:
			_ir_a(_pantalla_mapa)))


## Galería de campeones: la misma ficha, solo para mirar.
func _pantalla_campeones() -> void:
	var caja := _plantel(Textos.t("CAMPEONES"), Datos.PERSONAJES[0], false, func(_id: String) -> void: pass)
	caja.add_child(_barra_inferior(Callable()))


## Ficha + cuadrícula. `al_elegir` recibe el id tocado ("" = aleatorio).
func _plantel(titulo: String, elegido: String, con_aleatorio: bool, al_elegir: Callable) -> VBoxContainer:
	var caja := _limpiar()
	caja.add_theme_constant_override("separation", 16)
	caja.add_child(_titulo(titulo, 48, 14))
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
	caja.add_child(_titulo(Textos.t("ELIGE_MAPA"), 56, 14))
	var fila := _fila_tarjetas(caja)
	var tarjetas: Array[TarjetaSeleccion] = []
	var opciones: Array[String] = Datos.MAPAS.duplicate()
	opciones.append("")
	for id in opciones:
		var tam := Vector2(330, 250) if id != "" else Vector2(180, 250)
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


func _pantalla_ajustes() -> void:
	var caja := _limpiar()
	caja.add_child(_titulo(Textos.t("AJUSTES"), 60, 14))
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
	caja.add_child(_titulo(Textos.t("ONLINE"), 56, 14))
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
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Paleta.CREMA_SOL
	estilo.set_corner_radius_all(18)
	estilo.set_border_width_all(4)
	estilo.border_color = Paleta.TINTA
	campo.add_theme_stylebox_override("normal", estilo)
	var foco := estilo.duplicate() as StyleBoxFlat
	foco.border_color = Paleta.AZUL_EQUIPO
	campo.add_theme_stylebox_override("focus", foco)
	campo.add_theme_color_override("font_color", Paleta.TINTA)
	campo.add_theme_color_override("font_placeholder_color", Paleta.ROCA)
	campo.add_theme_color_override("caret_color", Paleta.TINTA)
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
	caja.add_child(_barra_inferior(_volver))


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
	var config := {"mapa": mapa, "personajes": ids, "ia": _nivel_ia if _modo_ia else -1}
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


func _boton(texto: String, fondo: Color, color_texto: Color, accion: Callable,
		tam: Vector2 = Vector2(260, 72), tam_texto: int = 32) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tam
	b.add_theme_font_size_override("font_size", tam_texto)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, color_texto)
	b.add_theme_stylebox_override("normal", Hud._estilo_caja(fondo, 40))
	b.add_theme_stylebox_override("hover", Hud._estilo_caja(fondo.lightened(0.08), 40))
	b.add_theme_stylebox_override("pressed", Hud._estilo_caja(fondo.darkened(0.12), 40))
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


## "Volver" a la izquierda y, si hay `siguiente`, el botón de avanzar a la derecha.
func _barra_inferior(siguiente: Callable, texto: String = "") -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 40)
	fila.add_child(_boton("◀ " + Textos.t("VOLVER"), Paleta.NUBE, Paleta.TINTA, _volver, Vector2(240, 68), 28))
	if siguiente.is_valid():
		var t := texto if texto != "" else Textos.t("SIGUIENTE") + " ▶"
		fila.add_child(_boton(t, Paleta.CORAL, Color.WHITE, siguiente, Vector2(300, 68), 30))
	return fila
