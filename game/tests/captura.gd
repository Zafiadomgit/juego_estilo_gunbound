extends SceneTree
## Saca capturas del juego (menú, apuntando, proyectil en vuelo, impacto) para
## revisar el aspecto sin un móvil. Necesita una ventana real (no --headless):
##   xvfb-run godot --rendering-driver opengl3 -s res://tests/captura.gd -- <carpeta>

var _main: Node
var _frame: int = 0
var _carpeta: String = "user://capturas"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	var juego: Juego = _main.get("_juego")
	match _frame:
		30:
			_capturar("1-menu")
			_main.call("_jugar")
		120:
			juego = _main.get("_juego")
			juego.partida.jugador_activo().angulo = 58
			juego.call("_empezar_carga")
		200:
			_capturar("2-apuntando")
		210:
			juego.set("_potencia", 52)
			juego.call("_terminar_carga")
		230:
			_capturar("3-vuelo")
	if _frame > 230 and juego and juego.partida.fase == Partida.Fase.ASENTANDO and not has_meta("explosion"):
		set_meta("explosion", true)
		set_meta("frame_explosion", _frame)
	if has_meta("frame_explosion") and _frame == int(get_meta("frame_explosion")) + 4:
		_capturar("4-impacto")
	if has_meta("frame_explosion") and _frame == int(get_meta("frame_explosion")) + 90:
		_capturar("5-tras-impacto")
		return true
	return _frame > 1500


func _capturar(nombre: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_carpeta, nombre])
	print("captura: ", nombre)
