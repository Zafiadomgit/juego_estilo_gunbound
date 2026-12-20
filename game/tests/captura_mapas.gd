extends SceneTree
## Capturas de los tres mapas (cielo, islas, terreno y decorado) para revisar el
## aspecto. Abre un cráter al centro de la pantalla para ver el borde al rojo.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_mapas.gd -- <carpeta>

const MAPAS := ["pradera_flotante", "canon_ceniza", "bosque_cristal"]
const PJS := [["brasa", "coral"], ["cirro", "raiz"], ["lumen", "brasa"]]

var _main: Node
var _frame: int = 0
var _carpeta: String = "user://capturas"
var _pasos: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)
	var f := 20
	for i in MAPAS.size():
		_pasos.append([f, _jugar.bind(MAPAS[i], PJS[i])])
		_pasos.append([f + 60, _crater])
		_pasos.append([f + 66, _capturar.bind("mapa-%d-%s" % [i + 1, MAPAS[i]])])
		_pasos.append([f + 150, _capturar.bind("mapa-%d-%s-frio" % [i + 1, MAPAS[i]])])
		f += 170


func _juego() -> Juego:
	return _main.get("_juego")


func _jugar(mapa: String, ids: Array) -> void:
	Config.tutorial_visto = true
	if _juego():
		_juego().salir_al_menu.emit()
	(_main.get("_personajes") as Array).assign(ids)
	_main.set("_mapa", mapa)
	_main.set("_nivel_ia", 1)
	_main.set("_modo_ia", true)
	_main.call("_jugar")


## Cráter en la superficie, cerca del primer jugador, para ver el borde al rojo.
func _crater() -> void:
	var p: Partida = _juego().partida
	var j := p.jugadores[0]
	var x := int(j.x / Fijo.ESCALA) + 140
	var y := p.terreno.primer_solido_bajo(x, 0)
	p.terreno.excavar(x, y + 6, 34)


func _capturar(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_carpeta, nombre])


func _process(_delta: float) -> bool:
	_frame += 1
	for p in _pasos:
		if p[0] == _frame:
			(p[1] as Callable).call()
	return _frame > int(_pasos[-1][0]) + 2
