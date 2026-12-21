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
	# Logo pintado (v0.6.7); si faltase la imagen, el de texto con degradado.
	var tex_logo := ArteHud.textura("res://assets/ui/logo.png")
	if tex_logo:
		var logo := TextureRect.new()
		logo.texture = tex_logo
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.position = Vector2(40, 8)
		logo.size = Vector2(470, 262)
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Brillo que barre el logo de vez en cuando (sombreador sobre la textura).
		var brillo := ShaderMaterial.new()
		brillo.shader = _SOMBREADOR_BRILLO
		logo.material = brillo
		_menu.add_child(logo)
		_animar_logo(logo)
	else:
		var logo_texto := Logo.new()
		logo_texto.fuente = _negrita
		logo_texto.position = Vector2(64, 40)
		logo_texto.size = Vector2(560, 180)
		logo_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_menu.add_child(logo_texto)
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
		var bola := StyleBoxFlat.new()
		bola.bg_color = Paleta.CORAL
		bola.set_corner_radius_all(15)
		bola.border_color = Color.WHITE
		bola.set_border_width_all(2)
		aviso.add_theme_stylebox_override("normal", bola)
		aviso.position = Vector2(60, -4)
		aviso.size = Vector2(30, 30)
		aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pase.add_child(aviso)
	_menu.add_child(pase)
	# Los botones entran escalonados desde la izquierda.
	for i in [jugar, local, online, campeones, ajustes, pase].size():
		var b: Control = [jugar, local, online, campeones, ajustes, pase][i]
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
	logo.scale = Vector2(0.8, 0.8)
	logo.modulate.a = 0.0
	var entrada := logo.create_tween().set_parallel()
	entrada.tween_property(logo, "position", reposo, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(logo, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(logo, "modulate:a", 1.0, 0.3)
	entrada.chain().tween_callback(func() -> void:
		var flota := logo.create_tween().set_loops()
		flota.tween_property(logo, "position:y", reposo.y - 5.0, 1.8).set_trans(Tween.TRANS_SINE)
		flota.tween_property(logo, "position:y", reposo.y + 2.0, 1.8).set_trans(Tween.TRANS_SINE)
		var mece := logo.create_tween().set_loops()
		mece.tween_property(logo, "rotation", deg_to_rad(0.8), 2.6).set_trans(Tween.TRANS_SINE)
		mece.tween_property(logo, "rotation", deg_to_rad(-0.8), 2.6).set_trans(Tween.TRANS_SINE))


## Entrada de un botón: se desliza desde la izquierda con un pequeño rebote.
func _entrar_desde_izquierda(b: Control, retraso: float) -> void:
	var destino := b.position
	b.position = destino - Vector2(120, 0)
	b.modulate.a = 0.0
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "position", destino, 0.45).set_delay(retraso) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "modulate:a", 1.0, 0.25).set_delay(retraso)


## Botón de pastilla pintada (marco de latón del kit del HUD), con el interior teñido
## de `color` y el texto encima; `sub` es una línea pequeña opcional debajo.
func _boton_pintado(texto: String, sub: String, color: Color, color_texto: Color, tam: Vector2,
		tam_texto: int, accion: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = ArteHud.tenida("pastilla", color)
	b.texture_pressed = ArteHud.tenida("pastilla", color.darkened(0.15))
	b.texture_hover = ArteHud.tenida("pastilla", color.lightened(0.06))
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.size = tam
	b.custom_minimum_size = tam
	b.pressed.connect(accion)
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", -8)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caja)
	caja.add_child(_etiqueta(texto, tam_texto, color_texto))
	if sub != "":
		caja.add_child(_etiqueta(sub, 18, color_texto))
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
		l.add_theme_color_override("font_outline_color", Color("#26141C"))
		l.add_theme_constant_override("outline_size", maxi(4, tam / 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Icono pintado que asoma por el extremo izquierdo de una pastilla; el texto se
## corre a la derecha para dejarle sitio.
func _poner_icono(boton: TextureButton, nombre: String) -> void:
	var tex := ArteHud.icono(nombre)
	if tex == null:
		return
	var icono := TextureRect.new()
	icono.texture = tex
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.position = Vector2(-16, -6)
	icono.size = Vector2(64, 64)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(icono)
	var caja := boton.get_child(0) as Control
	caja.offset_left = 36
	caja.offset_right = -6


## Botón redondo de utilidad (84 px) con un icono pintado y su nombre debajo. Sin
## icono (`""`) dibuja un engranaje (Ajustes: aún no hay icono pintado para eso).
func _boton_redondo(icono: String, texto: String, accion: Callable) -> Control:
	var raiz := Control.new()
	raiz.size = Vector2(84, 112)
	var b := TextureButton.new()
	b.texture_normal = ArteHud.tenida("boton", Paleta.CREMA_SOL)
	b.texture_pressed = ArteHud.tenida("boton", Paleta.CREMA_SOL.darkened(0.15))
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.size = Vector2(84, 84)
	b.pressed.connect(accion)
	raiz.add_child(b)
	var dibujo := Control.new()
	dibujo.size = Vector2(84, 84)
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := ArteHud.icono(icono) if icono != "" else null
	dibujo.draw.connect(func() -> void:
		if tex:
			dibujo.draw_texture_rect(tex, Rect2(Vector2(17, 17), Vector2(50, 50)), false)
		else:
			_engranaje(dibujo, Vector2(42, 42), 19.0))
	b.add_child(dibujo)
	var l := _etiqueta(texto, 17, Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("#26141C"))
	l.add_theme_constant_override("outline_size", 5)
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
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(Estilo.FONDO, 0.92)
	estilo.set_corner_radius_all(32)
	estilo.set_border_width_all(3)
	estilo.border_color = Estilo.FILO
	campo.add_theme_stylebox_override("normal", estilo)
	var foco := estilo.duplicate() as StyleBoxFlat
	foco.border_color = Paleta.AZUL_EQUIPO
	campo.add_theme_stylebox_override("focus", foco)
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
	caja.add_child(_barra_inferior(_volver, Textos.t("LISTO")))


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


## Botón de texto. Los claros (crema, nube) son de cristal oscuro con filo de oro;
## los de color (coral, azul…) son pastillas de ese color.
func _boton(texto: String, fondo: Color, color_texto: Color, accion: Callable,
		tam: Vector2 = Vector2(260, 72), tam_texto: int = 32) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tam
	b.add_theme_font_size_override("font_size", tam_texto)
	var claro := fondo.get_luminance() > 0.7
	var texto_color := Estilo.TEXTO if claro else color_texto
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, texto_color)
	b.add_theme_color_override("font_outline_color", Color("#0B1020"))
	b.add_theme_constant_override("outline_size", 6)
	var normal := Estilo.estilo_panel(int(tam.y / 2.0), Estilo.FILO if claro else fondo.darkened(0.45),
			Estilo.FONDO if claro else fondo, 0.92, 10)
	var encima := normal.duplicate() as StyleBoxFlat
	encima.bg_color = normal.bg_color.lightened(0.08)
	var pulsado := normal.duplicate() as StyleBoxFlat
	pulsado.bg_color = normal.bg_color.darkened(0.15)
	pulsado.shadow_offset = Vector2(0, 2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("pressed", pulsado)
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
	var t := _etiqueta(titulo.to_upper(), 50, Estilo.TEXTO)
	t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_outline_color", Color("#0B1020"))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	t.add_theme_constant_override("shadow_offset_y", 5)
	t.position = Vector2(128, 14)
	_menu.add_child(t)
	if sub != "":
		var l := _etiqueta(sub, 22, Estilo.FILO)
		l.position = Vector2(132, 76)
		_menu.add_child(l)
	# Línea dorada que remata la cabecera.
	var linea := ColorRect.new()
	linea.color = Color(Estilo.FILO, 0.55)
	linea.position = Vector2(128, 108)
	linea.size = Vector2(420, 3)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		var tex := ArteHud.icono("izquierda")
		if tex:
			ArteHud.dibujar_icono(self, tex, c, size.x * 0.5)
		else:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 0), c + Vector2(8, -14), c + Vector2(8, 14)]), Estilo.TEXTO)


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
		var late := 1.0 + 0.025 * sin(_t * 4.0)
		var r := Rect2(Vector2.ZERO, size)
		r = Rect2(r.get_center() - r.size * late / 2.0, r.size * late)
		Estilo.pastilla(self, r, Paleta.CORAL, _abajo)
		var dy := 3.0 if _abajo else 0.0
		var tam := 32
		var w := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var x := r.get_center().x - (w + 34) / 2.0
		Estilo.texto(self, fuente, Vector2(x, r.get_center().y + 12 + dy), texto, tam, Color.WHITE, -1,
				HORIZONTAL_ALIGNMENT_LEFT, 7)
		var p := Vector2(x + w + 22, r.get_center().y + dy)
		var flecha := PackedVector2Array([p + Vector2(12, 0), p + Vector2(-4, -13), p + Vector2(-4, 13)])
		var sombra := PackedVector2Array()
		for q in flecha:
			sombra.append(q + Vector2(0, 3))
		draw_colored_polygon(sombra, Color(0, 0, 0, 0.35))
		draw_colored_polygon(flecha, Color.WHITE)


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
		var c := Vector2(74, r.get_center().y)
		for k in 8:
			var a := _t * 0.4 + TAU * k / 8.0
			draw_line(c + Vector2(cos(a), sin(a)) * 40.0, c + Vector2(cos(a), sin(a)) * 56.0, Color(col, 0.25), 5.0)
		Clasificatoria.dibujar_emblema(self, c, 38.0, p)
		var x := 140.0
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 36), Textos.t("CLASIFICATORIA").to_upper(), 20, Estilo.FILO)
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 70), Clasificatoria.nombre(p), 30, col.lightened(0.2))
		var linea := Textos.t("COLOCACION", [Clasificatoria.partidas, Clasificatoria.PARTIDAS_COLOCACION]) \
				if Clasificatoria.en_colocacion() else Textos.t("PL_N", [p]) + " · " + \
				Textos.t("VICTORIAS_N", [Clasificatoria.victorias, Clasificatoria.partidas])
		Estilo.texto(self, fuente, Vector2(x, r.position.y + 96), linea, 17, Estilo.TEXTO_SUAVE)
		var boton := Rect2(Vector2(x, r.position.y + 106), Vector2(size.x - x - 20, 34))
		Estilo.pastilla(self, boton, Color("#8A5CF0"), _abajo)
		Estilo.texto(self, fuente, Vector2(boton.position.x, boton.position.y + 25), Textos.t("ONLINE_BUSCAR_LIGA"),
				19, Color.WHITE, boton.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
