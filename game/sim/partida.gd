class_name Partida
extends RefCounted
## Simulación determinista de una partida de artillería por turnos.
##
## Contrato:
## - `paso(entrada)` avanza exactamente 1 tick (1/60 s) y devuelve los eventos de ese
##   tick. Con la misma semilla, la misma configuración y la misma lista de entradas,
##   el resultado es idéntico bit a bit (lo comprueban las pruebas de repetición).
## - No usa nodos, `float`, `randf()` ni el reloj. El render solo lee este estado.
## - Está pensada para N jugadores (el 2v2 llega después); hoy se juega 1v1.
##
## Entrada de un tick (Dictionary; las claves que falten no hacen nada):
##   "mover": -1 | 0 | 1     moverse a la izquierda o la derecha (gasta combustible)
##   "angulo": int           fija el ángulo de tiro (se limita al rango del personaje)
##   "disparar": int         dispara con esa potencia (0..100)
##   "especial": bool        junto con "disparar", usa el disparo especial

enum Fase { APUNTAR, VUELO, ASENTANDO, FIN }

var reglas: Dictionary = {}
var mapa: Dictionary = {}
var terreno: Terreno
var prng: Prng
var semilla: int = 0
var jugadores: Array[JugadorSim] = []
var proyectiles: Array[ProyectilSim] = []

var tick: int = 0
var turno: int = 0
var activo: int = 0
var fase: Fase = Fase.APUNTAR
var ticks_restantes: int = 0
var viento: int = 0
var ticks_pausa: int = 0
## Id del ganador, o -1 si es empate (todos caídos a la vez) o aún no terminó.
var ganador: int = -1

var _eventos: Array[Dictionary] = []


## Crea una partida nueva. `personajes` tiene un Dictionary por jugador.
static func nueva(p_semilla: int, p_reglas: Dictionary, p_mapa: Dictionary,
		personajes: Array) -> Partida:
	var p := Partida.new()
	p.semilla = p_semilla
	p.reglas = p_reglas
	p.mapa = p_mapa
	p.prng = Prng.new(p_semilla)
	p.terreno = Terreno.generar(p_semilla, p_mapa)
	var apariciones: Array = p_mapa["aparicion_x"]
	var variacion: int = int(p_mapa["aparicion_variacion"])
	for i in personajes.size():
		var j := JugadorSim.new()
		j.id = i
		j.equipo = i % 2
		j.personaje = personajes[i]
		j.vida_max = int(j.personaje["vida"])
		j.vida = j.vida_max
		j.combustible_max = int(j.personaje["combustible"])
		j.combustible = j.combustible_max
		j.angulo = 45
		var px: int = int(apariciones[i % apariciones.size()]) + p.prng.rango(-variacion, variacion)
		j.mirando = 1 if px < p.terreno.ancho / 2 else -1
		p._colocar_en_suelo(j, px)
		p.jugadores.append(j)
	p.activo = p.prng.rango(0, personajes.size() - 1)
	p._empezar_turno()
	return p


## Avanza un tick. Devuelve los eventos ocurridos (para sonido y efectos).
func paso(entrada: Dictionary = {}) -> Array[Dictionary]:
	_eventos = []
	if fase == Fase.FIN:
		return _eventos
	tick += 1
	match fase:
		Fase.APUNTAR:
			_tick_apuntar(entrada)
		Fase.VUELO:
			_tick_vuelo()
		Fase.ASENTANDO:
			_tick_asentando()
	_aplicar_gravedad()
	return _eventos


# --- Fases -------------------------------------------------------------------

func _tick_apuntar(entrada: Dictionary) -> void:
	var j := jugadores[activo]
	# Si el activo murió (p. ej., cayó al vacío) o ya solo queda un equipo, se
	# cierra el turno y la fase de asentado decide si la partida terminó.
	if not j.vivo or _equipos_vivos() <= 1:
		_terminar_acciones()
		return
	if entrada.has("angulo"):
		j.angulo = Fijo.limitar(int(entrada["angulo"]),
				int(j.personaje["angulo_minimo"]), int(j.personaje["angulo_maximo"]))
	var dir: int = int(entrada.get("mover", 0))
	if dir != 0 and not j.cayendo:
		_mover(j, signi(dir))
	if entrada.has("disparar") and not j.cayendo:
		var especial: bool = bool(entrada.get("especial", false)) and j.enfriamiento_especial == 0
		_disparar(j, Fijo.limitar(int(entrada["disparar"]), 0, 100), especial)
		return
	ticks_restantes -= 1
	if ticks_restantes <= 0:
		_emitir({"tipo": "tiempo_agotado", "jugador": j.id})
		_terminar_acciones()


func _tick_vuelo() -> void:
	var quedan: bool = false
	for p in proyectiles:
		if p.activo:
			_mover_proyectil(p)
			quedan = quedan or p.activo
	if not quedan:
		proyectiles.clear()
		_terminar_acciones()


func _tick_asentando() -> void:
	if ticks_pausa > 0:
		ticks_pausa -= 1
		return
	for j in jugadores:
		if j.vivo and j.cayendo:
			return
	# Fin de partida: queda un jugador (o un equipo, cuando haya 2v2) o ninguno.
	if _equipos_vivos() <= 1:
		fase = Fase.FIN
		ganador = -1
		for j in jugadores:
			if j.vivo:
				ganador = j.id
				break
		_emitir({"tipo": "fin", "ganador": ganador})
		return
	_pasar_turno()


func _equipos_vivos() -> int:
	var equipos: Dictionary = {}
	for j in jugadores:
		if j.vivo:
			equipos[j.equipo] = true
	return equipos.size()


## Tras disparar (o agotar el tiempo) se espera a que todo se asiente.
func _terminar_acciones() -> void:
	fase = Fase.ASENTANDO
	ticks_pausa = int(reglas["pausa_tras_impacto_ticks"])


func _pasar_turno() -> void:
	var n: int = jugadores.size()
	for k in range(1, n + 1):
		var candidato: int = (activo + k) % n
		if jugadores[candidato].vivo:
			activo = candidato
			break
	_empezar_turno()


func _empezar_turno() -> void:
	turno += 1
	fase = Fase.APUNTAR
	var maximo: int = int(reglas["viento_maximo"])
	viento = prng.rango(-maximo, maximo)
	ticks_restantes = int(reglas["segundos_por_turno"]) * int(reglas["ticks_por_segundo"])
	var j := jugadores[activo]
	j.combustible = j.combustible_max
	if j.enfriamiento_especial > 0:
		j.enfriamiento_especial -= 1
	_emitir({"tipo": "turno", "jugador": activo, "turno": turno, "viento": viento})


# --- Movimiento ----------------------------------------------------------------

## Mueve al jugador un tick hacia `dir`, subiendo o bajando pendientes suaves.
func _mover(j: JugadorSim, dir: int) -> void:
	j.mirando = dir
	if j.combustible <= 0:
		return
	var nx: int = j.x + dir * int(j.personaje["velocidad_movimiento"])
	var px_viejo: int = j.x / Fijo.ESCALA
	var px: int = nx / Fijo.ESCALA
	if nx < 0 or px >= terreno.ancho:
		return
	if px == px_viejo:
		# Aún no cambió de columna de píxel: solo avanza la fracción.
		j.x = nx
		return
	var pie: int = j.y / Fijo.ESCALA
	var subida_max: int = int(j.personaje["subida_maxima"])
	var nuevo_pie: int = pie
	var subida: int = 0
	if terreno.es_solido(px, pie):
		# Hay terreno delante: intenta subir.
		while terreno.es_solido(px, nuevo_pie) and subida < subida_max:
			nuevo_pie -= 1
			subida += 1
		if terreno.es_solido(px, nuevo_pie):
			return  # Pared demasiado alta: no avanza ni gasta.
	else:
		# Delante está vacío: baja la pendiente si hay suelo cerca.
		var bajada: int = 0
		while not terreno.es_solido(px, nuevo_pie + 1) and bajada < subida_max:
			nuevo_pie += 1
			bajada += 1
	j.x = nx
	j.y = nuevo_pie * Fijo.ESCALA
	j.combustible = maxi(0, j.combustible
			- int(j.personaje["costo_movimiento"]) - subida * int(j.personaje["costo_subida"]))
	_emitir({"tipo": "paso", "jugador": j.id})


## Coloca al jugador sobre la primera superficie de la columna (al aparecer).
func _colocar_en_suelo(j: JugadorSim, px: int) -> void:
	var x_ok: int = px
	# Si en esa columna no hay suelo, busca la columna con suelo más cercana.
	for d in range(0, terreno.ancho):
		if terreno.primer_solido_bajo(px + d, 0) >= 0:
			x_ok = px + d
			break
		if terreno.primer_solido_bajo(px - d, 0) >= 0:
			x_ok = px - d
			break
	j.x = x_ok * Fijo.ESCALA + Fijo.ESCALA / 2
	j.y = (terreno.primer_solido_bajo(x_ok, 0) - 1) * Fijo.ESCALA


## Gravedad para todos los jugadores: si no hay suelo bajo los pies, caen.
func _aplicar_gravedad() -> void:
	for j in jugadores:
		if not j.vivo:
			continue
		var px: int = j.x / Fijo.ESCALA
		var pie: int = j.y / Fijo.ESCALA
		if not j.cayendo:
			if terreno.es_solido(px, pie + 1):
				continue
			j.cayendo = true
			j.vy = 0
			j.y_inicio_caida = pie
		j.vy = mini(j.vy + int(reglas["gravedad"]), int(reglas["velocidad_caida_maxima"]))
		# Baja píxel a píxel para no atravesar el suelo.
		var destino: int = (j.y + j.vy) / Fijo.ESCALA
		var aterriza: bool = false
		while pie < destino:
			if terreno.es_solido(px, pie + 1):
				aterriza = true
				break
			pie += 1
		if not aterriza and terreno.es_solido(px, pie + 1):
			aterriza = true
		if aterriza:
			j.y = pie * Fijo.ESCALA
			j.cayendo = false
			j.vy = 0
			var altura: int = pie - j.y_inicio_caida
			var dano: int = maxi(0, altura - int(reglas["caida_umbral"])) * int(reglas["caida_dano_por_pixel"])
			_emitir({"tipo": "aterriza", "jugador": j.id, "altura": altura})
			if dano > 0:
				_danar(j, dano, "caida")
		else:
			j.y += j.vy
			if j.y / Fijo.ESCALA > terreno.alto + 40:
				# Cayó al vacío: queda eliminado.
				j.vida = 0
				j.vivo = false
				j.cayendo = false
				_emitir({"tipo": "muerte", "jugador": j.id, "causa": "vacio"})


# --- Disparo y proyectiles ------------------------------------------------------

func _disparar(j: JugadorSim, potencia: int, especial: bool) -> void:
	j.ultima_potencia = potencia
	var datos: Dictionary = j.personaje["especial"] if especial else j.personaje["disparo"]
	var cantidad: int = int(datos.get("cantidad", 1))
	var separacion: int = int(datos.get("separacion_angulo", 0))
	for k in cantidad:
		var desfase: int = (k - (cantidad - 1) / 2) * separacion if cantidad > 1 else 0
		proyectiles.append(_crear_proyectil(j, j.angulo + desfase, potencia, datos, especial))
	if especial:
		j.enfriamiento_especial = int(j.personaje["especial"]["enfriamiento_turnos"]) + 1
	fase = Fase.VUELO
	_emitir({"tipo": "disparo", "jugador": j.id, "potencia": potencia, "especial": especial})


func _crear_proyectil(j: JugadorSim, angulo: int, potencia: int, datos: Dictionary,
		especial: bool) -> ProyectilSim:
	var p := ProyectilSim.new()
	var velocidad: int = potencia * int(reglas["velocidad_por_potencia"])
	var cos_a: int = Fijo.coseno(angulo)
	var sin_a: int = Fijo.seno(angulo)
	# Sale de la boca del cañón (a 28 px del centro, en la dirección de tiro).
	p.x = j.x + j.mirando * 28 * cos_a * Fijo.ESCALA / Fijo.ESCALA_TRIG
	p.y = j.centro_y() - 28 * sin_a * Fijo.ESCALA / Fijo.ESCALA_TRIG
	p.vx = j.mirando * velocidad * cos_a / Fijo.ESCALA_TRIG
	p.vy = -velocidad * sin_a / Fijo.ESCALA_TRIG
	p.dano = int(datos["dano"])
	p.radio_crater = int(datos["radio_crater"])
	p.radio_dano = int(datos["radio_dano"])
	p.dueno = j.id
	p.tipo = "especial" if especial else "normal"
	return p


func _mover_proyectil(p: ProyectilSim) -> void:
	p.ticks_vida += 1
	p.vx += viento * int(reglas["aceleracion_por_viento"])
	p.vy += int(reglas["gravedad"])
	# Subpasos de como mucho 1,5 px para no atravesar terreno fino ni jugadores.
	var subpasos: int = maxi(Fijo.absoluto(p.vx), Fijo.absoluto(p.vy)) / 1500 + 1
	var dx: int = p.vx / subpasos
	var dy: int = p.vy / subpasos
	for s in subpasos:
		p.x += dx
		p.y += dy
		var px: int = p.x / Fijo.ESCALA
		var py: int = p.y / Fijo.ESCALA
		if p.x < 0 or px >= terreno.ancho or py >= terreno.alto:
			p.activo = false
			_emitir({"tipo": "perdido", "x": px, "y": py})
			return
		if _toca_jugador(p) or terreno.es_solido(px, py):
			_explotar(p, px, py)
			return
	if p.ticks_vida > int(reglas["vuelo_maximo_ticks"]):
		p.activo = false
		_emitir({"tipo": "perdido", "x": p.x / Fijo.ESCALA, "y": p.y / Fijo.ESCALA})


func _toca_jugador(p: ProyectilSim) -> bool:
	for j in jugadores:
		if not j.vivo:
			continue
		if j.id == p.dueno and p.ticks_vida <= int(reglas["ticks_gracia_propio"]):
			continue
		var dx: int = (p.x - j.x) / Fijo.ESCALA
		var dy: int = (p.y - j.centro_y()) / Fijo.ESCALA
		var r: int = int(j.personaje["radio_cuerpo"])
		if dx * dx + dy * dy <= r * r:
			return true
	return false


func _explotar(p: ProyectilSim, px: int, py: int) -> void:
	p.activo = false
	terreno.excavar(px, py, p.radio_crater)
	_emitir({"tipo": "explosion", "x": px, "y": py, "radio": p.radio_crater,
			"especial": p.tipo == "especial"})
	for j in jugadores:
		if not j.vivo:
			continue
		var dx: int = j.x / Fijo.ESCALA - px
		var dy: int = j.centro_y() / Fijo.ESCALA - py
		var d: int = Fijo.raiz(dx * dx + dy * dy)
		var alcance: int = p.radio_dano + int(j.personaje["radio_cuerpo"])
		if d < alcance:
			# Daño lineal: máximo en el centro, 0 en el borde del alcance.
			var dano: int = p.dano * (alcance - d) / alcance
			if dano > 0:
				_danar(j, dano, "explosion")


func _danar(j: JugadorSim, cantidad: int, causa: String) -> void:
	j.vida = maxi(0, j.vida - cantidad)
	_emitir({"tipo": "dano", "jugador": j.id, "cantidad": cantidad, "causa": causa})
	if j.vida == 0 and j.vivo:
		j.vivo = false
		j.cayendo = false
		_emitir({"tipo": "muerte", "jugador": j.id, "causa": causa})


func _emitir(evento: Dictionary) -> void:
	_eventos.append(evento)


# --- Utilidades -----------------------------------------------------------------

## Hash del estado completo. Dos simulaciones con las mismas entradas dan el mismo
## hash en cada tick. El terreno entra como su lista de cráteres (su estado real).
func hash_estado() -> int:
	var h: int = Fijo.HASH_INICIAL
	for v in [semilla, tick, turno, activo, int(fase), ticks_restantes, viento,
			ticks_pausa, ganador, prng.estado]:
		h = Fijo.hash_mezclar(h, v)
	for j in jugadores:
		h = j.mezclar_hash(h)
	for p in proyectiles:
		h = p.mezclar_hash(h)
	for c in terreno.crateres:
		for v in c:
			h = Fijo.hash_mezclar(h, int(v))
	return h


func jugador_activo() -> JugadorSim:
	return jugadores[activo]


## Segundos que le quedan al turno (redondeado hacia arriba, para la UI).
func segundos_restantes() -> int:
	var tps: int = int(reglas["ticks_por_segundo"])
	return (ticks_restantes + tps - 1) / tps
