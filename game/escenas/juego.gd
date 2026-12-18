class_name Juego
extends Node2D
## Controlador del combate: une la simulación (`sim/`), el render y el HUD.
##
## Flujo de cada tick de física (60 por segundo):
##   1. Se arma la entrada del tick con lo que el jugador tiene pulsado.
##   2. `Partida.paso(entrada)` avanza la simulación y devuelve eventos.
##   3. Los eventos disparan sonidos y efectos; el render dibuja el estado.
## Las entradas se guardan en `registro` para poder repetir la partida exacta.

signal salir_al_menu

const TICKS_REPETICION_ANGULO := 3
const POTENCIA_POR_TICK := 1

var partida: Partida
var semilla: int = 0
## Entradas no vacías de la partida: [tick, entrada]. Con la semilla basta para
## reproducirla (y en el hito 3, para validarla en el servidor).
var registro: Array = []

var _fuente: Font
var _negrita: Font
var _terreno_render: TerrenoRender
var _personajes: Array[PersonajeRender] = []
var _efectos: Efectos
var _camara: Camara
var _hud: Hud
var _sonido: Sonido
var _fondo: Fondo

# Estado de los controles (lo que hay pulsado ahora).
var _dir_mover: int = 0
var _dir_angulo: int = 0
var _cargando: bool = false
var _potencia: int = 0
var _especial: bool = false
var _soltar_disparo: bool = false
var _contador_angulo: int = 0
var _pasos_sonido: int = 0
var _ultima_explosion: Vector2 = Vector2.ZERO
var _teclas_previas: Dictionary = {}


func iniciar(p_semilla: int, fuente: Font, negrita: Font) -> void:
	semilla = p_semilla
	_fuente = fuente
	_negrita = negrita
	partida = Datos.partida_hito1(semilla)
	registro.clear()
	_construir_escena()
	_sonido.musica("res://assets/audio/music/village.ogg")
	# Eventos del primer turno (los generó Partida.nueva).
	_manejar_eventos([{"tipo": "turno", "jugador": partida.activo, "turno": 1, "viento": partida.viento}])


func _construir_escena() -> void:
	for c in get_children():
		c.queue_free()
	_personajes.clear()
	var capa_fondo := CanvasLayer.new()
	capa_fondo.layer = -10
	add_child(capa_fondo)
	_fondo = Fondo.new()
	capa_fondo.add_child(_fondo)
	_terreno_render = TerrenoRender.new()
	_terreno_render.configurar(partida.terreno)
	add_child(_terreno_render)
	for j in partida.jugadores:
		var r := PersonajeRender.new()
		r.jugador = j
		add_child(r)
		_personajes.append(r)
	_efectos = Efectos.new()
	_efectos.partida = partida
	_efectos.fuente = _negrita
	add_child(_efectos)
	_camara = Camara.new()
	_camara.configurar(partida.terreno.ancho, partida.terreno.alto)
	add_child(_camara)
	_camara.make_current()
	_fondo.camara = _camara
	var capa_hud := CanvasLayer.new()
	capa_hud.layer = 10
	add_child(capa_hud)
	_hud = Hud.new()
	capa_hud.add_child(_hud)
	_hud.configurar(partida, _fuente, _negrita)
	_hud.mover_cambiado.connect(func(d: int) -> void: _dir_mover = d)
	_hud.angulo_cambiado.connect(func(d: int) -> void:
		_dir_angulo = d
		_contador_angulo = 0)
	_hud.disparo_presionado.connect(_empezar_carga)
	_hud.disparo_soltado.connect(_terminar_carga)
	_hud.especial_alternado.connect(func(activo: bool) -> void:
		_especial = activo
		_sonido.sfx("click"))
	_hud.revancha_pedida.connect(func() -> void: iniciar(Time.get_ticks_usec() & 0x7FFFFFFF, _fuente, _negrita))
	_hud.menu_pedido.connect(func() -> void: salir_al_menu.emit())
	_sonido = Sonido.new()
	add_child(_sonido)


func _empezar_carga() -> void:
	if partida.fase != Partida.Fase.APUNTAR:
		return
	_cargando = true
	_potencia = 0


func _terminar_carga() -> void:
	if _cargando:
		_soltar_disparo = true


func _physics_process(_delta: float) -> void:
	if partida == null:
		return
	_leer_teclado()
	var entrada := _armar_entrada()
	if not entrada.is_empty():
		registro.append([partida.tick + 1, entrada])
	var eventos := partida.paso(entrada)
	_manejar_eventos(eventos)


func _armar_entrada() -> Dictionary:
	var entrada := {}
	if partida.fase != Partida.Fase.APUNTAR:
		_cargando = false
		_soltar_disparo = false
		return entrada
	var j := partida.jugador_activo()
	if _dir_mover != 0 and not _cargando:
		entrada["mover"] = _dir_mover
	if _dir_angulo != 0:
		if _contador_angulo % TICKS_REPETICION_ANGULO == 0:
			entrada["angulo"] = j.angulo + _dir_angulo
		_contador_angulo += 1
	if _cargando:
		_potencia = mini(100, _potencia + POTENCIA_POR_TICK)
		if _soltar_disparo:
			entrada["disparar"] = _potencia
			if _especial:
				entrada["especial"] = true
			_cargando = false
			_soltar_disparo = false
	return entrada


## Teclado para probar en el PC: flechas (mover y ángulo), espacio (cargar y
## disparar) y E (especial).
func _leer_teclado() -> void:
	var izq := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var der := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var arriba := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var abajo := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	var espacio := Input.is_key_pressed(KEY_SPACE)
	var e := Input.is_key_pressed(KEY_E)
	if _cambio("mover", izq or der):
		_dir_mover = (1 if der else -1) if (izq or der) else 0
	if _cambio("angulo", arriba or abajo):
		_dir_angulo = (1 if arriba else -1) if (arriba or abajo) else 0
		_contador_angulo = 0
	if _cambio("espacio", espacio):
		if espacio:
			_empezar_carga()
		else:
			_terminar_carga()
	if _cambio("e", e) and e:
		_hud._alternar_especial()


## Devuelve true si la tecla cambió de estado desde el tick anterior.
func _cambio(nombre: String, ahora: bool) -> bool:
	var antes: bool = _teclas_previas.get(nombre, false)
	_teclas_previas[nombre] = ahora
	return antes != ahora


func _process(_delta: float) -> void:
	if partida == null:
		return
	var j := partida.jugador_activo()
	for r in _personajes:
		r.es_activo = r.jugador == j and partida.fase != Partida.Fase.FIN
		r.mostrar_guia = r.es_activo and partida.fase == Partida.Fase.APUNTAR
	_hud.potencia_cargando = _potencia if _cargando else -1
	# Objetivo de la cámara según la fase.
	match partida.fase:
		Partida.Fase.APUNTAR:
			_camara.objetivo = Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -60)
		Partida.Fase.VUELO:
			for p in partida.proyectiles:
				if p.activo:
					_camara.objetivo = Vector2(p.x, p.y) / Fijo.ESCALA
					break
		_:
			pass


func _manejar_eventos(eventos: Array) -> void:
	for e in eventos:
		match e["tipo"]:
			"turno":
				_especial = false
				_hud.especial_activo = false
				_camara.volver_a_seguir()
				_hud.mostrar_banner("Turno del Jugador %d" % (int(e["jugador"]) + 1))
				_sonido.sfx("turno", -8.0)
			"disparo":
				_camara.volver_a_seguir()
				_sonido.sfx("especial" if e["especial"] else "disparo")
			"explosion":
				_ultima_explosion = Vector2(e["x"], e["y"])
				_camara.objetivo = _ultima_explosion
				_efectos.explosion(_ultima_explosion, float(e["radio"]))
				_camara.temblar(14.0 if not e["especial"] else 8.0)
				_sonido.sfx("explosion", -2.0, randf_range(0.9, 1.1))
			"dano":
				var j := partida.jugadores[int(e["jugador"])]
				_personajes[j.id].golpe()
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -50),
						"-%d" % int(e["cantidad"]), Paleta.CORAL)
				_sonido.sfx("dano", -4.0)
			"muerte":
				var j := partida.jugadores[int(e["jugador"])]
				var texto := "¡Al vacío!" if e["causa"] == "vacio" else "¡K.O.!"
				_efectos.texto(Vector2(j.x, mini(j.centro_y(), partida.terreno.alto * Fijo.ESCALA)) / Fijo.ESCALA
						+ Vector2(0, -80), texto, Color.WHITE)
				_sonido.sfx("muerte")
			"paso":
				_pasos_sonido += 1
				if _pasos_sonido % 14 == 0:
					_sonido.sfx("paso", -12.0, randf_range(0.9, 1.1))
			"tiempo_agotado":
				_hud.mostrar_banner("¡Se acabó el tiempo!")
			"fin":
				var ganador: int = int(e["ganador"])
				var texto := "¡Empate!" if ganador < 0 else "¡Gana el Jugador %d!" % (ganador + 1)
				_hud.mostrar_fin(texto)
				_sonido.musica("res://assets/audio/music/victory.ogg", false)
				print("Partida terminada. Semilla %d, %d entradas, hash %d" % [semilla, registro.size(), partida.hash_estado()])
