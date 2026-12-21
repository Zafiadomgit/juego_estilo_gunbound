extends SceneTree
## Captura de las animaciones de caminar, cargar y disparar de los cinco campeones,
## sin partida: cada uno anda un trecho, carga la potencia y dispara.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_animacion.gd -- <carpeta>

const IDS := ["brasa", "cirro", "raiz", "lumen", "coral"]
var _carpeta: String = "user://capturas"
var _figuras: Array[PersonajeRender] = []
var _frame: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	var fondo := ColorRect.new()
	fondo.color = Color("#7FB3D9")
	fondo.size = Vector2(1280, 720)
	root.add_child(fondo)
	var mundo := Node2D.new()
	mundo.scale = Vector2(1.6, 1.6)
	root.add_child(mundo)
	for i in IDS.size():
		var j := JugadorSim.new()
		j.personaje = Datos.personaje(IDS[i])
		j.x = (60 + (i / 3) * 340) * Fijo.ESCALA
		j.y = int((120 + (i % 3) * 140) * Fijo.ESCALA)
		j.angulo = 40
		var f := PersonajeRender.new()
		f.jugador = j
		mundo.add_child(f)
		_figuras.append(f)
		# Copia quieta al lado, para comparar el tamaño de pie con el de la hoja de andar.
		var jq := JugadorSim.new()
		jq.personaje = j.personaje
		jq.x = j.x + 200 * Fijo.ESCALA
		jq.y = j.y
		jq.angulo = 40
		var q := PersonajeRender.new()
		q.jugador = jq
		mundo.add_child(q)


func _process(_delta: float) -> bool:
	_frame += 1
	for f in _figuras:
		if _frame < 60:
			# Caminar a ritmo de partida (~1,3 px de juego por fotograma).
			f.jugador.x += int(1.3 * Fijo.ESCALA)
		elif _frame < 100:
			f.carga = (_frame - 60) / 40.0
		elif _frame == 100:
			f.carga = -1.0
			f.disparo()
	if (_frame % 4 == 0 or (_frame > 100 and _frame < 116)) and _frame <= 132:
		root.get_texture().get_image().save_png("%s/%03d.png" % [_carpeta, _frame])
	return _frame > 134
