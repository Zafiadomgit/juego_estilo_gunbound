class_name Cinematica
extends CanvasLayer
## Cinemática de una ulti: el vídeo del campeón a pantalla completa, encima del
## combate y del HUD. Se salta tocando la pantalla. Al acabar (o al saltarla) se
## funde a negro y avisa con `terminada`, y el juego enseña el remate de la ulti
## sobre el rival alcanzado (RemateUlti), enlazando con el último plano del vídeo.
##
## Los vídeos están en assets/cinematicas/<campeón>.ogv (Theora, el formato que
## reproduce Godot), convertidos de docs/arte/cinematicas/videos-v2/*.mp4.

signal terminada

## Cuándo se ven: siempre, solo la primera vez que se lanza cada ulti, o nunca.
enum Modo { SIEMPRE, PRIMERA_VEZ, NUNCA }

const SALIDA := 0.25

var fuente: Font
var _video: VideoStreamPlayer
var _fondo: ColorRect
var _acabando: bool = false


static func ruta(campeon: String) -> String:
	return "res://assets/cinematicas/%s.ogv" % campeon


## ¿Hay que poner la cinemática de `campeon`? Depende de los ajustes y de que
## tenga vídeo (Raíz aún no tiene: solo usa el remate).
static func toca(campeon: String) -> bool:
	if not ResourceLoader.exists(ruta(campeon)):
		return false
	match Config.cinematicas:
		Modo.NUNCA:
			return false
		Modo.PRIMERA_VEZ:
			return not campeon in Config.cinematicas_vistas
	return true


func reproducir(campeon: String) -> void:
	layer = 50
	if not campeon in Config.cinematicas_vistas:
		Config.cinematicas_vistas.append(campeon)
		Config.guardar()
	_fondo = ColorRect.new()
	_fondo.color = Color.BLACK
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo.gui_input.connect(_al_tocar)
	add_child(_fondo)
	# El vídeo es 16:9: en pantallas más anchas queda centrado con bandas negras.
	var marco := AspectRatioContainer.new()
	marco.ratio = 16.0 / 9.0
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(marco)
	_video = VideoStreamPlayer.new()
	_video.stream = load(ruta(campeon))
	_video.expand = true
	_video.bus = "Efectos"
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.finished.connect(_terminar)
	marco.add_child(_video)
	var aviso := Label.new()
	aviso.text = Textos.t("TOCA_SALTAR")
	if fuente:
		aviso.add_theme_font_override("font", fuente)
	aviso.add_theme_font_size_override("font_size", 22)
	aviso.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	aviso.add_theme_constant_override("outline_size", 6)
	aviso.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso.position -= Vector2(24, 18)
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(aviso)
	# Entra con un fundido corto desde el destello violeta de la ulti.
	_fondo.modulate.a = 0.0
	create_tween().tween_property(_fondo, "modulate:a", 1.0, 0.15)
	_video.play()


func _al_tocar(evento: InputEvent) -> void:
	if (evento is InputEventScreenTouch and evento.pressed) \
			or (evento is InputEventMouseButton and evento.pressed):
		_terminar()


func _unhandled_input(evento: InputEvent) -> void:
	# En el PC también se salta con cualquier tecla.
	if evento is InputEventKey and evento.pressed and not evento.echo:
		_terminar()


func _terminar() -> void:
	if _acabando:
		return
	_acabando = true
	var t := create_tween()
	t.tween_property(_fondo, "modulate:a", 0.0, SALIDA)
	t.tween_callback(func() -> void:
		_video.stop()
		terminada.emit()
		queue_free())
