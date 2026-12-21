extends SceneTree
## Prueba de punta a punta del modo online contra el servidor falso de Realtime
## (tools/realtime_falso.py), con dos "móviles" dentro del mismo proceso:
##   1. Sala con código: el anfitrión la crea, el invitado entra con el código y juegan
##      una partida entera con bots, sincronizada por la red. Los estados finales
##      deben ser idénticos.
##   2. Partida rápida: dos jugadores buscan rival y el emparejamiento los junta.
##   3. Clasificatoria (v0.7.2): otros dos buscan partida de liga a la vez que los de
##      la rápida; se emparejan entre ellos (canal aparte) y se pasan los puntos.
##   4. Desconexión: si uno se va, el otro recibe "rival_se_fue".
## Uso (desde game/, con el servidor en marcha):
##   python3 ../tools/realtime_falso.py 4011 &
##   godot --headless -s res://tests/online_e2e.gd

var _fase: int = 0
var _frames: int = 0
var _salas: Array[SalaOnline] = []
var _moviles: Array = []  # {"sala", "p", "l", "bot"}
var _fallos: Array[String] = []
var _rapida: Array = []
var _liga: Array = []
var _se_fue: bool = false


func _initialize() -> void:
	Engine.set_meta("online_config", {"url": "http://127.0.0.1:4011", "clave": "clave-de-prueba"})
	Textos.registrar()
	var anfitrion := _sala("lumen")
	var invitado := _sala("coral")
	for k in 2:
		var s: SalaOnline = [anfitrion, invitado][k]
		s.empezar.connect(_al_empezar.bind(s))
		s.fallo.connect(func(t: String) -> void: _fallos.append("sala %d: %s" % [k, t]))
	anfitrion.crear_sala()


func _sala(pj: String) -> SalaOnline:
	var s := SalaOnline.new()
	s.personaje = pj
	root.add_child(s)
	_salas.append(s)
	return s


func _al_empezar(cfg: Dictionary, sala: SalaOnline) -> void:
	var m := {"sala": sala, "p": Datos.partida(int(cfg["semilla"]), str(cfg["mapa"]), cfg["personajes"], cfg.get("potenciadores", [])),
			"l": Lockstep.new(int(cfg["local"])), "bot": Prng.new(31 + int(cfg["local"])), "cfg": cfg}
	sala.mensaje_partida.connect(func(evento: String, datos: Dictionary) -> void:
		var l: Lockstep = m["l"]
		if evento == "entradas":
			l.recibir_paquete(datos)
		elif evento == "control":
			l.recibir_control(datos))
	_moviles.append(m)
	print("empieza móvil local=%d semilla=%d mapa=%s %s" % [cfg["local"], cfg["semilla"], cfg["mapa"], str(cfg["personajes"])])


func _process(_delta: float) -> bool:
	_frames += 1
	match _fase:
		0:
			# Cuando el anfitrión ya está esperando, entra el invitado con el código.
			if _frames == 30:
				print("código de sala: ", _salas[0].codigo)
				_salas[1].unirse_a(_salas[0].codigo)
			if _moviles.size() == 2:
				_fase = 1
		1:
			for vuelta in 8:
				for m in _moviles:
					_paso(m)
			var a: Partida = _moviles[0]["p"]
			var b: Partida = _moviles[1]["p"]
			if a.fase == Partida.Fase.FIN and b.fase == Partida.Fase.FIN:
				var iguales := a.hash_estado() == b.hash_estado() and a.tick == b.tick
				print("partida por código terminada: tick %d, turnos %d, ganador %d, estados iguales: %s" % [a.tick, a.turno, a.ganador, iguales])
				if not iguales:
					_fallos.append("los estados finales difieren")
				if (_moviles[0]["cfg"]["personajes"] as Array) != (_moviles[1]["cfg"]["personajes"] as Array):
					_fallos.append("personajes distintos")
				_empezar_rapida()
				_fase = 2
		2:
			if _rapida.size() == 2 and _liga.size() == 2:
				var l0: Dictionary = _liga[0]
				var l1: Dictionary = _liga[1]
				var ok_liga: bool = l0["semilla"] == l1["semilla"] and bool(l0["clasificatoria"]) \
						and bool(l1["clasificatoria"]) and int(l0["puntos_rival"]) == Clasificatoria.puntos
				print("clasificatoria emparejada: %s" % ok_liga)
				if not ok_liga:
					_fallos.append("la clasificatoria no cuadra: %s / %s" % [l0, l1])
				if bool(_rapida[0].get("clasificatoria", false)):
					_fallos.append("la partida rápida salió como clasificatoria")
				var c0: Dictionary = _rapida[0]
				var c1: Dictionary = _rapida[1]
				var ok: bool = c0["semilla"] == c1["semilla"] and int(c0["local"]) + int(c1["local"]) == 1
				print("partida rápida emparejada: %s" % ok)
				if not ok:
					_fallos.append("la partida rápida no cuadra: %s / %s" % [c0, c1])
				# 3. Desconexión: el que no es anfitrión se va.
				for s in _salas.slice(2, 4):
					if s.modo == SalaOnline.Modo.UNIRSE:
						s.cancelar()
				_fase = 3
				_frames = 0
		3:
			if _se_fue:
				print("desconexión detectada")
				return _terminar()
			if _frames > 600:
				_fallos.append("no se detectó la desconexión")
				return _terminar()
	if _frames > 60 * 60 * 10 and _fase < 3:
		_fallos.append("tiempo agotado en la fase %d" % _fase)
		return _terminar()
	return false


func _empezar_rapida() -> void:
	for pj in ["brasa", "raiz"]:
		var s := _sala(pj)
		s.empezar.connect(func(cfg: Dictionary) -> void: _rapida.append(cfg))
		s.rival_se_fue.connect(func() -> void: _se_fue = true)
		s.partida_rapida()
	for pj in ["lumen", "cirro"]:
		var s := _sala(pj)
		s.empezar.connect(func(cfg: Dictionary) -> void: _liga.append(cfg))
		s.clasificatoria()


func _paso(m: Dictionary) -> void:
	var p: Partida = m["p"]
	var l: Lockstep = m["l"]
	var sala: SalaOnline = m["sala"]
	if p.fase == Partida.Fase.FIN or not l.puede_avanzar(p):
		return
	var era_local := l.turno_local(p)
	var e := {}
	if era_local:
		var bot: Prng = m["bot"]
		if bot.rango(0, 59) == 0:
			e = {"disparar": bot.rango(40, 95), "angulo": bot.rango(25, 65), "ulti": true}
		elif bot.rango(0, 12) == 0:
			e = {"mover": bot.rango(-1, 1)}
	elif p.fase == Partida.Fase.APUNTAR:
		e = l.entrada_rival(p)
	var eventos := p.paso(e)
	if era_local:
		var paquete := l.registrar_local(p.tick, e, l.turno_local(p))
		if not paquete.is_empty():
			sala.enviar("entradas", paquete)
	for ev in eventos:
		if ev["tipo"] == "turno":
			sala.enviar("control", l.control_local(int(ev["turno"]), p.hash_estado()))
	if l.desincronizado:
		_fallos.append("desincronización detectada por hash")


func _terminar() -> bool:
	for s in _salas:
		s.cancelar()
	if _fallos.is_empty():
		print("ONLINE E2E: OK")
	else:
		print("ONLINE E2E: FALLOS\n  " + "\n  ".join(_fallos))
	return true
