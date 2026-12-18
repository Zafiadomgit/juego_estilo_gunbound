extends Node
## Punto de entrada: menús (inicio, dificultad, personajes, mapa, ajustes) y arranque
## del combate. Las pantallas se construyen por código y se cambian con `_ir_a()`.
##
## Flujo:
##   Inicio ─┬─ Contra la IA → Dificultad → Tu personaje → Personaje de la IA → Mapa → Juego
##           ├─ 2 jugadores  → Personaje J1 → Personaje J2 → Mapa → Juego
##           └─ Ajustes (idioma, música, efectos, tutorial)

var _fuente: Font
var _negrita: Font
var _tema: Theme
var _capa_menu: CanvasLayer
var _fondo: Fondo
var _menu: Control
var _sonido: Sonido
var _juego: Juego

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
	_abrir_menu()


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
	var caja := _limpiar()
	caja.add_child(_titulo("Fendaria: Skyfire", 92, 22))
	caja.add_child(_titulo(Textos.t("SUBTITULO"), 30, 10, Color.WHITE))
	caja.add_child(_desfile())
	caja.add_child(_centrado(_boton(Textos.t("JUGAR_IA"), Paleta.CORAL, Color.WHITE, func() -> void:
		_modo_ia = true
		_ir_a(_pantalla_dificultad), Vector2(520, 92))))
	caja.add_child(_centrado(_boton(Textos.t("JUGAR_LOCAL"), Paleta.CREMA_SOL, Paleta.TINTA, func() -> void:
		_modo_ia = false
		_ir_a(_pantalla_personaje.bind(0)), Vector2(520, 80))))
	caja.add_child(_centrado(_boton(Textos.t("AJUSTES"), Paleta.NUBE, Paleta.TINTA,
			func() -> void: _ir_a(_pantalla_ajustes), Vector2(300, 64), 26)))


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
func _pantalla_personaje(indice: int) -> void:
	var caja := _limpiar()
	var titulo: String
	if _modo_ia:
		titulo = Textos.t("ELIGE_PERSONAJE") if indice == 0 else Textos.t("ELIGE_RIVAL")
	else:
		titulo = Textos.t("ELIGE_PERSONAJE_J", [indice + 1])
	caja.add_child(_titulo(titulo, 50, 14))
	var fila := _fila_tarjetas(caja)
	var opciones: Array[String] = Datos.PERSONAJES.duplicate()
	if indice == 1:
		opciones.append("")  # Aleatorio.
	if _personajes[indice] == "" and indice == 0:
		_personajes[indice] = "brasa"
	var tarjetas: Array[TarjetaSeleccion] = []
	for id in opciones:
		var tam := Vector2(300, 470) if id != "" else Vector2(170, 470)
		var t := _tarjeta(TarjetaSeleccion.Tipo.PERSONAJE, id, tam)
		t.seleccionada = id == _personajes[indice]
		t.elegida.connect(func() -> void:
			_personajes[indice] = id
			_sonido.sfx("click", -6.0)
			for otra in tarjetas:
				otra.seleccionada = otra.id == id)
		fila.add_child(t)
		tarjetas.append(t)
	caja.add_child(_barra_inferior(func() -> void:
		if indice == 0:
			_ir_a(_pantalla_personaje.bind(1))
		else:
			_ir_a(_pantalla_mapa)))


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
	caja.add_child(_centrado(_boton(Textos.t("VER_TUTORIAL"), Paleta.NUBE, Paleta.TINTA, func() -> void:
		var t := Tutorial.new()
		t.fuente = _negrita
		_menu.add_child(t), Vector2(460, 76))))
	caja.add_child(_barra_inferior(Callable()))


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


## Los tres personajes desfilando en la pantalla de inicio.
func _desfile() -> Control:
	var d := Desfile.new()
	d.custom_minimum_size = Vector2(0, 130)
	return d


class Desfile extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y - 6)
		var ids := ["cirro", "brasa", "raiz"]
		for i in 3:
			var p := c + Vector2((i - 1) * 170.0, -absf(sin(_t * 3.0 + i)) * 6.0)
			DibujoPersonajes.elipse(self, p + Vector2(0, 2), Vector2(30, 6), Color(Paleta.TINTA, 0.25))
			draw_set_transform(p, 0.0, Vector2(-1.6 if i == 2 else 1.6, 1.6))
			DibujoPersonajes.dibujar(self, ids[i], _t + i, 35.0 + sin(_t + i) * 10.0, 0.0, -1.0 if i == 2 else 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
