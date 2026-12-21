extends SceneTree
## Captura de la pantalla del pase de temporada con progreso de ejemplo (no se guarda).
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_pase.gd -- <carpeta>

var _carpeta: String = "user://capturas"
var _frame: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Textos.registrar()
	Textos.cambiar_idioma("es")
	PaseBatalla.reiniciar()
	PaseBatalla.xp = 4 * PaseBatalla.xp_por_nivel() + 170
	PaseBatalla.chispas = 150
	PaseBatalla.reclamadas = ["libre:1", "libre:2"]
	var fondo := TextureRect.new()
	fondo.texture = load("res://assets/mapas/pradera/fondo.jpg")
	fondo.size = Vector2(1280, 720)
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(fondo)
	root.add_child(Estilo.Velo.new())
	var p := PantallaPase.new()
	p.fuente = load("res://assets/fuentes/Fredoka-latin.woff2")
	p.position = Vector2(0, 128)
	p.size = Vector2(1280, 580)
	root.add_child(p)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 30:
		root.get_texture().get_image().save_png(_carpeta + "/pase.png")
	return _frame > 31
