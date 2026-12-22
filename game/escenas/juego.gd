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
## Online, en ticks de física (60/s): cada cuánto se piden las entradas que faltan y
## cuánto se espera al rival antes de anular la partida.
const TICKS_PEDIR_REENVIO := 120
const TICKS_LIMITE_ESPERA := 60 * 30

var partida: Partida
var semilla: int = 0
## Configuración de la partida: {"mapa": id, "personajes": [id, id], "ia": nivel o -1}.
## Con "ia" >= 0, el jugador 2 lo controla la máquina.
var config: Dictionary = {}
var _ia: IA = null
var _pausado: bool = false
## Partida online: la sala (red) y la sincronización por entradas. Null si es local.
var _sala: SalaOnline = null
var _lock: Lockstep = null
var _fin_online: bool = false
## Ticks seguidos esperando entradas del rival.
var _espera: int = 0
## Ticks que la partida se queda congelada tras un golpe (v0.8). Solo retrasa el
## siguiente paso: la simulación no cambia.
var _frenazo: int = 0
var _rastro: RastroTiro
## Mecánica del mundo (v0.9.0): cristales, ráfaga o lava.
var _mundo: MundoVivo
## La experiencia del pase ya se sumó en esta partida (una sola vez).
var _pase_sumado: bool = false
## Partida online clasificatoria (v0.7.2): cuenta para la liga. Puntos del rival al
## empezar y si ya se apuntó el resultado.
var _clasificatoria: bool = false
var _puntos_rival: int = 0
var _liga_sumada: bool = false
## Entradas no vacías de la partida: [tick, entrada]. Con la semilla basta para
## reproducirla (y en el hito 3, para validarla en el servidor).
var registro: Array = []

var _fuente: Font
var _negrita: Font
var _terreno_render: TerrenoRender
var _personajes: Array[PersonajeRender] = []
var _efectos: Efectos
## Remate de la ulti sobre el rival alcanzado (p. ej. el remolino de Cirro).
var _remate: RemateUlti
## Campeón cuya ulti está en vuelo este turno ("" si el disparo no es una ulti).
var _ulti_de: String = ""
## Cinemática de la ulti en pantalla (null si no hay). Mientras se ve, la partida
## sigue por detrás hasta el impacto y se para antes de pasar el turno.
var _cinematica: Cinematica = null
## Remates que esperan a que acabe la cinemática: [figura, campeón].
var _remates_pendientes: Array = []
## Tras la cinemática, el turno no pasa hasta este momento (ms) para que el remate se vea.
var _retener_hasta: int = 0
## La cinemática sale una vez por disparo: con el primer golpe de la ulti a un rival.
var _cine_hecha: bool = false
var _camara: Camara
var _hud: Hud
var _sonido: Sonido
var _fondo: Fondo
var _decorado: Decorado

# Estado de los controles (lo que hay pulsado ahora).
var _dir_mover: int = 0
var _dir_angulo: int = 0
var _cargando: bool = false
var _potencia: int = 0
var _especial: bool = false
var _ulti: bool = false
var _soltar_disparo: bool = false
var _contador_angulo: int = 0
var _pasos_sonido: int = 0
var _ultima_explosion: Vector2 = Vector2.ZERO
var _teclas_previas: Dictionary = {}
var _item_pendiente: String = ""
## Estadísticas para el resumen final (una entrada por jugador).
var _estadisticas: Array[Dictionary] = []
## El disparo en curso ya le hizo daño a un rival (para contar aciertos).
var _disparo_acerto: bool = false


## El botón "atrás" de Android abre la pausa en vez de cerrar el juego.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST and _hud and not _pausado:
		_hud._mostrar_pausa(true)


## Muestra el tutorial (pausa la partida mientras está abierto).
func mostrar_tutorial() -> void:
	_pausado = true
	var t := Tutorial.new()
	t.fuente = _negrita
	_hud.add_child(t)
	t.cerrado.connect(func() -> void:
		_pausado = false
		Config.tutorial_visto = true
		Config.guardar())


func _reiniciar_controles() -> void:
	_dir_mover = 0
	_dir_angulo = 0
	_cargando = false
	_soltar_disparo = false
	_especial = false
	_ulti = false
	_item_pendiente = ""


## Le toca a la IA (el HUD se bloquea y las entradas las pone ella).
func _turno_ia() -> bool:
	return _ia != null and partida.activo == _ia.id_jugador


## Le toca al rival online (sus entradas llegan por la red).
func _turno_remoto() -> bool:
	return _lock != null and partida.activo != _lock.local


## Arranca una partida online ya acordada por la sala (misma semilla y personajes en
## los dos móviles). `cfg` = {semilla, mapa, personajes, local}.
func iniciar_online(sala: SalaOnline, cfg: Dictionary, fuente: Font, negrita: Font) -> void:
	_sala = sala
	_lock = Lockstep.new(int(cfg["local"]))
	_fin_online = false
	_espera = 0
	_clasificatoria = bool(cfg.get("clasificatoria", false))
	_puntos_rival = int(cfg.get("puntos_rival", Clasificatoria.INICIAL))
	_liga_sumada = false
	sala.mensaje_partida.connect(_mensaje_online)
	sala.rival_se_fue.connect(_rival_desconectado)
	sala.conexion_perdida.connect(_anular_online.bind("CONEXION_PERDIDA"))
	iniciar(int(cfg["semilla"]), {"mapa": cfg["mapa"], "personajes": cfg["personajes"], "ia": -1,
			"potenciadores": cfg.get("potenciadores", []),
			"cosmeticos": cfg.get("cosmeticos", []),
			"aspectos": cfg.get("aspectos", [])},
			fuente, negrita)


func _mensaje_online(evento: String, datos: Dictionary) -> void:
	match evento:
		"entradas":
			_lock.recibir_paquete(datos)
		"control":
			_lock.recibir_control(datos)
		"reenviar":
			for paquete in _lock.paquetes_desde(int(datos.get("desde", 0))):
				_sala.enviar("entradas", paquete)


func _rival_desconectado() -> void:
	if _fin_online or partida == null or partida.fase == Partida.Fase.FIN:
		return
	_fin_online = true
	_hud.mostrar_fin(Textos.t("RIVAL_SE_FUE"), _estadisticas, _lock.local, partida.turno)
	_sumar_pase(_lock.local)


## Termina la partida online sin ganador ni premios (mi conexión cayó o el rival no
## responde: no se puede saber de quién es la culpa).
func _anular_online(motivo: String) -> void:
	if _fin_online or partida == null or partida.fase == Partida.Fase.FIN:
		return
	_fin_online = true
	_hud.mostrar_fin(Textos.t(motivo), _estadisticas, -1, partida.turno)


## Un tick más sin entradas del rival: avisa, pide las que falten y, al límite, anula.
func _esperar_rival() -> void:
	_espera += 1
	if _espera >= TICKS_LIMITE_ESPERA:
		_anular_online("RIVAL_SIN_RESPUESTA")
	elif _espera % TICKS_PEDIR_REENVIO == 0:
		_hud.mostrar_banner(Textos.t("ESPERANDO_RIVAL"))
		_sala.enviar("reenviar", {"desde": _lock.confirmado_rival + 1})


func _exit_tree() -> void:
	Engine.time_scale = 1.0  # por si se sale a mitad de una cinemática
	if _sala and is_instance_valid(_sala):
		_sala.cancelar()


func iniciar(p_semilla: int, p_config: Dictionary, fuente: Font, negrita: Font) -> void:
	_pase_sumado = false
	semilla = p_semilla
	config = p_config
	_fuente = fuente
	_negrita = negrita
	partida = Datos.partida(semilla, str(config["mapa"]), config["personajes"], config.get("potenciadores", []))
	var nivel_ia: int = int(config.get("ia", -1))
	_ia = IA.new(nivel_ia, 1, semilla) if nivel_ia >= 0 else null
	registro.clear()
	_estadisticas.clear()
	for j in partida.jugadores:
		_estadisticas.append({"id": str(j.personaje.get("id", "brasa")), "disparos": 0, "aciertos": 0,
				"dano": 0, "mayor": 0, "items": 0, "especiales": 0, "ultis": 0, "aciertos_viento": 0})
	_pausado = false
	_reiniciar_controles()
	_construir_escena()
	_sonido.musica(str(partida.mapa.get("musica", "res://assets/audio/music/combate_pradera.ogg")))
	if not Config.tutorial_visto and _lock == null:
		mostrar_tutorial.call_deferred()
	elif partida.mundo != "":
		# Aviso de la mecánica del mundo al empezar.
		_hud.mostrar_banner.call_deferred(Textos.t("MUNDO_" + partida.mundo))
	# Eventos del primer turno (los generó Partida.nueva).
	_manejar_eventos([{"tipo": "turno", "jugador": partida.activo, "turno": 1, "viento": partida.viento}])


## Aspecto (skin) de cada jugador. Online llega en la configuración de la sala; en
## local, el jugador 1 lleva el suyo, la IA uno al azar y en partidas de dos en el
## mismo móvil el segundo también el elegido. Es solo dibujo: no entra en la partida.
## Cosméticos de cada jugador (v0.7.5). Online vienen de la sala (los del rival,
## validados); contra la IA, el perfil de este móvil y uno al azar para la IA; con 2
## jugadores en el mismo móvil, el perfil va con el jugador 1.
func _estilos_cosmeticos() -> Array:
	var lista: Array = config.get("cosmeticos", [])
	if lista.size() == 2:
		return [Cosmeticos.validar(lista[0]), Cosmeticos.validar(lista[1])]
	var estilos: Array = [Cosmeticos.perfil(), {}]
	if _ia:
		estilos[_ia.id_jugador] = Cosmeticos.para_ia(semilla)
	return estilos


func _aspecto_de(j: JugadorSim) -> String:
	var pj := str(j.personaje.get("id", "brasa"))
	var lista: Array = config.get("aspectos", [])
	if j.id < lista.size():
		return Aspectos.validar(pj, str(lista[j.id]))
	if _ia != null and j.id == _ia.id_jugador:
		return Aspectos.para_ia(pj, semilla)
	return Config.aspecto(pj)


func _construir_escena() -> void:
	for c in get_children():
		c.queue_free()
	_personajes.clear()
	var capa_fondo := CanvasLayer.new()
	capa_fondo.layer = -10
	add_child(capa_fondo)
	_fondo = Fondo.new()
	_fondo.configurar(partida.mapa)
	capa_fondo.add_child(_fondo)
	_terreno_render = TerrenoRender.new()
	_terreno_render.configurar(partida.terreno, partida.mapa)
	add_child(_terreno_render)
	_decorado = Decorado.new()
	var apariciones: Array = []
	for j in partida.jugadores:
		apariciones.append(j.x / Fijo.ESCALA)
	_decorado.configurar(partida.terreno, partida.mapa, semilla, apariciones)
	add_child(_decorado)
	for j in partida.jugadores:
		var r := PersonajeRender.new()
		r.jugador = j
		r.aspecto = _aspecto_de(j)
		add_child(r)
		_personajes.append(r)
	_mundo = MundoVivo.new()
	_mundo.partida = partida
	_mundo.fuente = _negrita
	add_child(_mundo)
	_frenazo = 0
	_rastro = RastroTiro.new()
	_rastro.fuente = _negrita
	add_child(_rastro)
	_efectos = Efectos.new()
	_efectos.partida = partida
	_efectos.estilos = _estilos_cosmeticos()
	_efectos.fuente = _negrita
	add_child(_efectos)
	_remate = RemateUlti.new()
	add_child(_remate)
	_camara = Camara.new()
	_camara.configurar(partida.terreno.ancho, partida.terreno.alto)
	add_child(_camara)
	_camara.make_current()
	_fondo.camara = _camara
	add_child(Acabado.new())
	var capa_hud := CanvasLayer.new()
	capa_hud.layer = 10
	add_child(capa_hud)
	var indicador := IndicadorRival.new()
	indicador.juego = self
	indicador.fuente = _negrita
	capa_hud.add_child(indicador)
	_hud = Hud.new()
	_hud.cosmeticos = _efectos.estilos
	capa_hud.add_child(_hud)
	_hud.nombres = [Textos.t("JUGADOR_N", [1]),
			Textos.t("IA_NOMBRE") if _ia else Textos.t("JUGADOR_N", [2])]
	if _lock:
		_hud.online = true
		_hud.nombres[_lock.local] = Textos.t("TU")
		_hud.nombres[1 - _lock.local] = Textos.t("RIVAL")
	_hud.configurar(partida, _fuente, _negrita)
	_hud.item_pedido.connect(func(item: String) -> void: _item_pendiente = item)
	_hud.pausa_cambiada.connect(func(p: bool) -> void:
		# Online la partida no se detiene (el rival sigue jugando).
		_pausado = p and _lock == null
		_reiniciar_controles())
	_hud.mover_cambiado.connect(func(d: int) -> void: _dir_mover = d)
	_hud.angulo_cambiado.connect(func(d: int) -> void:
		_dir_angulo = d
		_contador_angulo = 0)
	_hud.disparo_presionado.connect(_empezar_carga)
	_hud.disparo_soltado.connect(_terminar_carga)
	_hud.especial_alternado.connect(func(activo: bool) -> void:
		_especial = activo
		_sonido.sfx("click"))
	_hud.ulti_alternada.connect(func(activa: bool) -> void:
		_ulti = activa
		_sonido.sfx("especial" if activa else "click", -6.0, 0.8))
	_hud.revancha_pedida.connect(func() -> void:
		iniciar(Time.get_ticks_usec() & 0x7FFFFFFF, config, _fuente, _negrita))
	_hud.menu_pedido.connect(func() -> void:
		# Abandonar una clasificatoria a medias cuenta como derrota.
		if _clasificatoria and partida and partida.fase != Partida.Fase.FIN and not _fin_online:
			_sumar_liga(1 - _lock.local)
		salir_al_menu.emit())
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
	if partida == null or _pausado or _esperando_cinematica():
		return
	if _frenazo > 0:
		_frenazo -= 1
		return
	if _lock:
		_paso_online()
		return
	var entrada: Dictionary
	if _turno_ia():
		entrada = _ia.entrada(partida) if partida.fase == Partida.Fase.APUNTAR else {}
	else:
		_leer_teclado()
		entrada = _armar_entrada()
	if not entrada.is_empty():
		registro.append([partida.tick + 1, entrada])
	var eventos := partida.paso(entrada)
	_manejar_eventos(eventos)
	_rastro.registrar(partida)


## Un tick online: si apunta el rival, solo se avanza con sus entradas confirmadas;
## si apunta el jugador local, se avanza y se mandan sus entradas.
func _paso_online() -> void:
	if partida.fase == Partida.Fase.FIN or _fin_online:
		return
	# Si la red va por detrás, se recupera haciendo hasta 4 ticks seguidos.
	for vuelta in 4:
		if _esperando_cinematica():
			return
		if not _lock.puede_avanzar(partida):
			if vuelta == 0:
				_esperar_rival()
			return
		_espera = 0
		var era_local := _lock.turno_local(partida)
		var entrada: Dictionary = {}
		if era_local:
			_leer_teclado()
			entrada = _armar_entrada()
		elif partida.fase == Partida.Fase.APUNTAR:
			entrada = _lock.entrada_rival(partida)
		if not entrada.is_empty():
			registro.append([partida.tick + 1, entrada])
		var eventos := partida.paso(entrada)
		if era_local:
			var paquete := _lock.registrar_local(partida.tick, entrada, _lock.turno_local(partida))
			if not paquete.is_empty():
				_sala.enviar("entradas", paquete)
		for e in eventos:
			if e["tipo"] == "turno":
				_sala.enviar("control", _lock.control_local(int(e["turno"]), partida.hash_estado()))
		_manejar_eventos(eventos)
		_rastro.registrar(partida)
		if _lock.desincronizado and not _fin_online:
			_fin_online = true
			_hud.mostrar_fin(Textos.t("DESINCRONIZADO"), _estadisticas, -1, partida.turno)
			return
		# Solo se recupera atraso cuando apunta el rival (los ticks locales van a 60/s).
		if _frenazo > 0 or era_local or partida.fase != Partida.Fase.APUNTAR or _lock.confirmado_rival < partida.tick + 2:
			return


func _armar_entrada() -> Dictionary:
	var entrada := {}
	if partida.fase != Partida.Fase.APUNTAR:
		_cargando = false
		_soltar_disparo = false
		return entrada
	var j := partida.jugador_activo()
	if _item_pendiente != "":
		entrada["item"] = _item_pendiente
		_item_pendiente = ""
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
			if _ulti:
				entrada["ulti"] = true
			elif _especial:
				entrada["especial"] = true
			_cargando = false
			_soltar_disparo = false
	return entrada


## Teclado para probar en el PC: flechas o WASD (mover y ángulo), espacio (cargar y
## disparar), E (especial), Q (ulti), 1/2/3 (ítems: curación, doble, escudo) y Esc (pausa).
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
	var q := Input.is_key_pressed(KEY_Q)
	if _cambio("q", q) and q:
		_hud._alternar_ulti()
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	if _cambio("esc", esc) and esc:
		_hud._mostrar_pausa(true)
	for k in 3:
		var tecla := Input.is_key_pressed(KEY_1 + k)
		if _cambio("item%d" % k, tecla) and tecla:
			var lista := partida.jugador_activo().potenciadores
			if k < lista.size():
				_item_pendiente = lista[k]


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
	if _turno_ia():
		_hud.potencia_cargando = _ia.potencia_cargando
		_hud.bloqueado = true
		_hud.ia_pensando = _ia.pensando()
	elif _turno_remoto():
		_hud.potencia_cargando = -1
		_hud.bloqueado = true
		_hud.ia_pensando = true
	else:
		_hud.potencia_cargando = _potencia if _cargando else -1
		_hud.bloqueado = false
		_hud.ia_pensando = false
	# El tiro anterior solo lo ve quien está apuntando en este móvil.
	_rastro.mostrar = j.id if partida.fase == Partida.Fase.APUNTAR and not _turno_ia() and not _turno_remoto() else -1
	# El campeón activo se agacha mientras carga la potencia.
	for r in _personajes:
		r.carga = _hud.potencia_cargando / 100.0 if r.es_activo and _hud.potencia_cargando >= 0 else -1.0
	# Objetivo de la cámara según la fase.
	match partida.fase:
		Partida.Fase.APUNTAR:
			_camara.objetivo = Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -60)
			_camara.zoom_objetivo = Camara.ZOOM_APUNTAR
		Partida.Fase.VUELO:
			_camara.zoom_objetivo = Camara.ZOOM_VUELO
			for p in partida.proyectiles:
				if p.activo:
					_camara.objetivo = Vector2(p.x, p.y) / Fijo.ESCALA
					break
		_:
			_camara.zoom_objetivo = Camara.ZOOM_IMPACTO


## Con la cinemática en pantalla la partida avanza por detrás (el proyectil vuela e
## impacta), pero no pasa el turno hasta que se cierre: así al volver se ve el
## resultado, y el siguiente jugador no pierde tiempo de su turno. Online es como
## un poco de retraso de red: el lockstep se pone al día después.
func _esperando_cinematica() -> bool:
	if partida == null:
		return false
	var reteniendo := _cinematica != null or Time.get_ticks_msec() < _retener_hasta
	return reteniendo and partida.fase == Partida.Fase.ASENTANDO and partida.ticks_pausa <= 1


func _poner_cinematica(campeon: String) -> void:
	_cinematica = Cinematica.new()
	_cinematica.fuente = _negrita
	_remates_pendientes.clear()
	_cinematica.terminada.connect(_al_terminar_cinematica)
	# Antes del vídeo, el impacto a cámara lenta con la cámara encima.
	_camara.objetivo = _ultima_explosion
	_camara.volver_a_seguir()
	_camara.temblar(18.0)
	Engine.time_scale = Cinematica.CAMARA_LENTA
	_cinematica.empezada.connect(func() -> void:
		Engine.time_scale = 1.0
		_sonido.silenciado = true)
	add_child(_cinematica)
	_cinematica.reproducir(campeon)


## Al cerrarse el vídeo: la cámara va al rival alcanzado y su remate empieza ya,
## como continuación del último plano.
func _al_terminar_cinematica() -> void:
	_cinematica = null
	Engine.time_scale = 1.0
	_sonido.silenciado = false
	for r in _remates_pendientes:
		_lanzar_remate(r[0], r[1])
		var figura: PersonajeRender = r[0]
		figura.derribar(not figura.jugador.vivo)
	if not _remates_pendientes.is_empty():
		_camara.objetivo = (_remates_pendientes[0][0] as Node2D).position + Vector2(0, -40)
		_camara.volver_a_seguir()
	_remates_pendientes.clear()


## Pone el remate y retiene el paso de turno un rato para que se vea.
func _lanzar_remate(figura: PersonajeRender, campeon: String) -> void:
	_remate.lanzar(figura, campeon)
	_retener_hasta = Time.get_ticks_msec() + int(RemateUlti.DURACION * 600.0)


func _contar(jugador: int, clave: String, cantidad: int) -> void:
	if jugador < 0 or jugador >= _estadisticas.size():
		return
	_estadisticas[jugador][clave] = int(_estadisticas[jugador][clave]) + cantidad


func _manejar_eventos(eventos: Array) -> void:
	for e in eventos:
		match e["tipo"]:
			"turno":
				_especial = false
				_ulti = false
				_ulti_de = ""
				_hud.especial_activo = false
				_hud.ulti_activa = false
				_camara.volver_a_seguir()
				_hud.mostrar_banner(Textos.t("TURNO_DE", [_hud.nombres[int(e["jugador"])]]))
				if _decorado:
					_decorado.viento = float(e["viento"])
				_sonido.sfx("turno", -8.0)
			"disparo":
				_camara.volver_a_seguir()
				_contar(int(e["jugador"]), "disparos", 1)
				_disparo_acerto = false
				var j := partida.jugadores[int(e["jugador"])]
				var es_ulti: bool = bool(e.get("ulti", false))
				if es_ulti:
					_contar(int(e["jugador"]), "ultis", 1)
				elif e["especial"]:
					_contar(int(e["jugador"]), "especiales", 1)
				var modo: int = Partida.MODO_ULTI if es_ulti else (Partida.MODO_ESPECIAL if e["especial"] else Partida.MODO_NORMAL)
				var datos := Partida.datos_modo(j, modo)
				_ulti_de = str(j.personaje.get("id", "")) if es_ulti else ""
				# Retroceso del arma y fogonazo en su boca (efecto aparte de la pose).
				var figura: PersonajeRender = _personajes[j.id]
				figura.disparo()
				var rad := deg_to_rad(float(j.angulo))
				_efectos.fogonazo(figura.boca_mundo, Vector2(cos(rad) * j.mirando, -sin(rad)),
						DibujoPersonajes.color_principal(str(j.personaje.get("id", "brasa"))))
				_cine_hecha = false
				_rastro.empezar(j.id, j.angulo, int(e.get("potencia", 0)), figura.boca_mundo)
				if es_ulti:
					# La ulti se anuncia: nombre en grande, destello y temblor.
					_hud.mostrar_banner("¡%s!" % Textos.nombre_ataque(datos).to_upper())
					_efectos.anillo(Vector2(j.x, j.centro_y()) / Fijo.ESCALA, Hud.BotonHud.COLOR_ULTI.lightened(0.3), 90.0)
					_efectos.chispas(Vector2(j.x, j.centro_y()) / Fijo.ESCALA, Hud.BotonHud.COLOR_ULTI.lightened(0.5), 26)
					_camara.temblar(10.0)
					_sonido.sfx("carga_ulti", -2.0)
					_sonido.sfx("disparo_ulti", 0.0)
				match str(datos.get("tipo", "bala")):
					"rafaga":
						_sonido.sfx("rafaga")
					"semilla", "muro", "racimo":
						_sonido.sfx("semilla")
					_:
						if not es_ulti:
							_sonido.sfx("especial" if e["especial"] else "disparo", 0.0, randf_range(0.95, 1.05))
			"explosion":
				_ultima_explosion = Vector2(e["x"], e["y"])
				_camara.objetivo = _ultima_explosion
				_rastro.impacto(_ultima_explosion)
				_frenazo = maxi(_frenazo, 6 if e.get("ulti", false) else 3)
				var tipo: String = str(e.get("proyectil", "bala"))
				_efectos.explosion(_ultima_explosion, float(e["radio"]), tipo, _efectos.estilo(partida.activo, "explosion"))
				if tipo == "muro":
					_camara.temblar(6.0)
					_sonido.sfx("muro", -2.0)
				else:
					if e.get("ulti", false):
						_camara.temblar(24.0)
						_efectos.anillo(_ultima_explosion, Hud.BotonHud.COLOR_ULTI.lightened(0.4), float(e["radio"]) * 1.8)
					else:
						_camara.temblar(14.0 if not e["especial"] else 8.0)
					if e.get("ulti", false):
						_sonido.sfx("impacto_ulti", 0.0)
						_sonido.sfx("explosion", -3.0, 0.8)
					else:
						_sonido.sfx("explosion", -2.0, randf_range(0.9, 1.1))
			"excavando":
				_efectos.chispas(Vector2(e["x"], e["y"]), DibujoPersonajes.COLOR_CORTEZA, 10)
			"cristal":
				var q := Vector2(e["x"], e["y"])
				_mundo.golpe_cristal(int(e["indice"]))
				_efectos.chispas(q, MundoVivo.CRISTAL_CLARO, 22 if e["roto"] else 12)
				_camara.temblar(10.0 if e["roto"] else 4.0)
				_sonido.sfx("bloqueado", -2.0, 1.5 if not e["roto"] else 0.8)
				if e["roto"]:
					_efectos.texto(q + Vector2(0, -40), Textos.t("CRISTAL_ROTO"), MundoVivo.CRISTAL_CLARO)
			"cristal_crece":
				_efectos.chispas(Vector2(e["x"], e["y"]), MundoVivo.CRISTAL, 10)
			"lava_salpica":
				_efectos.chispas(Vector2(e["x"], e["y"]), MundoVivo.LAVA, 24)
			"lava_quema":
				var j := partida.jugadores[int(e["jugador"])]
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -70), Textos.t("QUEMA"), MundoVivo.LAVA)
				_efectos.chispas(Vector2(j.x, j.y) / Fijo.ESCALA, MundoVivo.LAVA, 16)
			"lava_sube":
				if partida.turno == int(partida.mundo_datos["lava_desde_turno"]):
					_hud.mostrar_banner(Textos.t("LAVA_SUBE"))
			"rebote":
				_efectos.chispas(Vector2(e["x"], e["y"]), DibujoPersonajes.COLOR_LUZ_LUMEN, 8)
				_sonido.sfx("rebote", -6.0, randf_range(1.1, 1.3))
			"ulti_lista":
				var j := partida.jugadores[int(e["jugador"])]
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -64),
						Textos.t("ULTI_LISTA"), Hud.BotonHud.COLOR_ULTI.lightened(0.35))
				_sonido.sfx("ulti_lista", -4.0)
			"racimo":
				_efectos.anillo(Vector2(e["x"], e["y"]), DibujoPersonajes.COLOR_CORAL_CLARO, 40.0)
				_sonido.sfx("rafaga", -6.0, 1.3)
			"teletransporte":
				_efectos.anillo(Vector2(e["x"], e["y"] - 25), DibujoPersonajes.COLOR_LUZ_LUMEN, 55.0)
				_efectos.chispas(Vector2(e["x"], e["y"] - 25), DibujoPersonajes.COLOR_LUZ_LUMEN, 20)
				_sonido.sfx("especial", -4.0, 1.4)
			"empuje":
				var j := partida.jugadores[int(e["jugador"])]
				_efectos.anillo(Vector2(j.x, j.centro_y()) / Fijo.ESCALA, Color.WHITE, 50.0)
			"item":
				var j := partida.jugadores[int(e["jugador"])]
				_contar(j.id, "items", 1)
				var pos := Vector2(j.x, j.centro_y()) / Fijo.ESCALA
				match str(e["item"]):
					"curacion":
						_efectos.chispas(pos, Paleta.MUSGO.lightened(0.3), 18)
						_efectos.texto(pos + Vector2(0, -50), Textos.t("CURA", [j.vida_max
								* int(partida.reglas["curacion_porcentaje"]) / 100]), Paleta.MUSGO.lightened(0.2))
						_sonido.sfx("curacion")
					"escudo":
						_efectos.anillo(pos, Paleta.AZUL_EQUIPO.lightened(0.4), 60.0)
						_hud.mostrar_banner(Textos.t("ESCUDO_LISTO"))
						_sonido.sfx("escudo")
					"doble":
						_efectos.anillo(pos, Paleta.MAGMA, 50.0)
						_hud.mostrar_banner(Textos.t("DOBLE_LISTO"))
						_sonido.sfx("doble")
					"salto":
						_efectos.anillo(pos, DibujoPersonajes.COLOR_LUZ_LUMEN, 50.0)
						_hud.mostrar_banner(Textos.t("SALTO_LISTO"))
						_sonido.sfx("doble", -2.0, 1.3)
					"espejo":
						_efectos.anillo(pos, Paleta.CIELO_CLARO, 64.0)
						_hud.mostrar_banner(Textos.t("ESPEJO_LISTO"))
						_sonido.sfx("escudo", 0.0, 1.25)
					"vampiro":
						_efectos.chispas(pos, Color("#BA343A"), 16)
						_hud.mostrar_banner(Textos.t("VAMPIRO_LISTO"))
						_sonido.sfx("doble", -2.0, 0.8)
					"calma":
						_efectos.anillo(pos, Color.WHITE, 80.0)
						_hud.mostrar_banner(Textos.t("CALMA_LISTA"))
						_sonido.sfx("rafaga", -6.0, 0.7)
			"espejo":
				# Disparo devuelto: destello en el punto y aviso sobre el del espejo.
				var j := partida.jugadores[int(e["jugador"])]
				_efectos.anillo(Vector2(e["x"], e["y"]), Paleta.CIELO_CLARO, 50.0)
				_efectos.chispas(Vector2(e["x"], e["y"]), Color.WHITE, 16)
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -90),
						Textos.t("ESPEJO_REBOTE"), Paleta.CIELO_CLARO)
				_sonido.sfx("bloqueado", -2.0, 1.4)
			"vampiro":
				var j := partida.jugadores[int(e["jugador"])]
				var pos_v := Vector2(j.x, j.centro_y()) / Fijo.ESCALA
				_efectos.chispas(pos_v, Color("#E26864"), 18)
				_efectos.texto(pos_v + Vector2(0, -50), Textos.t("CURA", [int(e["cantidad"])]), Color("#E26864"))
				_sonido.sfx("curacion", -2.0, 0.9)
			"escudo":
				var j := partida.jugadores[int(e["jugador"])]
				_efectos.anillo(Vector2(j.x, j.centro_y()) / Fijo.ESCALA, Color.WHITE, 45.0)
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -90),
						Textos.t("BLOQUEADO"), Paleta.CIELO_CLARO)
				_sonido.sfx("bloqueado", -4.0)
			"dano":
				var j := partida.jugadores[int(e["jugador"])]
				# Daño a un rival durante el turno del que dispara (las caídas propias no cuentan).
				if j.id != partida.activo:
					_contar(partida.activo, "dano", int(e["cantidad"]))
					var est: Dictionary = _estadisticas[partida.activo]
					est["mayor"] = maxi(int(est["mayor"]), int(e["cantidad"]))
					if not _disparo_acerto:
						_disparo_acerto = true
						_contar(partida.activo, "aciertos", 1)
						if absi(partida.viento) >= 7:
							_contar(partida.activo, "aciertos_viento", 1)
				_personajes[j.id].golpe()
				# Si le ha dado una ulti, su final se queda un rato encima del rival.
				# La cinemática empieza solo si la ulti le da a un rival: primero se ve
				# el impacto (a cámara lenta) y luego entra el vídeo.
				if _ulti_de != "" and j.id != partida.activo and e["causa"] == "explosion":
					if not _cine_hecha and Cinematica.toca(_ulti_de):
						_cine_hecha = true
						_poner_cinematica(_ulti_de)
					if _cinematica:
						_remates_pendientes.append([_personajes[j.id], _ulti_de])
					else:
						_lanzar_remate(_personajes[j.id], _ulti_de)
						_personajes[j.id].derribar(not j.vivo)
				_efectos.texto(Vector2(j.x, j.centro_y()) / Fijo.ESCALA + Vector2(0, -50),
						"-%d" % int(e["cantidad"]), Paleta.CORAL, clampi(30 + int(e["cantidad"]) / 8, 32, 64))
				# Cuanto más fuerte el golpe, más se congela y tiembla (v0.8).
				_frenazo = maxi(_frenazo, clampi(int(e["cantidad"]) / 25, 4, 12))
				_camara.temblar(minf(26.0, 8.0 + int(e["cantidad"]) / 14.0))
				_sonido.sfx("dano", -4.0)
			"muerte":
				var j := partida.jugadores[int(e["jugador"])]
				var texto := Textos.t("AL_VACIO") if e["causa"] == "vacio" else Textos.t("KO")
				_efectos.texto(Vector2(j.x, mini(j.centro_y(), partida.terreno.alto * Fijo.ESCALA)) / Fijo.ESCALA
						+ Vector2(0, -80), texto, Color.WHITE)
				_sonido.sfx("muerte")
				# KO: cae de espaldas y se queda en el suelo (si hay cinemática, al acabar).
				if e["causa"] != "vacio" and _cinematica == null:
					_personajes[j.id].derribar(true)
			"paso":
				_pasos_sonido += 1
				if _pasos_sonido % 14 == 0:
					_sonido.sfx("paso", -12.0, randf_range(0.9, 1.1))
			"tiempo_agotado":
				_hud.mostrar_banner(Textos.t("TIEMPO_AGOTADO"))
			"fin":
				var ganador: int = int(e["ganador"])
				var texto := Textos.t("EMPATE") if ganador < 0 else Textos.t("GANA", [_hud.nombres[ganador]])
				_hud.mostrar_fin(texto, _estadisticas, ganador, partida.turno)
				_sumar_pase(ganador)
				# Si gana la IA suena la música de derrota.
				var perdio := _ia != null and ganador == _ia.id_jugador
				_sonido.musica("res://assets/audio/music/%s.ogg" % ("derrota" if perdio else "victoria"), false)
				print("Partida terminada. Semilla %d, %d entradas, hash %d" % [semilla, registro.size(), partida.hash_estado()])


## Experiencia del pase de temporada al acabar (v0.7.1). Contra la IA y online cuenta
## el jugador de este móvil; con 2 jugadores en el mismo móvil, solo la parte fija.
func _sumar_pase(ganador: int) -> void:
	if _pase_sumado:
		return
	_pase_sumado = true
	var local := _ia == null and _lock == null
	var yo := _lock.local if _lock else 0
	var ia := int(_ia.nivel) if _ia else -1
	var res := PaseBatalla.sumar_partida(ganador == yo, ia, local)
	# Retos (v0.7.5): solo contra la IA u online. Su XP ya va al pase.
	if not local and yo < _estadisticas.size():
		var datos_reto := _estadisticas[yo].duplicate()
		datos_reto["gano"] = ganador == yo
		datos_reto["campeon"] = str(partida.jugadores[yo].personaje.get("id", ""))
		datos_reto["dificil"] = ia == 2 or _lock != null
		var hechos := Retos.sumar_partida(datos_reto)
		if not hechos.is_empty():
			res["retos"] = hechos
			for h: Dictionary in hechos:
				res["xp"] = int(res["xp"]) + int(h["xp"])
			res["nivel_despues"] = PaseBatalla.nivel()
	if _clasificatoria:
		res["liga"] = _sumar_liga(ganador)
	_hud.mostrar_xp(res)


## Apunta el resultado de la clasificatoria (una sola vez) y devuelve el cambio.
func _sumar_liga(ganador: int) -> Dictionary:
	if _liga_sumada or not _clasificatoria:
		return {}
	_liga_sumada = true
	var resultado := 0.5 if ganador < 0 else (1.0 if ganador == _lock.local else 0.0)
	return Clasificatoria.sumar(resultado, _puntos_rival)
