extends SceneTree
## Captura de la pantalla de inicio (y de la ficha de personaje) para revisar la isla.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_inicio.gd -- <carpeta>

var _main: Node
var _frame: int = 0
var _carpeta: String = "user://capturas"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	Config.tutorial_visto = true
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 40:
		root.get_texture().get_image().save_png("%s/inicio.png" % _carpeta)
	return _frame > 42
