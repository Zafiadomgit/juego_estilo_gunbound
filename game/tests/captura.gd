extends SceneTree
## Saca capturas del juego (menús, tutorial y combates en los tres mapas) para revisar
## el aspecto sin un móvil. Necesita una ventana real (no --headless):
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura.gd -- <carpeta> [es|en]

var _main: Node
var _frame: int = 0
var _carpeta: String = "user://capturas"
var _pasos: Array = []
var _idioma: String = "es"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_carpeta = args[0]
	if args.size() > 1:
		_idioma = args[1]
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.set_meta("sin_intro", true)
	# Cosméticos de muestra (v0.7.5), solo en memoria: se ven en los combates.
	Cosmeticos.sin_disco = true
	PaseBatalla.sin_disco = true
	Cosmeticos.cargar()
	Cosmeticos.comprados.append_array(["rastro:arcoiris", "explosion:confeti", "titulo:rey_viento",
			"marco:brasa", "emblema:corona"])
	Cosmeticos.equipados = {"rastro": "arcoiris", "explosion": "confeti", "titulo": "rey_viento",
			"marco": "brasa", "emblema": "corona"}
	_main = load("res://escenas/main.tscn").instantiate()
	root.add_child(_main)
	# Guion: [frame, acción]. Las acciones llaman a las mismas funciones que los botones.
	_pasos = [
		[20, func() -> void:
			Config.idioma = _idioma
			Textos.cambiar_idioma(_idioma)
			Config.tutorial_visto = true
			_main.call("_pantalla_inicio")],
		[40, _capturar.bind("01-inicio")],
		[42, func() -> void:
			_main.set("_modo_ia", true)
			_main.call("_ir_a", Callable(_main, "_pantalla_dificultad"))],
		[60, _capturar.bind("02-dificultad")],
		[62, func() -> void:
			(_main.get("_personajes") as Array)[0] = "lumen"
			_main.call("_ir_a", Callable(_main, "_pantalla_personaje").bind(0))],
		[90, _capturar.bind("03-personaje")],
		[92, func() -> void:
			(_main.get("_personajes") as Array)[1] = "raiz"
			_main.call("_ir_a", Callable(_main, "_pantalla_mapa"))],
		[110, func() -> void:
			_main.set("_mapa", "canon_ceniza")
			_main.call("_pantalla_mapa")],
		[130, _capturar.bind("04-mapa")],
		[132, func() -> void: _main.call("_pantalla_ajustes")],
		[150, _capturar.bind("05-ajustes")],
		[151, func() -> void:
			_main.call("_pantalla_campeones")
			for f in _main.get("_menu").find_children("*", "FichaPersonaje", true, false):
				f.mostrar("coral")],
		[180, _capturar.bind("05b-campeones")],
		# Combate 1: Cirro contra Raíz (IA) en el Cañón de ceniza.
		[182, func() -> void: _jugar("canon_ceniza", ["cirro", "raiz"], 2)],
		[190, func() -> void: _juego().mostrar_tutorial()],
		[215, _capturar.bind("06-tutorial")],
		[217, func() -> void:
			for c in _juego()._hud.get_children():
				if c is Tutorial:
					c.emit_signal("cerrado")
					c.queue_free()],
		[225, func() -> void: _preparar_turno_humano(52)],
		[285, _capturar.bind("07-ceniza-apuntando")],
		[287, func() -> void: _soltar(58)],
		[343, _capturar.bind("08-ceniza-vuelo")],
		# Combate 2: Raíz contra Brasa en el Bosque de cristal (muro de raíces).
		[700, func() -> void: _jugar("bosque_cristal", ["raiz", "brasa"], 1)],
		[720, func() -> void: _preparar_turno_humano(45, true)],
		[780, _capturar.bind("09-cristal-apuntando")],
		[782, func() -> void: _soltar(50)],
		[900, _capturar.bind("10-cristal-muro")],
		# Combate 3: Lumen contra Coral en la Pradera; turno de la IA.
		[1100, func() -> void: _jugar("pradera_flotante", ["lumen", "coral"], 1)],
		[1110, func() -> void:
			var p: Partida = _juego().partida
			p.activo = 1
			p.jugadores[1].vida = 520
			p.jugadores[0].items["curacion"] = 0],
		[1160, _capturar.bind("11-pradera-ia-pensando")],
		# Combate 4: Coral contra Lumen en el Cañón; racimo de esporas abriéndose.
		[1200, func() -> void: _jugar("canon_ceniza", ["coral", "lumen"], 1)],
		[1220, func() -> void: _preparar_turno_humano(62, true)],
		[1262, func() -> void: _soltar(64)],
		[1318, _capturar.bind("12-coral-racimo")],
		# Combate 5: Lumen contra Brasa en el Bosque; chispa rebotando.
		[1400, func() -> void: _jugar("bosque_cristal", ["lumen", "brasa"], 1)],
		[1420, func() -> void: _preparar_turno_humano(35)],
		[1462, func() -> void: _soltar(55)],
		[1530, _capturar.bind("14-lumen-chispa")],
		# Combate 6: Brasa con la ulti cargada (Meteoro) contra Coral.
		[1600, func() -> void: _jugar("pradera_flotante", ["brasa", "coral"], 1)],
		[1620, func() -> void:
			var p: Partida = _juego().partida
			p.jugadores[0].carga_ulti = int(p.reglas["ulti_carga_max"])
			p.jugadores[1].carga_ulti = 640
			_preparar_turno_humano(50, false, true)],
		[1680, _capturar.bind("16-ulti-lista")],
		[1682, func() -> void: _soltar(66)],
		[1730, _capturar.bind("17-ulti-meteoro")],
		# Resumen de fin de partida (con cifras de ejemplo).
		[1800, func() -> void:
			var est: Array[Dictionary] = _juego().get("_estadisticas")
			est[0].merge({"disparos": 9, "aciertos": 6, "dano": 1240, "mayor": 330}, true)
			est[1].merge({"disparos": 10, "aciertos": 4, "dano": 860, "mayor": 410}, true)
			_juego()._hud.mostrar_fin(Textos.t("GANA", [_juego()._hud.nombres[0]]), est, 0, 19)],
		[1860, _capturar.bind("15-resumen")],
		# Online: la pantalla del menú y una partida con el turno del rival (sin red:
		# la sala no está conectada, solo se ve la interfaz).
		[1870, func() -> void:
			_juego().salir_al_menu.emit()],
		[1880, func() -> void: _main.call("_ir_a", Callable(_main, "_pantalla_online"))],
		[1900, func() -> void:
			var estado: Label = _main.get("_estado_online")
			estado.text = Textos.t("ONLINE_ESPERANDO", ["K7R2M"])],
		[1910, _capturar.bind("18-online")],
		[1912, func() -> void:
			var sala := SalaOnline.new()
			_main.add_child(sala)
			_main.set("_sala", sala)
			_main.call("_jugar_online", {"semilla": 555, "mapa": "canon_ceniza",
					"personajes": ["lumen", "coral"], "local": 0})],
		[1940, func() -> void:
			var p: Partida = _juego().partida
			p.activo = 1],
		[1990, _capturar.bind("19-online-turno-rival")],
		# v0.7.3: pase de batalla y ventana de potenciadores.
		[1992, func() -> void:
			_juego().salir_al_menu.emit()],
		[2002, func() -> void: _main.call("_ir_a", Callable(_main, "_pantalla_pase"))],
		[2040, _capturar.bind("20-pase")],
		[2042, func() -> void: _main.call("_ir_a", Callable(_main, "_pantalla_personaje").bind(0))],
		[2070, func() -> void:
			for s in _main.get("_menu").find_children("*", "SelectorPotenciadores", true, false):
				s.abrir()],
		[2100, _capturar.bind("21-potenciadores")],
		# v0.7.5: tienda (con chispas para ver precios en oro y una confirmación) y retos.
		[2102, func() -> void:
			for v in root.find_children("*", "Control", true, false):
				if v is SelectorPotenciadores.VentanaPotenciadores:
					v.queue_free()
			PaseBatalla.chispas = 420
			_main.call("_ir_a", Callable(_main, "_pantalla_tienda"))],
		[2130, func() -> void:
			for t in _main.get("_menu").find_children("*", "PantallaTienda", true, false):
				t.tocar(2)],
		[2150, _capturar.bind("22-tienda")],
		[2152, func() -> void:
			for t in _main.get("_menu").find_children("*", "PantallaTienda", true, false):
				t.cambiar_categoria("explosion")],
		[2170, _capturar.bind("23-tienda-explosiones")],
		[2172, func() -> void: _main.call("_ir_a", Callable(_main, "_pantalla_retos"))],
		[2200, _capturar.bind("24-retos")],
		[2202, func() -> void: _main.call("_pantalla_inicio")],
		[2240, _capturar.bind("25-inicio")],
	]


func _juego() -> Juego:
	return _main.get("_juego")


func _jugar(mapa: String, ids: Array, nivel: int) -> void:
	if _juego():
		_juego().salir_al_menu.emit()
	(_main.get("_personajes") as Array).assign(ids)
	_main.set("_mapa", mapa)
	_main.set("_nivel_ia", nivel)
	_main.set("_modo_ia", true)
	_main.call("_jugar")


## Le da el turno al jugador humano y empieza a cargar.
func _preparar_turno_humano(angulo: int, especial: bool = false, ulti: bool = false) -> void:
	var p: Partida = _juego().partida
	p.activo = 0
	p.jugadores[0].mirando = 1
	p.jugadores[0].angulo = angulo
	p.jugadores[0].doble_pendiente = not especial and not ulti
	p.jugadores[1].escudo = 200
	# El HUD aún puede estar bloqueado si la partida empezó con el turno de la IA.
	_juego()._hud.bloqueado = false
	if especial:
		_juego()._hud._alternar_especial()
	if ulti:
		_juego()._hud._alternar_ulti()
	_juego().call("_empezar_carga")


func _soltar(potencia: int) -> void:
	_juego().set("_potencia", potencia)
	_juego().call("_terminar_carga")


func _process(_delta: float) -> bool:
	_frame += 1
	for paso in _pasos:
		if paso[0] == _frame:
			(paso[1] as Callable).call()
	return _frame > 2250


func _capturar(nombre: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_carpeta, nombre])
	print("captura: ", nombre)
