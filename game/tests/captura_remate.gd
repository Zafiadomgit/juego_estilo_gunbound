extends SceneTree
## Capturas del remate de cada ulti sobre un rival (v0.6.1), para revisar el aspecto.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_remate.gd -- <carpeta>

const CAMPEONES := ["cirro", "brasa", "lumen", "coral", "raiz"]

var _main: Node
var _frame: int = 0
var _carpeta: String = "user://capturas"
var _pasos: Array = []
var _figura: Node2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)
	_pasos.append([20, _jugar])
	var f := 120
	for c in CAMPEONES:
		_pasos.append([f, _lanzar.bind(c)])
		# Uno a mitad del remate y otro al irse.
		_pasos.append([f + 22, _capturar.bind("remate-%s-1" % c)])
		_pasos.append([f + 55, _capturar.bind("remate-%s-2" % c)])
		f += 210


func _juego() -> Juego:
	return _main.get("_juego")


func _jugar() -> void:
	Config.tutorial_visto = true
	(_main.get("_personajes") as Array).assign(["brasa", "coral"])
	_main.set("_mapa", "pradera_flotante")
	_main.set("_nivel_ia", 1)
	_main.set("_modo_ia", false)  # sin IA: nadie dispara y la cámara no se va
	_main.call("_jugar")


func _lanzar(campeon: String) -> void:
	# Sobre el jugador del turno, que es al que mira la cámara.
	_figura = (_juego().get("_personajes") as Array)[_juego().partida.activo]
	(_juego().get("_remate") as RemateUlti).lanzar(_figura, campeon)


## Guarda un recorte de 480x360 alrededor del personaje.
func _capturar(nombre: String) -> void:
	var p: Vector2 = _figura.get_global_transform_with_canvas().origin
	var img := root.get_texture().get_image()
	var r := Rect2i(int(p.x) - 240, int(p.y) - 270, 480, 360)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png("%s/%s.png" % [_carpeta, nombre])


func _process(_delta: float) -> bool:
	_frame += 1
	for paso in _pasos:
		if paso[0] == _frame:
			(paso[1] as Callable).call()
	return _frame > int(_pasos[-1][0]) + 5
