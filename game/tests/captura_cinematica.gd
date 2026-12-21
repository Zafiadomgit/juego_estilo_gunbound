extends SceneTree
## Ulti de verdad con cinemática (v0.6.3): Cirro (IA difícil, con la barra llena)
## dispara su ulti a Brasa. Hace capturas cada 0,7 s para ver el vídeo, el salto
## al combate y el remate sobre el rival.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_cinematica.gd -- <carpeta> [campeón]

var _main: Node
var _carpeta: String = "user://capturas"
var _campeon: String = "cirro"
var _inicio: int = 0
var _siguiente: int = 0
var _n: int = 0
var _listo: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	if args.size() > 1:
		_campeon = args[1]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	Config.tutorial_visto = true
	Config.cinematicas = Cinematica.Modo.SIEMPRE
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)


func _empezar() -> void:
	(_main.get("_personajes") as Array).assign([_campeon, "brasa"])
	_main.set("_mapa", "pradera_flotante")
	_main.set("_nivel_ia", 2)
	_main.set("_modo_ia", true)
	_main.call("_jugar")
	var juego: Juego = _main.get("_juego")
	# El jugador 1 también lo lleva una IA difícil, con la ulti cargada.
	juego.set("_ia", IA.new(2, 0, 3))
	var j := juego.partida.jugadores[0]
	j.carga_ulti = int(juego.partida.reglas["ulti_carga_max"])
	_inicio = Time.get_ticks_msec()
	_siguiente = _inicio + 2500


func _process(_delta: float) -> bool:
	if not _listo:
		_listo = true
		_empezar.call_deferred()
		return false
	if _inicio == 0:
		return false
	var ahora := Time.get_ticks_msec()
	if ahora >= _siguiente:
		root.get_texture().get_image().save_jpg("%s/%02d.jpg" % [_carpeta, _n], 0.8)
		_n += 1
		_siguiente = ahora + 450
	return ahora - _inicio > 20000
