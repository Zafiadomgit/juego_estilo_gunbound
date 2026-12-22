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
##   "item": String          usa un potenciador de los que eligió (1 por turno)
##   "disparar": int         dispara con esa potencia (0..100)
##   "especial": bool        junto con "disparar", usa el disparo especial
##   "ulti": bool            junto con "disparar", usa la ulti (si la barra está llena)

enum Fase { APUNTAR, VUELO, ASENTANDO, FIN }

## Modo de un disparo: el normal, la habilidad especial (con enfriamiento) o la ulti
## (necesita la barra de ulti llena, que se carga al hacer y recibir daño).
const MODO_NORMAL := 0
const MODO_ESPECIAL := 1
const MODO_ULTI := 2

## Potenciadores (v0.7.3), en el orden fijo que usa el hash. Cada jugador elige 3
## antes de la partida (`personaje["potenciadores"]`) y tiene un uso de cada uno:
##   curacion  recupera vida al momento
##   doble     el próximo disparo sale dos veces
##   escudo    absorbe daño hasta tu siguiente turno
##   salto     tu próximo disparo te lleva a donde explote
##   espejo    devuelve el primer disparo rival que te alcance (hasta tu siguiente turno)
##   vampiro   tu próximo disparo te cura la mitad del daño que haga
##   calma     este turno no hay viento
const ITEMS: Array[String] = ["curacion", "doble", "escudo", "salto", "espejo", "vampiro", "calma"]
## Los que se llevan si no se eligió nada.
const ITEMS_POR_DEFECTO: Array[String] = ["curacion", "doble", "escudo"]
const POTENCIADORES_A_ELEGIR := 3

var reglas: Dictionary = {}
var mapa: Dictionary = {}
var terreno: Terreno
var prng: Prng
var semilla: int = 0
var jugadores: Array[JugadorSim] = []
var proyectiles: Array[ProyectilSim] = []
## Proyectiles nuevos de este tick (fragmentos de racimo), se suman al final del tick.
var _nuevos: Array[ProyectilSim] = []

var tick: int = 0
var turno: int = 0
var activo: int = 0
var fase: Fase = Fase.APUNTAR
var ticks_restantes: int = 0
var viento: int = 0
var ticks_pausa: int = 0
## Id del ganador, o -1 si es empate (todos caídos a la vez) o aún no terminó.
var ganador: int = -1
## Segundo disparo pendiente del ítem "doble": [id_jugador, potencia, modo] o [].
var disparo_repetido: Array = []

var _eventos: Array[Dictionary] = []

## --- Mundos que juegan contigo (v0.9.0) ---------------------------------------------
## Cada mapa puede traer en su JSON un bloque "mundo" con su mecánica propia. Todo es
## entero y determinista, así que la IA lo tiene en cuenta y el online no se desincroniza.
##   "cristal"  cristales flotantes que hacen rebotar los tiros; se agrietan y se
##              rompen tras varios golpes, y vuelven a crecer unos turnos después.
##   "pradera"  cada turno sopla una ráfaga en una franja de altura (dirección y
##              fuerza propias, además del viento normal).
##   "ceniza"   un mar de lava sube cada turno: quema a quien esté por debajo al
##              empezar su turno y hace estallar los tiros que caen en él.
var mundo: String = ""
var mundo_datos: Dictionary = {}
## Cristales: [x, y, radio, golpes_que_aguanta, turnos_para_volver] (en píxeles).
var cristales: Array = []
## Ráfaga del turno: franja [rafaga_y0, rafaga_y1] en píxeles y fuerza con signo.
var rafaga_y0: int = 0
var rafaga_y1: int = 0
var rafaga_fuerza: int = 0
## Altura de la superficie de lava en píxeles (crece hacia arriba al bajar el número).
var lava_y: int = 1 << 30
## Cristal que tocó el último `avanzar_proyectil` (o -1).
var _cristal_tocado: int = -1


## Crea una partida nueva. `personajes` tiene un Dictionary por jugador.
static func nueva(p_semilla: int, p_reglas: Dictionary, p_mapa: Dictionary,
		personajes: Array) -> Partida:
	var p := Partida.new()
	p.semilla = p_semilla
	p.reglas = p_reglas
	p.mapa = p_mapa
	p.prng = Prng.new(p_semilla)
	p.terreno = Terreno.generar(p_semilla, p_mapa)
	p._preparar_mundo()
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
		var iniciales: Dictionary = p_reglas.get("items_iniciales", {})
		var elegidos := potenciadores_validos(j.personaje.get("potenciadores", []))
		j.potenciadores = elegidos
		for clave in ITEMS:
			j.items[clave] = int(iniciales.get(clave, 1)) if clave in elegidos else 0
		var px: int = int(apariciones[i % apariciones.size()]) + p.prng.rango(-variacion, variacion)
		j.mirando = 1 if px < p.terreno.ancho / 2 else -1
		p._colocar_en_suelo(j, px)
		p.jugadores.append(j)
	p.activo = p.prng.rango(0, personajes.size() - 1)
	p._empezar_turno()
	return p


## Lee el bloque "mundo" del mapa (si no hay, el mapa no tiene mecánica propia).
## Mundos cambiantes: cada partida saca de su semilla una versión distinta del mundo
## (dónde y cuántos cristales, cuánto sopla la pradera, a qué ritmo sube la lava).
## Los rangos están en el JSON del mapa; los valores elegidos quedan en `mundo_datos`.
func _preparar_mundo() -> void:
	mundo_datos = (mapa.get("mundo", {}) as Dictionary).duplicate(true)
	mundo = str(mundo_datos.get("tipo", ""))
	var pv := Prng.new(semilla ^ 0x3D17A5C1)
	match mundo:
		"cristal":
			# Se eligen N huecos de la lista de candidatos, sin repetir, y en cada uno
			# una altura y un tamaño al azar: [x, y_min, y_max, radio_min, radio_max].
			var candidatos: Array = (mundo_datos.get("candidatos", []) as Array).duplicate()
			var n: int = pv.rango(int(mundo_datos["cantidad_min"]), int(mundo_datos["cantidad_max"]))
			while n > 0 and not candidatos.is_empty():
				var c: Array = candidatos.pop_at(pv.rango(0, candidatos.size() - 1))
				var cx: int = int(c[0]) + pv.rango(-30, 30)
				var cy: int = pv.rango(int(c[1]), int(c[2]))
				var r: int = pv.rango(int(c[3]), int(c[4]))
				cristales.append([cx, cy, r, int(mundo_datos["golpes"]), 0])
				n -= 1
			cristales.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		"pradera":
			mundo_datos["rafaga_max"] = pv.rango(int(mundo_datos["rafaga_max_min"]), int(mundo_datos["rafaga_max_max"]))
		"ceniza":
			mundo_datos["lava_desde_turno"] = pv.rango(int(mundo_datos["lava_desde_min"]), int(mundo_datos["lava_desde_max"]))
			mundo_datos["lava_subida"] = pv.rango(int(mundo_datos["lava_subida_min"]), int(mundo_datos["lava_subida_max"]))
			mundo_datos["lava_tope"] = pv.rango(int(mundo_datos["lava_tope_min"]), int(mundo_datos["lava_tope_max"]))
			lava_y = int(mundo_datos["lava_inicio"])


## Al empezar cada turno: ráfaga nueva, lava que sube y cristales que vuelven a crecer.
func _turno_mundo(j: JugadorSim) -> void:
	match mundo:
		"pradera":
			var alto_franja: int = int(mundo_datos["rafaga_alto"])
			rafaga_y0 = prng.rango(int(mundo_datos["rafaga_ymin"]), int(mundo_datos["rafaga_ymax"]) - alto_franja)
			rafaga_y1 = rafaga_y0 + alto_franja
			rafaga_fuerza = prng.rango(int(mundo_datos["rafaga_min"]), int(mundo_datos["rafaga_max"]))
			if prng.rango(0, 1) == 0:
				rafaga_fuerza = -rafaga_fuerza
			# Algunos turnos hay calma: sin ráfaga.
			if prng.rango(0, 99) < int(mundo_datos.get("calma_porcentaje", 0)):
				rafaga_fuerza = 0
			_emitir({"tipo": "rafaga", "y0": rafaga_y0, "y1": rafaga_y1, "fuerza": rafaga_fuerza})
		"ceniza":
			if turno >= int(mundo_datos["lava_desde_turno"]) and lava_y > int(mundo_datos["lava_tope"]):
				lava_y = maxi(int(mundo_datos["lava_tope"]), lava_y - int(mundo_datos["lava_subida"]))
				_emitir({"tipo": "lava_sube", "y": lava_y})
			if j.vivo and j.y / Fijo.ESCALA >= lava_y:
				_emitir({"tipo": "lava_quema", "jugador": j.id})
				_danar(j, int(mundo_datos["lava_dano"]), "lava")
		"cristal":
			for c in cristales:
				if int(c[3]) <= 0:
					c[4] = int(c[4]) - 1
					if int(c[4]) <= 0:
						c[3] = int(mundo_datos["golpes"])
						_emitir({"tipo": "cristal_crece", "x": int(c[0]), "y": int(c[1])})


## Rebote en un cristal: refleja la velocidad respecto a la normal del punto de
## choque (del centro del cristal hacia el proyectil) y pierde algo de fuerza. Solo
## toca el proyectil; quien llama decide si el cristal se agrieta.
func rebotar_cristal(p: ProyectilSim, indice: int) -> void:
	var c: Array = cristales[indice]
	var nx: int = p.x / Fijo.ESCALA - int(c[0])
	var ny: int = p.y / Fijo.ESCALA - int(c[1])
	if nx == 0 and ny == 0:
		ny = -1
	var n2: int = nx * nx + ny * ny
	var punto: int = p.vx * nx + p.vy * ny
	if punto < 0:
		p.vx -= 2 * punto * nx / n2
		p.vy -= 2 * punto * ny / n2
	var conserva: int = int(mundo_datos["rebote_mil"])
	p.vx = p.vx * conserva / 1000
	p.vy = p.vy * conserva / 1000
	p.rebotes_cristal += 1


## Lista limpia de potenciadores elegidos: solo nombres válidos, sin repetir y como
## mucho `POTENCIADORES_A_ELEGIR`. Si no queda ninguno, los de por defecto.
static func potenciadores_validos(lista: Variant) -> Array[String]:
	var res: Array[String] = []
	if lista is Array:
		for v in lista:
			var nombre := str(v)
			if nombre in ITEMS and not nombre in res and res.size() < POTENCIADORES_A_ELEGIR:
				res.append(nombre)
	if res.is_empty():
		res = ITEMS_POR_DEFECTO.duplicate()
	return res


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
	if entrada.has("item"):
		_usar_item(j, str(entrada["item"]))
	var dir: int = int(entrada.get("mover", 0))
	if dir != 0 and not j.cayendo:
		_mover(j, signi(dir))
	if entrada.has("disparar") and not j.cayendo:
		var modo: int = MODO_NORMAL
		if bool(entrada.get("ulti", false)) and ulti_lista(j):
			modo = MODO_ULTI
		elif bool(entrada.get("especial", false)) and j.enfriamiento_especial == 0:
			modo = MODO_ESPECIAL
		var potencia: int = Fijo.limitar(int(entrada["disparar"]), 0, 100)
		_disparar(j, potencia, modo)
		if j.doble_pendiente:
			j.doble_pendiente = false
			# La ulti no se duplica: el segundo tiro del ítem "doble" sale normal.
			disparo_repetido = [j.id, potencia, MODO_NORMAL if modo == MODO_ULTI else modo]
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
	# Los fragmentos de un racimo se suman al terminar el recorrido (no se puede
	# modificar la lista mientras se recorre).
	if not _nuevos.is_empty():
		proyectiles.append_array(_nuevos)
		_nuevos.clear()
		quedan = true
	if quedan:
		return
	proyectiles.clear()
	# Ítem "doble": cuando todo se resuelve, sale el segundo disparo igual.
	if not disparo_repetido.is_empty():
		var j := jugadores[int(disparo_repetido[0])]
		var potencia: int = int(disparo_repetido[1])
		var modo: int = int(disparo_repetido[2])
		disparo_repetido = []
		if j.vivo and not j.cayendo:
			_lanzar(j, potencia, modo)
			_emitir({"tipo": "disparo", "jugador": j.id, "potencia": potencia,
					"especial": modo == MODO_ESPECIAL, "ulti": modo == MODO_ULTI,
					"repetido": true})
			return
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
	disparo_repetido = []
	var maximo: int = int(reglas["viento_maximo"])
	viento = prng.rango(-maximo, maximo)
	ticks_restantes = int(reglas["segundos_por_turno"]) * int(reglas["ticks_por_segundo"])
	var j := jugadores[activo]
	j.combustible = j.combustible_max
	j.item_usado = false
	# El escudo y el espejo duran hasta el inicio del siguiente turno propio.
	j.escudo = 0
	j.espejo = false
	if j.enfriamiento_especial > 0:
		j.enfriamiento_especial -= 1
	_cargar_ulti(j, int(reglas["ulti_por_turno"]))
	_emitir({"tipo": "turno", "jugador": activo, "turno": turno, "viento": viento})
	_turno_mundo(j)


# --- Ítems -----------------------------------------------------------------------

func _usar_item(j: JugadorSim, item: String) -> void:
	if j.item_usado or int(j.items.get(item, 0)) <= 0:
		return
	match item:
		"curacion":
			var cura: int = j.vida_max * int(reglas["curacion_porcentaje"]) / 100
			j.vida = mini(j.vida_max, j.vida + cura)
		"doble":
			j.doble_pendiente = true
		"escudo":
			j.escudo = int(reglas["escudo_cantidad"])
		"salto":
			j.salto_pendiente = true
		"espejo":
			j.espejo = true
		"vampiro":
			j.vampiro_pendiente = true
		"calma":
			viento = 0
		_:
			return
	j.items[item] = int(j.items[item]) - 1
	j.item_usado = true
	_emitir({"tipo": "item", "jugador": j.id, "item": item})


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


## Gravedad para todos los jugadores: si no hay suelo bajo los pies, caen. También
## mueve a los que salieron despedidos por un empuje (velocidad horizontal).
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
			j.vx = 0
			j.y_inicio_caida = pie
		# Desplazamiento horizontal (empuje): se frena contra las paredes.
		if j.vx != 0:
			var nx: int = j.x + j.vx
			if terreno.es_solido(nx / Fijo.ESCALA, pie) or terreno.es_solido(nx / Fijo.ESCALA, pie - 10):
				j.vx = 0
			else:
				j.x = nx
				px = j.x / Fijo.ESCALA
		j.vy = mini(j.vy + int(reglas["gravedad_cuerpos"]), int(reglas["velocidad_caida_maxima"]))
		if j.vy < 0:
			# Subiendo (por un empuje): se para si toca techo.
			var arriba: int = (j.y + j.vy) / Fijo.ESCALA
			if terreno.es_solido(px, arriba - 2 * int(j.personaje["altura_centro"])):
				j.vy = 0
			else:
				j.y += j.vy
				j.y_inicio_caida = mini(j.y_inicio_caida, j.y / Fijo.ESCALA)
			continue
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
			j.vx = 0
			var altura: int = pie - j.y_inicio_caida
			var dano: int = maxi(0, altura - int(reglas["caida_umbral"])) * int(reglas["caida_dano_por_pixel"])
			_emitir({"tipo": "aterriza", "jugador": j.id, "altura": altura})
			if dano > 0:
				_danar(j, dano, "caida")
		else:
			j.y += j.vy
			if j.y / Fijo.ESCALA >= lava_y + 20:
				# Ceniza: cayó al mar de lava.
				j.vida = 0
				j.vivo = false
				j.cayendo = false
				_emitir({"tipo": "muerte", "jugador": j.id, "causa": "lava"})
			elif j.y / Fijo.ESCALA > terreno.alto + 40:
				# Cayó al vacío: queda eliminado.
				j.vida = 0
				j.vivo = false
				j.cayendo = false
				_emitir({"tipo": "muerte", "jugador": j.id, "causa": "vacio"})


# --- Disparo y proyectiles ------------------------------------------------------

func _disparar(j: JugadorSim, potencia: int, modo: int) -> void:
	j.ultima_potencia = potencia
	_lanzar(j, potencia, modo)
	if modo == MODO_ESPECIAL:
		j.enfriamiento_especial = int(j.personaje["especial"]["enfriamiento_turnos"]) + 1
	elif modo == MODO_ULTI:
		j.carga_ulti = 0
	_emitir({"tipo": "disparo", "jugador": j.id, "potencia": potencia,
			"especial": modo == MODO_ESPECIAL, "ulti": modo == MODO_ULTI})


## Datos del ataque de un modo: "disparo", "especial" o "ulti" del JSON del personaje.
static func datos_modo(j: JugadorSim, modo: int) -> Dictionary:
	match modo:
		MODO_ESPECIAL:
			return j.personaje["especial"]
		MODO_ULTI:
			return j.personaje["ulti"]
	return j.personaje["disparo"]


## ¿Tiene la barra de ulti llena?
func ulti_lista(j: JugadorSim) -> bool:
	return j.carga_ulti >= int(reglas["ulti_carga_max"])


## Suma carga a la barra de ulti (sin pasarse del máximo) y avisa al llenarse.
func _cargar_ulti(j: JugadorSim, cantidad: int) -> void:
	if cantidad <= 0 or not j.vivo:
		return
	var maximo: int = int(reglas["ulti_carga_max"])
	var antes: int = j.carga_ulti
	j.carga_ulti = mini(maximo, j.carga_ulti + cantidad)
	if antes < maximo and j.carga_ulti >= maximo:
		_emitir({"tipo": "ulti_lista", "jugador": j.id})


## Crea los proyectiles de un disparo (uno, o varios en abanico) y pasa a VUELO.
func _lanzar(j: JugadorSim, potencia: int, modo: int) -> void:
	var datos := datos_modo(j, modo)
	var cantidad: int = int(datos.get("cantidad", 1))
	var separacion: int = int(datos.get("separacion_angulo", 0))
	for k in cantidad:
		var desfase: int = (k - (cantidad - 1) / 2) * separacion if cantidad > 1 else 0
		var p := crear_proyectil(j, j.angulo + desfase, potencia, datos, modo)
		# Potenciadores que viajan con el disparo: el salto solo en el primero.
		p.lleva_dueno = j.salto_pendiente and k == 0
		p.vampiro = j.vampiro_pendiente
		proyectiles.append(p)
	j.salto_pendiente = false
	j.vampiro_pendiente = false
	fase = Fase.VUELO


## Crea un proyectil (también lo usa la IA para probar tiros sin disparar).
func crear_proyectil(j: JugadorSim, angulo: int, potencia: int, datos: Dictionary,
		modo: int) -> ProyectilSim:
	var p := ProyectilSim.new()
	var velocidad: int = potencia * int(reglas["velocidad_por_potencia"]) \
			* int(datos.get("velocidad_mil", 1000)) / 1000
	var cos_a: int = Fijo.coseno(angulo)
	var sin_a: int = Fijo.seno(angulo)
	# Sale de la boca del cañón (a 28 px del centro, en la dirección de tiro).
	p.x = j.x + j.mirando * 28 * cos_a * Fijo.ESCALA / Fijo.ESCALA_TRIG
	p.y = j.centro_y() - 28 * sin_a * Fijo.ESCALA / Fijo.ESCALA_TRIG
	p.vx = j.mirando * velocidad * cos_a / Fijo.ESCALA_TRIG
	p.vy = -velocidad * sin_a / Fijo.ESCALA_TRIG
	p.tipo = str(datos.get("tipo", "bala"))
	p.dano = int(datos.get("dano", 0))
	p.radio_crater = int(datos.get("radio_crater", 0))
	p.radio_dano = int(datos.get("radio_dano", 0))
	p.viento_mil = int(datos.get("viento_mil", 1000))
	p.empuje = int(datos.get("empuje", 0))
	p.perforacion = int(datos.get("perforacion_ticks", 0))
	p.radio_tunel = int(datos.get("radio_tunel", 0))
	p.muro_ancho = int(datos.get("muro_ancho", 0))
	p.muro_alto = int(datos.get("muro_alto", 0))
	p.rebotes = int(datos.get("rebotes", 0))
	p.rebote_mil = int(datos.get("rebote_mil", 600))
	p.fragmentos = int(datos.get("fragmentos", 0))
	p.fragmento_separacion = int(datos.get("fragmento_separacion", 0))
	p.fragmento_dano = int(datos.get("fragmento_dano", 0))
	p.fragmento_crater = int(datos.get("fragmento_crater", 0))
	p.fragmento_radio_dano = int(datos.get("fragmento_radio_dano", 0))
	p.dueno = j.id
	p.especial = modo == MODO_ESPECIAL
	p.ulti = modo == MODO_ULTI
	return p


## Rebote: vuelve a la posición de antes del tick e invierte la componente de la
## velocidad que choca contra el terreno, perdiendo fuerza. Solo toca el proyectil
## (no el terreno), así que la IA puede usarlo para probar tiros.
func rebotar(p: ProyectilSim, antes_x: int, antes_y: int) -> void:
	var ax: int = antes_x / Fijo.ESCALA
	var ay: int = antes_y / Fijo.ESCALA
	var choca_x: bool = terreno.es_solido((antes_x + p.vx) / Fijo.ESCALA, ay)
	var choca_y: bool = terreno.es_solido(ax, (antes_y + p.vy) / Fijo.ESCALA)
	if not choca_x and not choca_y:
		choca_x = true
		choca_y = true
	if choca_x:
		p.vx = -p.vx
	if choca_y:
		p.vy = -p.vy
	p.vx = p.vx * p.rebote_mil / 1000
	p.vy = p.vy * p.rebote_mil / 1000
	p.x = antes_x
	p.y = antes_y
	p.rebotes -= 1


## Racimo: ¿ya llegó a lo más alto del vuelo y toca abrirse? Necesita un vuelo
## mínimo (`racimo_ticks_minimos`): a quemarropa no se abre y todas las piezas no
## pueden caer juntas sobre el mismo rival.
func debe_abrirse(p: ProyectilSim) -> bool:
	return p.tipo == "racimo" and p.fragmentos > 0 and p.vy >= 0 \
			and p.ticks_vida >= int(reglas.get("racimo_ticks_minimos", 1))


## Crea los fragmentos de un racimo (balas en abanico horizontal).
func fragmentar(p: ProyectilSim) -> Array[ProyectilSim]:
	var lista: Array[ProyectilSim] = []
	for k in p.fragmentos:
		var f := ProyectilSim.new()
		f.x = p.x
		f.y = p.y
		f.vx = p.vx + (k - (p.fragmentos - 1) / 2) * p.fragmento_separacion
		f.vy = p.vy
		f.tipo = "bala"
		f.dano = p.fragmento_dano
		f.radio_crater = p.fragmento_crater
		f.radio_dano = p.fragmento_radio_dano
		f.viento_mil = p.viento_mil
		f.dueno = p.dueno
		f.vampiro = p.vampiro
		f.ticks_vida = p.ticks_vida
		f.especial = p.especial
		f.ulti = p.ulti
		lista.append(f)
	return lista


## Resultado de mover un proyectil un tick.
enum Choque { NADA, FUERA, TERRENO, JUGADOR, CRISTAL, LAVA }


## Mueve el proyectil un tick (viento, gravedad y subpasos) y dice si chocó.
## No modifica el terreno ni a los jugadores: la usan el disparo real y la IA.
## `paso_max` es el largo máximo de un subpaso en milipíxeles (1500 en el disparo
## real; la IA puede usar pasos más largos para probar tiros más rápido).
func avanzar_proyectil(p: ProyectilSim, atravesar_terreno: bool, paso_max: int = 1500) -> Choque:
	p.ticks_vida += 1
	p.vx += viento * int(reglas["aceleracion_por_viento"]) * p.viento_mil / 1000
	# Pradera: dentro de la franja de la ráfaga se suma su empuje.
	if rafaga_fuerza != 0:
		var fy: int = p.y / Fijo.ESCALA
		if fy >= rafaga_y0 and fy <= rafaga_y1:
			p.vx += rafaga_fuerza * int(reglas["aceleracion_por_viento"]) * p.viento_mil / 1000
	p.vy += int(reglas["gravedad"])
	var subpasos: int = maxi(Fijo.absoluto(p.vx), Fijo.absoluto(p.vy)) / paso_max + 1
	var dx: int = p.vx / subpasos
	var dy: int = p.vy / subpasos
	# Descarte rápido: solo se miran los jugadores que este tramo puede alcanzar.
	# (Es exacto: un jugador más lejos que el tramo + su radio no puede tocarse.)
	var cercanos: Array = []
	var tramo: int = (Fijo.absoluto(p.vx) + Fijo.absoluto(p.vy)) / Fijo.ESCALA + 2
	for j in jugadores:
		if not j.vivo:
			continue
		if j.id == p.dueno and p.ticks_vida <= int(reglas["ticks_gracia_propio"]):
			continue
		var r: int = int(j.personaje["radio_cuerpo"])
		var cy: int = j.centro_y()
		if Fijo.absoluto(p.x - j.x) / Fijo.ESCALA <= tramo + r and Fijo.absoluto(p.y - cy) / Fijo.ESCALA <= tramo + r:
			cercanos.append([j.x, cy, r * r])
	var mascara := terreno.mascara
	var ancho: int = terreno.ancho
	var alto: int = terreno.alto
	var max_cristal: int = int(mundo_datos.get("max_rebotes", 0))
	_cristal_tocado = -1
	for s in subpasos:
		p.x += dx
		p.y += dy
		var px: int = p.x / Fijo.ESCALA
		var py: int = p.y / Fijo.ESCALA
		if p.x < 0 or px >= ancho or py >= alto:
			return Choque.FUERA
		if py >= lava_y:
			return Choque.LAVA
		if p.rebotes_cristal < max_cristal:
			for i in cristales.size():
				var c: Array = cristales[i]
				if int(c[3]) <= 0:
					continue
				var cx: int = px - int(c[0])
				var cy2: int = py - int(c[1])
				if cx * cx + cy2 * cy2 <= int(c[2]) * int(c[2]):
					# Vuelve al subpaso anterior (fuera del cristal) para rebotar.
					p.x -= dx
					p.y -= dy
					_cristal_tocado = i
					return Choque.CRISTAL
		for c in cercanos:
			var ddx: int = (p.x - int(c[0])) / Fijo.ESCALA
			var ddy: int = (p.y - int(c[1])) / Fijo.ESCALA
			if ddx * ddx + ddy * ddy <= int(c[2]):
				return Choque.JUGADOR
		if not atravesar_terreno and py >= 0 and mascara[py * ancho + px] != Terreno.VACIO:
			return Choque.TERRENO
	if p.ticks_vida > int(reglas["vuelo_maximo_ticks"]):
		return Choque.FUERA
	return Choque.NADA


func _mover_proyectil(p: ProyectilSim) -> void:
	if debe_abrirse(p):
		p.activo = false
		_nuevos.append_array(fragmentar(p))
		_emitir({"tipo": "racimo", "x": p.x / Fijo.ESCALA, "y": p.y / Fijo.ESCALA})
		return
	_comprobar_espejo(p)
	var antes := Vector2i(p.x, p.y)
	var choque := avanzar_proyectil(p, p.perforando)
	var px: int = p.x / Fijo.ESCALA
	var py: int = p.y / Fijo.ESCALA
	match choque:
		Choque.FUERA:
			p.activo = false
			_emitir({"tipo": "perdido", "x": px, "y": py})
			return
		Choque.JUGADOR:
			_impacto(p, px, py)
			return
		Choque.CRISTAL:
			var i := _cristal_tocado
			rebotar_cristal(p, i)
			var c: Array = cristales[i]
			c[3] = int(c[3]) - 1
			var roto: bool = int(c[3]) <= 0
			if roto:
				c[4] = int(mundo_datos["turnos_regreso"])
			_emitir({"tipo": "cristal", "x": px, "y": py, "indice": i, "roto": roto})
			return
		Choque.LAVA:
			_emitir({"tipo": "lava_salpica", "x": px, "y": lava_y})
			_impacto(p, px, lava_y)
			return
		Choque.TERRENO:
			if p.tipo == "semilla" and p.perforacion > 0:
				# Empieza a excavar: sigue de largo dentro del terreno.
				p.perforando = true
				_emitir({"tipo": "excavando", "x": px, "y": py})
			elif p.tipo == "rebote" and p.rebotes > 0:
				rebotar(p, antes.x, antes.y)
				_emitir({"tipo": "rebote", "x": px, "y": py})
				return
			else:
				_impacto(p, px, py)
				return
	if p.perforando:
		# Túnel: excava en el punto medio y en el final del tramo de este tick.
		var medio := (antes + Vector2i(p.x, p.y)) / 2
		terreno.excavar(medio.x / Fijo.ESCALA, medio.y / Fijo.ESCALA, p.radio_tunel)
		terreno.excavar(px, py, p.radio_tunel)
		p.perforacion -= 1
		if p.perforacion <= 0:
			_impacto(p, px, py)


## El proyectil llega a su destino: cráter, muro o empuje, y daño.
func _impacto(p: ProyectilSim, px: int, py: int) -> void:
	p.activo = false
	if p.tipo == "racimo" and p.fragmentos > 0:
		# Chocó antes de abrirse: estalla entero, como dos fragmentos juntos.
		p.dano = p.fragmento_dano * 2
		p.radio_crater = p.fragmento_crater
		p.radio_dano = p.fragmento_radio_dano
	if p.tipo == "muro":
		_levantar_muro(px, py, p.muro_ancho, p.muro_alto)
	elif p.radio_crater > 0:
		terreno.excavar(px, py, p.radio_crater)
	_emitir({"tipo": "explosion", "x": px, "y": py, "radio": p.radio_crater,
			"especial": p.especial, "ulti": p.ulti, "proyectil": p.tipo})
	var hecho: int = 0
	for j in jugadores:
		if not j.vivo:
			continue
		var dx: int = j.x / Fijo.ESCALA - px
		var dy: int = j.centro_y() / Fijo.ESCALA - py
		var d: int = Fijo.raiz(dx * dx + dy * dy)
		var alcance: int = p.radio_dano + int(j.personaje["radio_cuerpo"])
		if d >= alcance:
			continue
		# Daño lineal: máximo en el centro, 0 en el borde del alcance.
		var dano: int = p.dano * (alcance - d) / alcance
		dano = dano * (1000 - j.blindaje()) / 1000
		if dano > 0:
			var antes_vida: int = j.vida
			_danar(j, dano, "explosion", p.dueno)
			if jugadores[p.dueno].equipo != j.equipo:
				hecho += antes_vida - j.vida
		if p.empuje > 0 and j.vivo:
			_empujar(j, dx if dx != 0 else signi(p.vx), p.empuje * (alcance - d) / alcance)
	# Vampiro: el dueño recupera la mitad del daño hecho a rivales.
	var dueno := jugadores[p.dueno]
	if p.vampiro and hecho > 0 and dueno.vivo:
		var cura: int = mini(hecho * int(reglas.get("vampiro_porcentaje", 50)) / 100, dueno.vida_max - dueno.vida)
		if cura > 0:
			dueno.vida += cura
			_emitir({"tipo": "vampiro", "jugador": dueno.id, "cantidad": cura})
	if p.tipo == "salto" or p.lleva_dueno:
		_teletransportar(dueno, px, py)


## Espejo: si un proyectil rival entra en el radio de un jugador con el espejo
## puesto, se da la vuelta (misma velocidad, sentido contrario) y pasa a ser suyo.
func _comprobar_espejo(p: ProyectilSim) -> void:
	var dueno := jugadores[p.dueno]
	for j in jugadores:
		if not j.vivo or not j.espejo or j.equipo == dueno.equipo:
			continue
		var r: int = int(j.personaje["radio_cuerpo"]) + int(reglas.get("espejo_radio", 46))
		var dx: int = (p.x - j.x) / Fijo.ESCALA
		var dy: int = (p.y - j.centro_y()) / Fijo.ESCALA
		if dx * dx + dy * dy > r * r:
			continue
		j.espejo = false
		p.vx = -p.vx
		p.vy = -Fijo.absoluto(p.vy)
		p.dueno = j.id
		p.ticks_vida = 0
		p.lleva_dueno = false
		p.vampiro = false
		_emitir({"tipo": "espejo", "jugador": j.id, "x": p.x / Fijo.ESCALA, "y": p.y / Fijo.ESCALA})
		return


## Destello: el dueño aparece en el punto de impacto, encima del terreno. Si queda
## en el aire, la gravedad lo baja (con daño de caída si es mucha altura).
func _teletransportar(j: JugadorSim, px: int, py: int) -> void:
	if not j.vivo:
		return
	var x: int = clampi(px, 1, terreno.ancho - 2)
	var pie: int = mini(py, terreno.alto - 1)
	# No aparece pegado a un rival: se queda a `destello_distancia_minima` px, del lado
	# por el que venía. Si en ese punto no hay suelo debajo, cae donde explotó.
	var minima: int = int(reglas.get("destello_distancia_minima", 0))
	for otro in jugadores:
		if not otro.vivo or otro.equipo == j.equipo:
			continue
		var ox: int = otro.x / Fijo.ESCALA
		if absi(x - ox) >= minima:
			continue
		var lado: int = signi(j.x / Fijo.ESCALA - ox)
		if lado == 0:
			lado = -j.mirando
		var nx: int = clampi(ox + lado * minima, 1, terreno.ancho - 2)
		var suelo: int = _suelo_bajo(nx, maxi(0, py - 150))
		if suelo >= 0:
			x = nx
			pie = suelo
	while pie > 0 and terreno.es_solido(x, pie):
		pie -= 1
	j.x = x * Fijo.ESCALA + Fijo.ESCALA / 2
	j.y = pie * Fijo.ESCALA
	j.vx = 0
	j.vy = 0
	j.cayendo = false
	_emitir({"tipo": "teletransporte", "jugador": j.id, "x": x, "y": pie})


## Primer píxel sólido bajando desde `desde` en la columna `x` (-1 si es el vacío).
func _suelo_bajo(x: int, desde: int) -> int:
	for y in range(desde, terreno.alto):
		if terreno.es_solido(x, y):
			return y
	return -1


## Lanza al jugador hacia `direccion` (signo) con la fuerza dada.
func _empujar(j: JugadorSim, direccion: int, fuerza: int) -> void:
	if fuerza <= 0:
		return
	j.vx = signi(direccion) * fuerza
	j.vy = -fuerza / 2
	if not j.cayendo:
		j.cayendo = true
		j.y_inicio_caida = j.y / Fijo.ESCALA
	_emitir({"tipo": "empuje", "jugador": j.id})


## Muro de raíces. Si algún jugador queda dentro, sube a la parte de arriba.
func _levantar_muro(px: int, py: int, ancho: int, alto: int) -> void:
	terreno.levantar_muro(px, py, ancho, alto)
	for j in jugadores:
		if not j.vivo:
			continue
		var jx: int = j.x / Fijo.ESCALA
		var pie: int = j.y / Fijo.ESCALA
		if terreno.es_solido(jx, pie):
			while pie > 0 and terreno.es_solido(jx, pie):
				pie -= 1
			j.y = pie * Fijo.ESCALA
			j.cayendo = false
			j.vy = 0
			j.vx = 0


## `autor`: id de quien hizo el daño (-1 si nadie, p. ej. una caída). Hacer daño a un
## rival y recibirlo cargan la barra de ulti.
func _danar(j: JugadorSim, cantidad: int, causa: String, autor: int = -1) -> void:
	var absorbido: int = 0
	if j.escudo > 0 and causa != "caida":
		absorbido = mini(j.escudo, cantidad)
		j.escudo -= absorbido
		cantidad -= absorbido
		_emitir({"tipo": "escudo", "jugador": j.id, "absorbido": absorbido})
	if cantidad <= 0:
		return
	j.vida = maxi(0, j.vida - cantidad)
	_emitir({"tipo": "dano", "jugador": j.id, "cantidad": cantidad, "causa": causa})
	_cargar_ulti(j, cantidad * int(reglas["ulti_por_dano_recibido_mil"]) / 1000)
	if autor >= 0 and autor != j.id and jugadores[autor].equipo != j.equipo:
		_cargar_ulti(jugadores[autor], cantidad * int(reglas["ulti_por_dano_hecho_mil"]) / 1000)
	if j.vida == 0 and j.vivo:
		j.vivo = false
		j.cayendo = false
		_emitir({"tipo": "muerte", "jugador": j.id, "causa": causa})


func _emitir(evento: Dictionary) -> void:
	_eventos.append(evento)


# --- Utilidades -----------------------------------------------------------------

## Hash del estado completo. Dos simulaciones con las mismas entradas dan el mismo
## hash en cada tick. El terreno entra como su lista de operaciones (su estado real).
func hash_estado() -> int:
	var h: int = Fijo.HASH_INICIAL
	for v in [semilla, tick, turno, activo, int(fase), ticks_restantes, viento,
			ticks_pausa, ganador, prng.estado]:
		h = Fijo.hash_mezclar(h, v)
	for v in disparo_repetido:
		h = Fijo.hash_mezclar(h, int(v))
	for j in jugadores:
		h = j.mezclar_hash(h)
	for p in proyectiles:
		h = p.mezclar_hash(h)
	for op in terreno.operaciones:
		for v in op:
			h = Fijo.hash_mezclar(h, int(v))
	# Mundos (v0.9.0): solo entra en el hash lo que cambia.
	for v in [rafaga_y0, rafaga_y1, rafaga_fuerza, mini(lava_y, 1 << 20)]:
		h = Fijo.hash_mezclar(h, v)
	for c in cristales:
		h = Fijo.hash_mezclar(Fijo.hash_mezclar(h, int(c[3])), int(c[4]))
	return h


func jugador_activo() -> JugadorSim:
	return jugadores[activo]


## Segundos que le quedan al turno (redondeado hacia arriba, para la UI).
func segundos_restantes() -> int:
	var tps: int = int(reglas["ticks_por_segundo"])
	return (ticks_restantes + tps - 1) / tps


## Prueba un tiro sin dispararlo: devuelve el punto (en píxeles) donde chocaría y si
## le dio a un jugador. La IA la usa para elegir ángulo y potencia.
## Con `paso_max` mayor que 1500 es más rápida y un poco menos exacta (±1-2 px).
func probar_tiro(j: JugadorSim, angulo: int, potencia: int, modo: int,
		paso_max: int = 1500) -> Dictionary:
	var p := crear_proyectil(j, angulo, potencia, datos_modo(j, modo), modo)
	while true:
		# Racimo: la IA sigue solo el fragmento central (sigue recto).
		if debe_abrirse(p):
			p.tipo = "bala"
		var ax: int = p.x
		var ay: int = p.y
		var choque := avanzar_proyectil(p, false, paso_max)
		if choque == Choque.NADA:
			continue
		if choque == Choque.TERRENO and p.tipo == "rebote" and p.rebotes > 0:
			rebotar(p, ax, ay)
			continue
		if choque == Choque.CRISTAL:
			rebotar_cristal(p, _cristal_tocado)
			continue
		return {"x": p.x / Fijo.ESCALA, "y": p.y / Fijo.ESCALA,
				"fuera": choque == Choque.FUERA, "jugador": choque == Choque.JUGADOR}
	return {}
