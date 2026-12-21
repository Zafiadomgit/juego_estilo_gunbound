extends SceneTree
## Capturas de la pantalla de inicio a lo largo del tiempo, para revisar su animación
## (entrada del logo y botones, disparo del héroe con su proyectil, cambio de héroe).
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_menu.gd -- <carpeta>

const MOMENTOS := [0.15, 0.35, 0.6, 1.2, 2.95, 3.05, 3.2, 3.4, 3.7, 7.1, 7.3, 7.6]
var _carpeta: String = "user://capturas"
var _t: float = 0.0
var _siguiente: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	Config.tutorial_visto = true
	root.add_child(load("res://escenas/main.tscn").instantiate())


func _process(delta: float) -> bool:
	_t += delta
	if _siguiente < MOMENTOS.size() and _t >= MOMENTOS[_siguiente]:
		root.get_texture().get_image().save_png("%s/%02d-%.2f.png" % [_carpeta, _siguiente, _t])
		_siguiente += 1
	return _siguiente >= MOMENTOS.size()
