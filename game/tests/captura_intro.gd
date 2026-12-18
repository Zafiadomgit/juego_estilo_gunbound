extends SceneTree
## Capturas de la intro de Lumen Studio en varios momentos. Uso (desde game/):
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_intro.gd -- <carpeta>

var _frame: int = 0
var _carpeta: String = "user://capturas"
const MOMENTOS := {40: "intro-1-convergencia", 80: "intro-2-estallido", 150: "intro-3-forja",
		215: "intro-4-brillo", 260: "intro-5-final"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	root.add_child(load("res://escenas/main.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frame += 1
	if MOMENTOS.has(_frame):
		root.get_texture().get_image().save_png("%s/%s.png" % [_carpeta, MOMENTOS[_frame]])
		print("captura: ", MOMENTOS[_frame])
	return _frame > 270
