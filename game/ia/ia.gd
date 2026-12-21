class_name IA
extends RefCounted
## Rival controlado por la máquina, con tres niveles (0 = fácil, 1 = normal,
## 2 = difícil).
##
## La IA no hace trampas con la simulación: cada tick devuelve una *entrada*, igual
## que la que produce un jugador con el HUD, y esa entrada se guarda en el registro
## de la partida. Para decidir, prueba tiros con `Partida.probar_tiro()`, que solo
## lee el estado (terreno, viento, posiciones) y no cambia nada.
##
## Cómo juega un turno:
##   1. Se gira hacia el rival si hace falta (un paso de movimiento).
##   2. Piensa: prueba una rejilla de ángulos y potencias y luego afina alrededor de
##      los mejores (repartido en varios ticks para no congelar la pantalla).
##   3. Le suma un error según el nivel (la fácil falla mucho, la difícil casi nada).
##   4. Usa un ítem si le conviene, gira el cañón poco a poco, carga la potencia y
##      suelta, como lo haría una persona.
##
## Es determinista: el mismo estado y la misma semilla dan la misma decisión (los
## tiros se prueban en orden fijo y el error sale de su propio Prng).

enum Nivel { FACIL, NORMAL, DIFICIL }
enum Paso { INICIO, GIRAR, PENSAR, ITEM, ANGULO, CARGAR, ESPERAR }

## Tiros probados por tick de pensamiento (a 60 ticks/s, unas centenas en total).
## Tiempo máximo de pensamiento por tick (µs). En un móvil lento piensa durante más
## ticks en vez de bajar los FPS. La decisión no depende de esto: los tiros se
## prueban siempre en el mismo orden; solo cambia cuántos ticks tarda.
const PRESUPUESTO_US := 3000
## Subpaso de las pruebas (milipíxeles): más largo que el real para ir más rápido.
const PASO_PRUEBA := 4000

var nivel: int = Nivel.NORMAL
var id_jugador: int = 1
## Potencia que está "cargando" (para que el HUD la muestre); -1 si no carga.
var potencia_cargando: int = -1

var _prng: Prng
var _turno: int = -1
var _paso: Paso = Paso.INICIO
var _candidatos: Array = []
var _indice: int = 0
var _mejores: Array = []  # [puntuación, ángulo, potencia], de mejor a peor.
var _afinado: bool = false
## Modo del disparo que va a usar (Partida.MODO_NORMAL, _ESPECIAL o _ULTI).
var _modo: int = Partida.MODO_NORMAL
## Subpaso de las pruebas de este turno: fino (el del disparo real) para los
## proyectiles que rebotan, porque un error de 1-2 px cambia el rebote entero.
var _paso_prueba: int = PASO_PRUEBA
var _item: String = ""
var _angulo_objetivo: int = 45
var _potencia_objetivo: int = 50
var _espera: int = 0
## Tiros que lleva la IA en la partida (la normal se va corrigiendo con ellos).
var _tiros: int = 0


func _init(p_nivel: int, p_id: int, semilla: int) -> void:
	nivel = p_nivel
	id_jugador = p_id
	_prng = Prng.new((semilla ^ 0x5A17) + p_id * 7919)


## Entrada para este tick. Llamar solo cuando le toca a la IA y la fase es APUNTAR.
func entrada(p: Partida) -> Dictionary:
	if p.turno != _turno:
		_turno = p.turno
		_paso = Paso.INICIO
		potencia_cargando = -1
	var j := p.jugadores[id_jugador]
	var rival := _rival(p)
	if rival == null:
		return {}
	match _paso:
		Paso.INICIO:
			_espera = 20 + _prng.rango(0, 20)  # Una pequeña pausa "humana".
			_paso = Paso.GIRAR
			# Calma: se usa antes de apuntar (cambia el viento con el que se calcula).
			if int(j.items.get("calma", 0)) > 0 and not j.item_usado and absi(p.viento) >= 6 \
					and nivel != Nivel.FACIL:
				return {"item": "calma"}
			return {}
		Paso.GIRAR:
			var lado: int = signi(rival.x - j.x)
			if lado != 0 and lado != j.mirando:
				# Un paso hacia el rival basta para darse la vuelta.
				return {"mover": lado}
			_preparar_busqueda(p, j)
			_paso = Paso.PENSAR
			return {}
		Paso.PENSAR:
			_pensar(p, j, rival)
			if _espera > 0:
				_espera -= 1
			if _indice >= _candidatos.size() and _afinado and _espera <= 0:
				_decidir(p, j)
				_paso = Paso.ITEM
			return {}
		Paso.ITEM:
			_paso = Paso.ANGULO
			if _item != "":
				return {"item": _item}
			return {}
		Paso.ANGULO:
			if j.angulo == _angulo_objetivo:
				_paso = Paso.CARGAR
				potencia_cargando = 0
				return {}
			# Gira el cañón un grado cada 2 ticks (se ve cómo apunta).
			if p.tick % 2 == 0:
				return {"angulo": j.angulo + signi(_angulo_objetivo - j.angulo)}
			return {}
		Paso.CARGAR:
			potencia_cargando += 1
			if potencia_cargando >= _potencia_objetivo:
				var e := {"disparar": _potencia_objetivo}
				if _modo == Partida.MODO_ESPECIAL:
					e["especial"] = true
				elif _modo == Partida.MODO_ULTI:
					e["ulti"] = true
				potencia_cargando = -1
				_paso = Paso.ESPERAR
				return e
			return {}
	return {}


func _rival(p: Partida) -> JugadorSim:
	var mejor: JugadorSim = null
	var j := p.jugadores[id_jugador]
	for otro in p.jugadores:
		if otro.vivo and otro.equipo != j.equipo:
			if mejor == null or absi(otro.x - j.x) < absi(mejor.x - j.x):
				mejor = otro
	return mejor


## Si ya terminó de pensar (para que el HUD muestre "pensando…").
func pensando() -> bool:
	return _paso == Paso.PENSAR or _paso == Paso.GIRAR or _paso == Paso.INICIO


## Elige el modo (ulti, especial o normal) y arma la rejilla gruesa de tiros.
func _preparar_busqueda(p: Partida, j: JugadorSim) -> void:
	var tipo_especial: String = str(j.personaje["especial"].get("tipo", "bala"))
	# El muro de Raíz es defensivo: la IA no lo usa. El Destello de Lumen tampoco se
	# usa para atacar: llevaría a Lumen junto al rival, donde los ataques múltiples
	# (semillas, perlas, brasas) le entran enteros. Queda para el jugador humano.
	var puede_especial: bool = j.enfriamiento_especial == 0 and tipo_especial != "muro" \
			and tipo_especial != "salto"
	var usar_ulti: bool = false
	var usar_especial: bool = false
	# Las tiradas se hacen siempre (en el mismo orden) para no cambiar la secuencia
	# del Prng según el estado.
	var tirada_ulti: int = _prng.rango(0, 99)
	var tirada_especial: int = _prng.rango(0, 99)
	match nivel:
		Nivel.FACIL:
			usar_ulti = tirada_ulti < 50
			usar_especial = tirada_especial < 30
		Nivel.NORMAL:
			usar_ulti = tirada_ulti < 65
			usar_especial = tirada_especial < 45
		_:
			usar_ulti = true
			usar_especial = true
	_modo = Partida.MODO_NORMAL
	if usar_ulti and p.ulti_lista(j):
		_modo = Partida.MODO_ULTI
	elif usar_especial and puede_especial:
		_modo = Partida.MODO_ESPECIAL
	var tipo_tiro: String = str(Partida.datos_modo(j, _modo).get("tipo", "bala"))
	_paso_prueba = 1500 if tipo_tiro == "rebote" else PASO_PRUEBA
	var paso_angulo: int = 10 if nivel == Nivel.FACIL else 5
	var paso_potencia: int = 10 if nivel == Nivel.FACIL else 7
	_candidatos.clear()
	_indice = 0
	_mejores.clear()
	_afinado = nivel != Nivel.DIFICIL  # Solo la difícil afina el tiro (v0.7.3).
	var a_min: int = int(j.personaje["angulo_minimo"])
	var a_max: int = int(j.personaje["angulo_maximo"])
	var a := a_min
	while a <= a_max:
		var pot := 20
		while pot <= 100:
			_candidatos.append([a, pot])
			pot += paso_potencia
		a += paso_angulo


## Prueba unos cuantos tiros de la lista. Al acabar la rejilla gruesa, añade una
## rejilla fina alrededor de los mejores (niveles normal y difícil).
func _pensar(p: Partida, j: JugadorSim, rival: JugadorSim) -> void:
	var inicio := Time.get_ticks_usec()
	while _indice < _candidatos.size():
		if Time.get_ticks_usec() - inicio > PRESUPUESTO_US:
			break
		var c: Array = _candidatos[_indice]
		_indice += 1
		var r := p.probar_tiro(j, int(c[0]), int(c[1]), _modo, _paso_prueba)
		_anotar(_puntuar(p, j, rival, r), int(c[0]), int(c[1]))
	if _indice >= _candidatos.size() and not _afinado:
		_afinado = true
		var radio: int = 2 if nivel == Nivel.NORMAL else 3
		var cuantos: int = 1 if nivel == Nivel.NORMAL else 3
		var a_min: int = int(j.personaje["angulo_minimo"])
		var a_max: int = int(j.personaje["angulo_maximo"])
		for m in _mejores.slice(0, cuantos):
			for da in range(-radio, radio + 1):
				for dp in range(-radio * 2, radio * 2 + 1, 2):
					var a: int = clampi(int(m[1]) + da, a_min, a_max)
					var pot: int = clampi(int(m[2]) + dp, 0, 100)
					_candidatos.append([a, pot])


## Menos es mejor: distancia del impacto al rival, con castigos por salirse del mapa
## o por caer cerca de uno mismo.
func _puntuar(p: Partida, j: JugadorSim, rival: JugadorSim, r: Dictionary) -> int:
	if r.is_empty() or r["fuera"]:
		return 100000
	var ix: int = int(r["x"])
	var iy: int = int(r["y"])
	var dx: int = ix - rival.x / Fijo.ESCALA
	var dy: int = iy - rival.centro_y() / Fijo.ESCALA
	var puntos: int = Fijo.raiz(dx * dx + dy * dy)
	var sx: int = ix - j.x / Fijo.ESCALA
	var sy: int = iy - j.centro_y() / Fijo.ESCALA
	var datos := Partida.datos_modo(j, _modo)
	var peligro: int = int(datos.get("radio_dano", 60)) + int(j.personaje["radio_cuerpo"]) + 10
	if sx * sx + sy * sy < peligro * peligro:
		puntos += 5000
	return puntos


func _anotar(puntos: int, angulo: int, potencia: int) -> void:
	# Lista corta ordenada (los 3 mejores), con desempate fijo para ser determinista.
	_mejores.append([puntos, angulo, potencia])
	_mejores.sort_custom(func(x: Array, y: Array) -> bool:
		if x[0] != y[0]:
			return x[0] < y[0]
		if x[1] != y[1]:
			return x[1] < y[1]
		return x[2] < y[2])
	if _mejores.size() > 3:
		_mejores.resize(3)


## Aplica el error del nivel y decide el ítem.
func _decidir(p: Partida, j: JugadorSim) -> void:
	var mejor: Array = _mejores[0] if not _mejores.is_empty() else [100000, 45, 60]
	var angulo: int = int(mejor[1])
	var potencia: int = int(mejor[2])
	match nivel:
		Nivel.FACIL:
			angulo += _prng.rango(-5, 5)
			potencia += _prng.rango(-9, 9)
		Nivel.NORMAL:
			# v0.7.3: la normal falla de verdad y se corrige como una persona: los
			# primeros tiros se desvían bastante y el error baja con cada tiro (sin
			# llegar a cero). De vez en cuando calcula mal la fuerza.
			var f := maxf(0.25, 1.0 - _tiros * 0.18)
			angulo += int(round(_prng.rango(-4, 4) * f))
			potencia += int(round(_prng.rango(-8, 8) * f))
			if _prng.rango(0, 99) < 12:
				potencia += _prng.rango(-12, 12)
		_:
			if _prng.rango(0, 99) < 15:
				potencia += _prng.rango(-1, 1)
	_angulo_objetivo = clampi(angulo, int(j.personaje["angulo_minimo"]), int(j.personaje["angulo_maximo"]))
	_potencia_objetivo = clampi(potencia, 10, 100)
	_item = _elegir_item(j, int(mejor[0]))
	_tiros += 1


func _elegir_item(j: JugadorSim, puntuacion: int) -> String:
	var vida_pct: int = j.vida * 100 / j.vida_max
	var tiene := func(item: String) -> bool: return int(j.items.get(item, 0)) > 0
	match nivel:
		Nivel.FACIL:
			if vida_pct < 30 and tiene.call("curacion") and _prng.rango(0, 1) == 0:
				return "curacion"
			if tiene.call("doble") and _prng.rango(0, 99) < 15:
				return "doble"
		Nivel.NORMAL:
			if vida_pct < 40 and tiene.call("curacion"):
				return "curacion"
			if puntuacion < 25 and tiene.call("doble"):
				return "doble"
			if vida_pct < 60 and tiene.call("escudo") and _prng.rango(0, 99) < 40:
				return "escudo"
		_:
			if vida_pct < 45 and tiene.call("curacion"):
				return "curacion"
			if puntuacion < 20 and tiene.call("doble"):
				return "doble"
			if vida_pct < 70 and tiene.call("escudo"):
				return "escudo"
	# Potenciadores nuevos (v0.7.3), iguales en todos los niveles salvo el azar.
	if vida_pct < 55 and tiene.call("espejo") and _prng.rango(0, 99) < 60:
		return "espejo"
	if puntuacion < 30 and vida_pct < 80 and tiene.call("vampiro"):
		return "vampiro"
	if vida_pct < 35 and tiene.call("salto") and _prng.rango(0, 99) < 30:
		return "salto"
	return ""
