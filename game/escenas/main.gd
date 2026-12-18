extends Node
## Punto de entrada: muestra el menú y arranca el combate.

var _fuente: Font
var _negrita: Font
var _menu: Control
var _capa_menu: CanvasLayer
var _juego: Juego
var _tema: Theme


func _ready() -> void:
	_fuente = load("res://assets/fuentes/Fredoka-latin.woff2")
	var variacion := FontVariation.new()
	variacion.base_font = _fuente
	variacion.variation_embolden = 0.6
	_negrita = variacion
	# Tema global: Fredoka en todos los textos.
	var tema := Theme.new()
	tema.default_font = _negrita
	tema.default_font_size = 26
	_tema = tema
	_mostrar_menu()


func _mostrar_menu() -> void:
	if _juego:
		_juego.queue_free()
		_juego = null
	_capa_menu = CanvasLayer.new()
	add_child(_capa_menu)
	var fondo := Fondo.new()
	_capa_menu.add_child(fondo)
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.theme = _tema
	_capa_menu.add_child(_menu)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 22)
	_menu.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Fendaria: Skyfire"
	titulo.add_theme_font_size_override("font_size", 92)
	titulo.add_theme_color_override("font_color", Paleta.CREMA_SOL)
	titulo.add_theme_color_override("font_outline_color", Paleta.TINTA)
	titulo.add_theme_constant_override("outline_size", 22)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var sub := Label.new()
	sub.text = "Prototipo · Hito 1"
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.add_theme_color_override("font_outline_color", Paleta.TINTA)
	sub.add_theme_constant_override("outline_size", 10)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(sub)
	var jugar := Button.new()
	jugar.text = "2 jugadores en este móvil"
	jugar.custom_minimum_size = Vector2(520, 96)
	jugar.add_theme_font_size_override("font_size", 34)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		jugar.add_theme_color_override(estado, Color.WHITE)
	jugar.add_theme_stylebox_override("normal", Hud._estilo_caja(Paleta.CORAL, 48))
	jugar.add_theme_stylebox_override("hover", Hud._estilo_caja(Paleta.CORAL.lightened(0.08), 48))
	jugar.add_theme_stylebox_override("pressed", Hud._estilo_caja(Paleta.CORAL.darkened(0.12), 48))
	jugar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	jugar.pressed.connect(_jugar)
	var centro := CenterContainer.new()
	centro.add_child(jugar)
	caja.add_child(centro)
	var ayuda := Label.new()
	ayuda.text = "Mantén DISPARAR para cargar la potencia y suelta para tirar.\nArrastra el mapa con el dedo para mirar."
	ayuda.add_theme_font_size_override("font_size", 22)
	ayuda.add_theme_color_override("font_color", Paleta.TINTA)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(ayuda)
	# Centra la caja una vez calculado su tamaño.
	caja.reset_size()
	var tam := caja.get_combined_minimum_size()
	caja.offset_left = -tam.x / 2.0
	caja.offset_right = tam.x / 2.0
	caja.offset_top = -tam.y / 2.0
	caja.offset_bottom = tam.y / 2.0
	var sonido := Sonido.new()
	_menu.add_child(sonido)
	sonido.musica.call_deferred("res://assets/audio/music/title.ogg")


func _jugar() -> void:
	_capa_menu.queue_free()
	_juego = Juego.new()
	add_child(_juego)
	_juego.salir_al_menu.connect(_mostrar_menu)
	_juego.iniciar(Time.get_ticks_usec() & 0x7FFFFFFF, _fuente, _negrita)
