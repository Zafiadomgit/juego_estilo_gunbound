extends SceneTree
## Pruebas automáticas de la simulación (sin ventana).
##
## Uso, desde la carpeta `game/`:
##   godot --headless -s res://tests/ejecutar_pruebas.gd
## Para regenerar el vector de referencia (solo si se cambian las reglas a propósito):
##   godot --headless -s res://tests/ejecutar_pruebas.gd -- --generar-vectores
##
## Sale con código 0 si todo pasa y 1 si algo falla (lo usa la CI).

const RUTA_VECTOR := "res://tests/vectores/partida_01.json"

var _fallos: int = 0
var _pasadas: int = 0


func _init() -> void:
	var generar := "--generar-vectores" in OS.get_cmdline_user_args()
	_probar("PRNG: secuencia fija", _prueba_prng)
	_probar("Trigonometría entera", _prueba_trig)
	_probar("Raíz entera", _prueba_raiz)
	_probar("Terreno: misma semilla, mismo mapa", _prueba_terreno_semilla)
	_probar("Terreno: semilla + cráteres reconstruye la máscara", _prueba_terreno_reconstruir)
	_probar("Disparo al suelo abre un cráter", _prueba_crater)
	_probar("Impacto directo hace daño", _prueba_impacto)
	_probar("Daño por caída", _prueba_caida)
	_probar("Caer al vacío elimina", _prueba_vacio)
	_probar("Tiempo agotado pasa el turno", _prueba_tiempo)
	_probar("Combustible limita el movimiento", _prueba_combustible)
	_probar("Especial: 3 proyectiles y enfriamiento", _prueba_especial)
	_probar("Los tres mapas se generan con suelo en las apariciones", _prueba_mapas)
	_probar("Ítem curación: cura y se gasta", _prueba_curacion)
	_probar("Ítem escudo: absorbe daño", _prueba_escudo)
	_probar("Ítem doble: el disparo sale dos veces", _prueba_doble)
	_probar("Solo un ítem por turno", _prueba_un_item)
	_probar("Blindaje de Raíz reduce el daño", _prueba_blindaje)
	_probar("Semilla de Raíz excava un túnel", _prueba_tunel)
	_probar("Muro de Raíz levanta terreno y se reconstruye", _prueba_muro)
	_probar("Ráfaga de Cirro empuja al rival", _prueba_rafaga)
	_probar("El viento afecta más al dardo de Cirro", _prueba_viento_cirro)
	_probar("Chispa de Lumen rebota dos veces y explota", _prueba_rebote)
	_probar("La IA predice bien el rebote", _prueba_rebote_ia)
	_probar("Destello de Lumen lo teletransporta", _prueba_salto)
	_probar("Racimo de Coral se abre en 5 esporas", _prueba_racimo)
	_probar("Los cinco personajes tienen dibujo y datos completos", _prueba_personajes)
	_probar("Destello: Lumen no aparece pegado al rival", _prueba_salto_distancia)
	_probar("Racimo a quemarropa no se abre: estalla entero", _prueba_racimo_cerca)
	_probar("Ulti: se carga con daño, se usa una vez y vacía la barra", _prueba_ulti)
	_probar("El vuelo va más lento con la misma trayectoria", _prueba_vuelo_lento)
	_probar("IA difícil acierta sin viento", _prueba_ia_acierta)
	_probar("Repetición: mismas entradas, mismo estado", _prueba_repeticion)
	_probar("Online: dos móviles con red lenta acaban en el mismo estado", _prueba_lockstep)
	_probar("Partidas completas con bots al azar terminan", _prueba_partidas_completas)
	_probar("Partidas IA contra IA terminan (3 niveles)", _prueba_ia_contra_ia)
	if generar:
		_generar_vector()
	_probar("Vector de referencia (para la versión en TypeScript)", _prueba_vector)
	_probar("Aspectos: cada campeón tiene skins con todas sus texturas", _prueba_aspectos)
	_probar("Arte pintado: fondos, rocas, decorado, iconos y HUD cargan", _prueba_arte_pintado)
	_probar("Remate de ulti: cada campeón deja su final sobre el rival", _prueba_remate_ulti)
	_probar("Cinemáticas: vídeos y ajuste siempre / 1ª vez / nunca", _prueba_cinematicas)
	_probar("Pase: XP por modo, niveles, tope y reclamar", _prueba_pase)
	_probar("Clasificatoria: puntos Elo, colocación y ligas", _prueba_clasificatoria)
	_probar("Online: un paquete perdido se puede volver a pedir", _prueba_reenvio)
	_probar("Potenciadores: elegir 3, calma, espejo, vampiro y salto", _prueba_potenciadores)
	_probar("Tienda: comprar con chispas, equipar y premios del pase", _prueba_tienda)
	_probar("Retos: 3 diarios y 5 semanales, progreso, XP y cambio de día", _prueba_retos)
	_probar("Mundos: cristales que rebotan, ráfaga de Pradera y lava de Ceniza", _prueba_mundos)
	_probar("Mundos cambiantes: cada semilla da otro mundo, y la misma semilla el mismo", _prueba_mundos_cambiantes)
	_probar("Audio: todos los efectos y la música de mapas, menú y final cargan", _prueba_audio)
	print("\n%d pruebas pasadas, %d fallidas" % [_pasadas, _fallos])
	quit(1 if _fallos > 0 else 0)


func _probar(nombre: String, prueba: Callable) -> void:
	var error: String = prueba.call()
	if error == "":
		_pasadas += 1
		print("  ok  ", nombre)
	else:
		_fallos += 1
		print("  FALLO  ", nombre, ": ", error)


# --- Utilidades -------------------------------------------------------------------

## Partida con el terreno plano y controlado, para pruebas de reglas concretas.
func _partida_plana(alto_suelo: int = 800, ids: Array = ["brasa", "brasa"]) -> Partida:
	var p := Datos.partida(1234, "pradera_flotante", ids)
	p.terreno.mascara.fill(Terreno.VACIO)
	for y in range(alto_suelo, p.terreno.alto):
		for x in range(100, p.terreno.ancho - 100):
			p.terreno.mascara[y * p.terreno.ancho + x] = Terreno.SOLIDO
	for j in p.jugadores:
		j.y = (alto_suelo - 1) * Fijo.ESCALA
		j.cayendo = false
	return p


## Avanza hasta que la partida vuelva a la fase de apuntar (o termine).
func _hasta_apuntar(p: Partida, maximo: int = 3000) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	for i in maximo:
		eventos.append_array(p.paso({}))
		if p.fase == Partida.Fase.APUNTAR or p.fase == Partida.Fase.FIN:
			break
	return eventos


func _hay_evento(eventos: Array[Dictionary], tipo: String) -> bool:
	for e in eventos:
		if e["tipo"] == tipo:
			return true
	return false


## Entradas de una partida "guionizada" que usan las pruebas de repetición.
func _guion() -> Array:
	return [
		[1, {"mover": 1}], [2, {"mover": 1}], [3, {"mover": 1}], [40, {"angulo": 52}],
		[55, {"item": "escudo"}], [60, {"disparar": 71}],
		[400, {"mover": -1}], [401, {"mover": -1}], [420, {"angulo": 38}],
		[430, {"disparar": 64, "especial": true}],
		[900, {"angulo": 60}], [902, {"item": "doble"}], [905, {"disparar": 88}],
	]


## Ejecuta el guion y devuelve la lista de hashes por tick.
func _ejecutar_guion(semilla: int, ticks: int) -> PackedInt64Array:
	var p := Datos.partida_hito1(semilla)
	var entradas: Dictionary = {}
	for e in _guion():
		entradas[e[0]] = e[1]
	var hashes := PackedInt64Array()
	for t in range(1, ticks + 1):
		p.paso(entradas.get(t, {}))
		hashes.append(p.hash_estado())
	return hashes


# --- Pruebas ------------------------------------------------------------------------

func _prueba_prng() -> String:
	var a := Prng.new(42)
	var b := Prng.new(42)
	for i in 1000:
		if a.siguiente() != b.siguiente():
			return "dos PRNG con la misma semilla divergen"
	# Valores conocidos de xorshift32 con semilla 1 (comprobables a mano).
	var c := Prng.new(1)
	var esperados := [270369, 67634689, 2647435461]
	for v in esperados:
		var obtenido := c.siguiente()
		if obtenido != v:
			return "esperado %d, obtenido %d" % [v, obtenido]
	var d := Prng.new(7)
	for i in 1000:
		var r := d.rango(-10, 10)
		if r < -10 or r > 10:
			return "rango fuera de límites: %d" % r
	return ""


func _prueba_trig() -> String:
	if Fijo.seno(30) != 5000 or Fijo.seno(90) != 10000 or Fijo.seno(0) != 0:
		return "seno básico incorrecto"
	if Fijo.coseno(60) != 5000 or Fijo.coseno(0) != 10000:
		return "coseno básico incorrecto"
	if Fijo.seno(210) != -5000 or Fijo.seno(-30) != -5000 or Fijo.seno(390) != 5000:
		return "seno fuera del primer cuadrante incorrecto"
	return ""


func _prueba_raiz() -> String:
	for n in [0, 1, 2, 3, 4, 15, 16, 17, 99, 100, 101, 999999, 1000000]:
		var r := Fijo.raiz(n)
		if r * r > n or (r + 1) * (r + 1) <= n:
			return "raiz(%d) = %d" % [n, r]
	return ""


func _prueba_terreno_semilla() -> String:
	var mapa := Datos.mapa("pradera_flotante")
	var a := Terreno.generar(99, mapa)
	var b := Terreno.generar(99, mapa)
	var c := Terreno.generar(100, mapa)
	if a.mascara != b.mascara:
		return "misma semilla, máscaras distintas"
	if a.mascara == c.mascara:
		return "semillas distintas dan el mismo mapa"
	if a.primer_solido_bajo(460, 0) < 0 or a.primer_solido_bajo(1940, 0) < 0:
		return "no hay suelo en las zonas de aparición"
	return ""


func _prueba_terreno_reconstruir() -> String:
	var mapa := Datos.mapa("pradera_flotante")
	var a := Terreno.generar(5, mapa)
	a.excavar(500, 560, 46)
	a.excavar(520, 600, 30)
	a.excavar(1900, 640, 60)
	var b := Terreno.reconstruir(5, mapa, a.operaciones)
	if a.mascara != b.mascara:
		return "la reconstrucción no coincide"
	if a.es_solido(500, 560):
		return "el centro del cráter sigue sólido"
	return ""


func _prueba_crater() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	p.paso({"angulo": 45})
	p.paso({"disparar": 40})
	var eventos := _hasta_apuntar(p)
	if not _hay_evento(eventos, "explosion"):
		return "no hubo explosión"
	if p.terreno.operaciones.size() != 1:
		return "se esperaba 1 cráter y hay %d" % p.terreno.operaciones.size()
	if j.ultima_potencia != 40:
		return "no se guardó la última potencia"
	return ""


func _prueba_impacto() -> String:
	var p := _partida_plana()
	var a := p.jugador_activo()
	var b := p.jugadores[1 - a.id]
	# Pone al rival justo donde cae un tiro a 45° y potencia 30 desde a.
	b.x = a.x + a.mirando * 220 * Fijo.ESCALA
	b.y = a.y
	p.paso({"angulo": 45})
	p.paso({"disparar": 30})
	var eventos := _hasta_apuntar(p)
	var danado := false
	for e in eventos:
		if e["tipo"] == "dano" and e["jugador"] == b.id:
			danado = true
	if not danado:
		return "el rival no recibió daño (cráteres: %s)" % str(p.terreno.operaciones)
	return ""


func _prueba_caida() -> String:
	var p := _partida_plana(800)
	var j := p.jugadores[0]
	j.y = 600 * Fijo.ESCALA  # 200 px por encima del suelo.
	var vida_antes := j.vida
	for i in 200:
		p.paso({})
	var esperado: int = (200 - 1 - int(p.reglas["caida_umbral"])) * int(p.reglas["caida_dano_por_pixel"])
	if j.cayendo:
		return "sigue cayendo"
	if vida_antes - j.vida != esperado:
		return "daño por caída %d, esperado %d" % [vida_antes - j.vida, esperado]
	return ""


func _prueba_vacio() -> String:
	var p := _partida_plana()
	var j := p.jugadores[0]
	j.x = 50 * Fijo.ESCALA  # Columna sin suelo.
	var eventos: Array[Dictionary] = []
	for i in 400:
		eventos.append_array(p.paso({}))
	if j.vivo:
		return "sigue vivo tras caer al vacío"
	if not _hay_evento(eventos, "muerte"):
		return "no hubo evento de muerte"
	var eventos_fin := _hasta_apuntar(p)
	if p.fase != Partida.Fase.FIN or p.ganador != 1:
		return "la partida no terminó con victoria del jugador 1 (%s)" % str(eventos_fin)
	return ""


func _prueba_tiempo() -> String:
	var p := _partida_plana()
	var primero := p.activo
	var ticks: int = int(p.reglas["segundos_por_turno"]) * int(p.reglas["ticks_por_segundo"])
	var eventos: Array[Dictionary] = []
	for i in ticks:
		eventos.append_array(p.paso({}))
	if not _hay_evento(eventos, "tiempo_agotado"):
		return "no se agotó el tiempo"
	_hasta_apuntar(p)
	if p.activo == primero:
		return "no cambió el turno"
	return ""


func _prueba_combustible() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	var x0 := j.x
	for i in 2000:
		p.paso({"mover": j.mirando})
		if p.fase != Partida.Fase.APUNTAR:
			break
	if j.combustible != 0:
		return "el combustible no se agotó (%d)" % j.combustible
	var recorrido := Fijo.absoluto(j.x - x0) / Fijo.ESCALA
	# Con 100 de combustible y costo 1 por píxel en llano, recorre ~100 px.
	if recorrido < 90 or recorrido > 110:
		return "recorrido inesperado: %d px" % recorrido
	return ""


func _prueba_especial() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	p.paso({"angulo": 60})
	p.paso({"disparar": 50, "especial": true})
	if p.proyectiles.size() != 3:
		return "se esperaban 3 proyectiles y hay %d" % p.proyectiles.size()
	_hasta_apuntar(p)
	if j.enfriamiento_especial == 0:
		return "el especial no entró en enfriamiento"
	# En su siguiente turno el especial no se puede usar: dispara normal.
	p.paso({})
	_hasta_apuntar(p)  # termina el turno del rival por tiempo
	var ticks: int = int(p.reglas["segundos_por_turno"]) * int(p.reglas["ticks_por_segundo"])
	for i in ticks + 300:
		p.paso({})
		if p.activo == j.id and p.fase == Partida.Fase.APUNTAR:
			break
	if p.activo != j.id:
		return "no volvió el turno al jugador"
	p.paso({"disparar": 50, "especial": true})
	if p.proyectiles.size() != 1:
		return "con enfriamiento debería salir 1 proyectil y salen %d" % p.proyectiles.size()
	return ""


## Dos "móviles" con su propia Partida y su Lockstep, conectados por un canal falso
## que entrega cada mensaje con un retraso al azar (0-20 ticks). Cada uno solo pone
## entradas (de un bot) en su turno. Al final los dos estados deben ser idénticos.
func _prueba_lockstep() -> String:
	var semilla := 4242
	var moviles: Array = []
	for local in 2:
		moviles.append({
			"p": Datos.partida(semilla, "canon_ceniza", ["lumen", "coral"]),
			"l": Lockstep.new(local),
			"bot": Prng.new(77 + local),
		})
	var red := Prng.new(99)
	var en_vuelo: Array = []  # [tick_entrega, destino, evento, datos]
	var reloj := 0
	var esperas := 0
	while reloj < 60 * 60 * 40:
		reloj += 1
		# Entrega de mensajes.
		var quedan: Array = []
		for m in en_vuelo:
			if int(m[0]) <= reloj:
				var l: Lockstep = moviles[int(m[1])]["l"]
				if m[2] == "entradas":
					l.recibir_paquete(JSON.parse_string(JSON.stringify(m[3])))
				else:
					l.recibir_control(JSON.parse_string(JSON.stringify(m[3])))
			else:
				quedan.append(m)
		en_vuelo = quedan
		var terminados := 0
		for k in 2:
			var m: Dictionary = moviles[k]
			var p: Partida = m["p"]
			var l: Lockstep = m["l"]
			if p.fase == Partida.Fase.FIN:
				terminados += 1
				continue
			if not l.puede_avanzar(p):
				esperas += 1
				continue
			var era_local := l.turno_local(p)
			var e := {}
			if era_local:
				var bot: Prng = m["bot"]
				if bot.rango(0, 89) == 0:
					e = {"disparar": bot.rango(35, 95), "angulo": bot.rango(20, 70),
							"especial": bot.rango(0, 3) == 0, "ulti": true}
				elif bot.rango(0, 9) == 0:
					e = {"mover": bot.rango(-1, 1)}
			elif p.fase == Partida.Fase.APUNTAR:
				e = l.entrada_rival(p)
			var eventos := p.paso(e)
			if era_local:
				var paquete := l.registrar_local(p.tick, e, l.turno_local(p))
				if not paquete.is_empty():
					en_vuelo.append([reloj + red.rango(0, 20), 1 - k, "entradas", paquete])
			for ev in eventos:
				if ev["tipo"] == "turno":
					en_vuelo.append([reloj + red.rango(0, 20), 1 - k, "control",
							l.control_local(int(ev["turno"]), p.hash_estado())])
		if terminados == 2:
			break
	var a: Partida = moviles[0]["p"]
	var b: Partida = moviles[1]["p"]
	if a.fase != Partida.Fase.FIN or b.fase != Partida.Fase.FIN:
		return "la partida no terminó (turnos %d/%d, tick %d/%d, fase %d/%d, activo %d/%d, conf %d/%d)" % [a.turno, b.turno,
				a.tick, b.tick, a.fase, b.fase, a.activo, b.activo, moviles[0]["l"].confirmado_rival, moviles[1]["l"].confirmado_rival]
	if a.hash_estado() != b.hash_estado() or a.tick != b.tick:
		return "estados distintos: tick %d/%d" % [a.tick, b.tick]
	if moviles[0]["l"].desincronizado or moviles[1]["l"].desincronizado:
		return "el control de hash marcó desincronización"
	if esperas == 0:
		return "nunca hubo que esperar a la red (la prueba no prueba nada)"
	return ""


func _prueba_repeticion() -> String:
	var a := _ejecutar_guion(777, 1500)
	var b := _ejecutar_guion(777, 1500)
	if a != b:
		for i in a.size():
			if a[i] != b[i]:
				return "divergen en el tick %d" % (i + 1)
	var c := _ejecutar_guion(778, 1500)
	if a[a.size() - 1] == c[c.size() - 1]:
		return "semillas distintas dan el mismo estado final"
	return ""


## Bots al azar (con PRNG propio) juegan partidas enteras: no debe haber errores y
## todas deben terminar.
func _prueba_partidas_completas() -> String:
	for semilla in [1, 2, 3]:
		var p := Datos.partida(semilla, Datos.MAPAS[semilla - 1],
				[Datos.PERSONAJES[semilla - 1], Datos.PERSONAJES[semilla % 3]])
		var bot := Prng.new(semilla * 31)
		var terminada := false
		for t in 60 * 60 * 45:  # v0.9.0: con cristales, los bots al azar tardan más
			var entrada := {}
			if p.fase == Partida.Fase.APUNTAR:
				var r := bot.rango(0, 99)
				if r < 3:
					entrada = {"disparar": bot.rango(35, 95), "especial": bot.rango(0, 3) == 0,
							"angulo": bot.rango(20, 75)}
				elif r < 5:
					entrada = {"item": Partida.ITEMS[bot.rango(0, 2)]}
				elif r < 30:
					entrada = {"mover": bot.rango(-1, 1)}
			p.paso(entrada)
			if p.fase == Partida.Fase.FIN:
				terminada = true
				break
		if not terminada:
			return "la partida con semilla %d no terminó (turno %d)" % [semilla, p.turno]
	return ""


func _prueba_mapas() -> String:
	for id in Datos.MAPAS:
		var mapa := Datos.mapa(id)
		if mapa.is_empty():
			return "no se pudo leer el mapa %s" % id
		var t := Terreno.generar(42, mapa)
		for x in mapa["aparicion_x"]:
			if t.primer_solido_bajo(int(x), 0) < 0:
				return "%s: sin suelo en x=%d" % [id, int(x)]
		var p := Datos.partida(42, id, ["cirro", "raiz"])
		for j in p.jugadores:
			if j.cayendo or not j.vivo:
				return "%s: el jugador %d no aparece apoyado" % [id, j.id]
	return ""


func _prueba_curacion() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	j.vida = 400
	p.paso({"item": "curacion"})
	var esperado: int = 400 + j.vida_max * int(p.reglas["curacion_porcentaje"]) / 100
	if j.vida != esperado:
		return "vida %d, esperada %d" % [j.vida, esperado]
	if int(j.items["curacion"]) != 0:
		return "el ítem no se gastó"
	return ""


func _prueba_escudo() -> String:
	var p := _partida_plana()
	var a := p.jugador_activo()
	var b := p.jugadores[1 - a.id]
	b.escudo = int(p.reglas["escudo_cantidad"])
	b.x = a.x + a.mirando * 220 * Fijo.ESCALA
	b.y = a.y
	p.paso({"angulo": 45})
	p.paso({"disparar": 30})
	var eventos := _hasta_apuntar(p)
	if not _hay_evento(eventos, "escudo"):
		return "el escudo no absorbió nada"
	var dano_total := 0
	for e in eventos:
		if e["tipo"] == "dano" and e["jugador"] == b.id:
			dano_total += int(e["cantidad"])
	if b.vida_max - b.vida != dano_total:
		return "cuentas de vida incoherentes"
	if dano_total >= 300:
		return "el escudo no redujo el daño (%d)" % dano_total
	return ""


## Disparo de prueba de `a` contra `b` puesto a 220 px (el tiro del escudo).
func _tiro_a_rival(p: Partida, a: JugadorSim, b: JugadorSim) -> Array[Dictionary]:
	b.x = a.x + a.mirando * 220 * Fijo.ESCALA
	b.y = a.y
	p.viento = 0
	p.paso({"angulo": 45})
	p.paso({"disparar": 30})
	return _hasta_apuntar(p)


func _prueba_potenciadores() -> String:
	# Elección: solo los elegidos tienen usos; nombres raros o repetidos se ignoran.
	var q := Datos.partida(7, "pradera_flotante", ["brasa", "cirro"],
			[["salto", "espejo", "salto", "nada", "calma"], []])
	var j0 := q.jugadores[0]
	if j0.potenciadores != ["salto", "espejo", "calma"] or int(j0.items["salto"]) != 1 or int(j0.items["curacion"]) != 0:
		return "la elección no se respetó: %s %s" % [j0.potenciadores, j0.items]
	if q.jugadores[1].potenciadores != Partida.ITEMS_POR_DEFECTO:
		return "sin elección no se dieron los de por defecto"
	# Calma: viento a cero.
	var p := _partida_plana()
	var a := p.jugador_activo()
	var b := p.jugadores[1 - a.id]
	a.items["calma"] = 1
	p.viento = 7
	p.paso({"item": "calma"})
	if p.viento != 0:
		return "la calma no quitó el viento"
	# Espejo: el disparo vuelve y el del espejo no recibe daño.
	p = _partida_plana()
	a = p.jugador_activo()
	b = p.jugadores[1 - a.id]
	b.espejo = true
	var eventos := _tiro_a_rival(p, a, b)
	if not _hay_evento(eventos, "espejo"):
		return "el espejo no devolvió el disparo"
	if b.vida != b.vida_max:
		return "el del espejo recibió daño"
	# Vampiro: el que dispara recupera vida al dar.
	p = _partida_plana()
	a = p.jugador_activo()
	b = p.jugadores[1 - a.id]
	a.vida = a.vida_max - 300
	a.items["vampiro"] = 1
	p.paso({"item": "vampiro"})
	eventos = _tiro_a_rival(p, a, b)
	if not _hay_evento(eventos, "vampiro") or a.vida <= a.vida_max - 300:
		return "el vampiro no curó (vida %d)" % a.vida
	# Salto: el que dispara aparece donde explota.
	p = _partida_plana()
	a = p.jugador_activo()
	b = p.jugadores[1 - a.id]
	var x0 := a.x
	a.items["salto"] = 1
	p.paso({"item": "salto"})
	eventos = _tiro_a_rival(p, a, b)
	if not _hay_evento(eventos, "teletransporte") or a.x == x0:
		return "el salto no movió al que disparó"
	return ""


func _prueba_doble() -> String:
	var p := _partida_plana()
	p.paso({"item": "doble"})
	p.paso({"angulo": 50})
	p.paso({"disparar": 35})
	var eventos := _hasta_apuntar(p)
	var disparos := 0
	var explosiones := 0
	for e in eventos:
		if e["tipo"] == "disparo":
			disparos += 1
		if e["tipo"] == "explosion":
			explosiones += 1
	# El primer disparo ocurrió fuera de `eventos`; aquí cuenta solo el repetido.
	if disparos != 1 or explosiones != 2:
		return "disparos repetidos %d, explosiones %d" % [disparos, explosiones]
	return ""


func _prueba_un_item() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	j.vida = 300
	p.paso({"item": "curacion"})
	p.paso({"item": "escudo"})
	if j.escudo != 0 or int(j.items["escudo"]) != 1:
		return "se pudo usar un segundo ítem en el mismo turno"
	return ""


## Daño que recibe `id_victima` de un tiro directo de Brasa a 220 px.
func _dano_recibido(ids: Array) -> int:
	var p := _partida_plana(800, ids)
	p.activo = 0
	var a := p.jugadores[0]
	var b := p.jugadores[1]
	a.mirando = 1
	b.x = a.x + 220 * Fijo.ESCALA
	b.y = a.y
	p.paso({"angulo": 45})
	p.paso({"disparar": 30})
	_hasta_apuntar(p)
	return b.vida_max - b.vida


func _prueba_blindaje() -> String:
	var contra_brasa := _dano_recibido(["brasa", "brasa"])
	var contra_raiz := _dano_recibido(["brasa", "raiz"])
	if contra_brasa <= 0:
		return "el tiro de referencia no hizo daño"
	if contra_raiz >= contra_brasa:
		return "Raíz recibió %d y Brasa %d" % [contra_raiz, contra_brasa]
	return ""


func _prueba_tunel() -> String:
	var p := _partida_plana(800, ["raiz", "brasa"])
	p.activo = 0
	var j := p.jugadores[0]
	j.mirando = 1
	p.paso({"angulo": 60})
	p.paso({"disparar": 45})
	var eventos := _hasta_apuntar(p)
	if not _hay_evento(eventos, "excavando"):
		return "la semilla no empezó a excavar"
	# Un túnel deja varias operaciones de cráter pequeñas más la explosión final.
	if p.terreno.operaciones.size() < 10:
		return "solo hay %d operaciones" % p.terreno.operaciones.size()
	var b := Terreno.reconstruir(p.semilla, p.mapa, p.terreno.operaciones)
	if b.mascara == p.terreno.mascara:
		return "la reconstrucción no debería coincidir con el terreno plano de la prueba"
	return ""


func _prueba_muro() -> String:
	var p := _partida_plana(800, ["raiz", "brasa"])
	p.activo = 0
	var j := p.jugadores[0]
	j.mirando = 1
	p.paso({"angulo": 50})
	p.paso({"disparar": 40, "especial": true})
	var eventos := _hasta_apuntar(p)
	var muro: Dictionary = {}
	for e in eventos:
		if e["tipo"] == "explosion":
			muro = e
	if muro.is_empty():
		return "el especial no llegó a nada"
	var x: int = int(muro["x"])
	var y: int = int(muro["y"])
	if not p.terreno.es_solido(x, y - 60):
		return "no hay muro 60 px por encima del impacto"
	var op: Array = p.terreno.operaciones[p.terreno.operaciones.size() - 1]
	if int(op[0]) != Terreno.OP_MURO:
		return "la última operación no es un muro"
	return ""


func _prueba_rafaga() -> String:
	var p := _partida_plana(800, ["cirro", "brasa"])
	p.activo = 0
	p.viento = 0
	var a := p.jugadores[0]
	var b := p.jugadores[1]
	a.mirando = 1
	b.x = a.x + 220 * Fijo.ESCALA
	b.y = a.y
	var x_antes := b.x
	p.paso({"angulo": 45})
	p.paso({"disparar": 30, "especial": true})
	var eventos := _hasta_apuntar(p)
	if not _hay_evento(eventos, "empuje"):
		return "no hubo empuje"
	if b.x == x_antes:
		return "el rival no se movió"
	return ""


func _prueba_viento_cirro() -> String:
	var desvio := {}
	for id in ["brasa", "cirro"]:
		var p := _partida_plana(800, [id, id])
		var j := p.jugadores[0]
		j.mirando = 1
		p.viento = 0
		var sin_viento := p.probar_tiro(j, 60, 60, Partida.MODO_NORMAL)
		p.viento = 8
		var con_viento := p.probar_tiro(j, 60, 60, Partida.MODO_NORMAL)
		desvio[id] = int(con_viento["x"]) - int(sin_viento["x"])
	if desvio["cirro"] <= desvio["brasa"] or desvio["brasa"] <= 0:
		return "desvíos: %s" % str(desvio)
	return ""


func _prueba_rebote() -> String:
	var p := _partida_plana(800, ["lumen", "brasa"])
	p.activo = 0
	p.viento = 0
	p.jugadores[0].mirando = 1
	p.jugadores[1].x = p.terreno.ancho * Fijo.ESCALA - 150 * Fijo.ESCALA
	p.paso({"angulo": 50})
	p.paso({"disparar": 45})
	var eventos := _hasta_apuntar(p)
	var rebotes := 0
	var explosiones := 0
	for e in eventos:
		rebotes += int(e["tipo"] == "rebote")
		explosiones += int(e["tipo"] == "explosion")
	if rebotes != 2 or explosiones != 1:
		return "rebotes %d, explosiones %d" % [rebotes, explosiones]
	return ""


func _prueba_rebote_ia() -> String:
	var p := _partida_plana(800, ["lumen", "brasa"])
	p.activo = 0
	p.viento = 3
	var j := p.jugadores[0]
	j.mirando = 1
	p.jugadores[1].x = p.terreno.ancho * Fijo.ESCALA - 150 * Fijo.ESCALA
	var prediccion := p.probar_tiro(j, 50, 45, Partida.MODO_NORMAL)
	p.paso({"angulo": 50})
	p.paso({"disparar": 45})
	for e in _hasta_apuntar(p):
		if e["tipo"] == "explosion":
			var error: int = absi(int(e["x"]) - int(prediccion["x"])) + absi(int(e["y"]) - int(prediccion["y"]))
			return "" if error <= 3 else "predicción %s, real %s" % [str(prediccion), str(e)]
	return "no explotó"


func _prueba_salto() -> String:
	var p := _partida_plana(800, ["lumen", "brasa"])
	p.activo = 0
	p.viento = 0
	var j := p.jugadores[0]
	j.mirando = 1
	p.jugadores[1].x = p.terreno.ancho * Fijo.ESCALA - 150 * Fijo.ESCALA
	var x_antes := j.x
	p.paso({"angulo": 55})
	p.paso({"disparar": 50, "especial": true})
	var destino: Dictionary = {}
	for e in _hasta_apuntar(p):
		if e["tipo"] == "teletransporte":
			destino = e
	if destino.is_empty():
		return "no hubo teletransporte"
	if absi(j.x / Fijo.ESCALA - int(destino["x"])) > 1 or j.x == x_antes:
		return "Lumen no está en el destino (%d vs %s)" % [j.x / Fijo.ESCALA, str(destino)]
	if j.cayendo or not p.terreno.es_solido(j.x / Fijo.ESCALA, j.y / Fijo.ESCALA + 1):
		return "Lumen no quedó apoyado en el suelo"
	return ""


func _prueba_salto_distancia() -> String:
	var p := _partida_plana(800, ["lumen", "brasa"])
	p.activo = 0
	p.viento = 0
	var j := p.jugadores[0]
	var rival := p.jugadores[1]
	j.x = 600 * Fijo.ESCALA
	j.mirando = 1
	rival.x = 1000 * Fijo.ESCALA
	# Busca un tiro de Destello que caiga junto al rival y lo dispara.
	var mejor := [9999, 45, 50]
	for a in range(20, 75, 5):
		for pot in range(20, 100, 2):
			var r := p.probar_tiro(j, a, pot, Partida.MODO_ESPECIAL)
			var d: int = absi(int(r["x"]) - 1000)
			if d < int(mejor[0]):
				mejor = [d, a, pot]
	p.paso({"angulo": int(mejor[1])})
	p.paso({"disparar": int(mejor[2]), "especial": true})
	_hasta_apuntar(p)
	var minima: int = int(p.reglas["destello_distancia_minima"])
	var distancia: int = absi(j.x - rival.x) / Fijo.ESCALA
	if distancia < minima - 1:
		return "Lumen quedó a %d px del rival (mínimo %d)" % [distancia, minima]
	if j.x > rival.x:
		return "Lumen apareció al otro lado del rival"
	return ""


func _prueba_racimo_cerca() -> String:
	var p := _partida_plana(800, ["coral", "brasa"])
	p.activo = 0
	p.viento = 0
	p.jugadores[0].x = 600 * Fijo.ESCALA
	p.jugadores[0].mirando = 1
	p.jugadores[1].x = 700 * Fijo.ESCALA
	p.paso({"angulo": 25})
	p.paso({"disparar": 25, "especial": true})
	var eventos := _hasta_apuntar(p)
	var explosiones := 0
	for e in eventos:
		if e["tipo"] == "explosion":
			explosiones += 1
	if _hay_evento(eventos, "racimo") or explosiones != 1:
		return "a quemarropa se abrió (%d explosiones)" % explosiones
	return ""


func _prueba_racimo() -> String:
	var p := _partida_plana(800, ["coral", "brasa"])
	p.activo = 0
	p.viento = 0
	p.jugadores[0].mirando = 1
	p.jugadores[1].x = p.terreno.ancho * Fijo.ESCALA - 150 * Fijo.ESCALA
	p.paso({"angulo": 60})
	p.paso({"disparar": 55, "especial": true})
	var eventos := _hasta_apuntar(p)
	var explosiones: Array[int] = []
	for e in eventos:
		if e["tipo"] == "explosion":
			explosiones.append(int(e["x"]))
	if not _hay_evento(eventos, "racimo") or explosiones.size() != 5:
		return "racimo: %s, explosiones: %d" % [_hay_evento(eventos, "racimo"), explosiones.size()]
	explosiones.sort()
	if explosiones[4] - explosiones[0] < 60:
		return "las esporas cayeron demasiado juntas: %s" % str(explosiones)
	return ""


func _prueba_aspectos() -> String:
	for id in Datos.PERSONAJES:
		var lista := Aspectos.ids(id)
		if lista.size() < 3 or lista[0] != Aspectos.ORIGINAL:
			return "%s: aspectos %s (hacen falta el original y al menos dos más)" % [id, lista]
		for a: Dictionary in Aspectos.lista(id):
			var nombre: Dictionary = a.get("nombre", {})
			if str(nombre.get("es", "")) == "" or str(nombre.get("en", "")) == "":
				return "%s/%s: falta el nombre en algún idioma" % [id, a["id"]]
		for capa: Dictionary in RigCampeon._datos[id]["capas"]:
			var original := load(str(capa["textura"])) as Texture2D
			for aspecto in lista:
				var ruta := Aspectos.textura(str(capa["textura"]), aspecto)
				if not ResourceLoader.exists(ruta):
					return "%s: falta %s" % [id, ruta]
				if (load(ruta) as Texture2D).get_size() != original.get_size():
					return "%s: %s no mide lo mismo que la capa original" % [id, ruta]
		# Un aspecto desconocido (p. ej. de otra versión online) vuelve al original.
		if Aspectos.validar(id, "no_existe") != Aspectos.ORIGINAL:
			return "un aspecto desconocido no vuelve al original"
	return ""


func _prueba_personajes() -> String:
	for id in Datos.PERSONAJES:
		if not id in DibujoPersonajes.CON_DIBUJO:
			return "%s no tiene dibujo" % id
		# Versión pintada por capas: tiene que existir, con un arma que tenga boca y
		# texturas que carguen.
		if not RigCampeon.tiene(id):
			return "%s no tiene rig pintado" % id
		var rig: Dictionary = RigCampeon._datos[id]
		var con_boca := false
		for capa: Dictionary in rig["capas"]:
			if not ResourceLoader.exists(str(capa["textura"])):
				return "%s: falta la textura %s" % [id, capa["textura"]]
			if str(capa["tipo"]) == "arma" and capa.has("boca") and capa.has("pivote"):
				con_boca = true
		if not con_boca:
			return "%s: el rig no tiene arma con boca" % id
		var d := Datos.personaje(id)
		for clave in ["vida", "combustible", "radio_cuerpo", "altura_centro", "disparo", "especial", "ulti", "descripcion"]:
			if not d.has(clave):
				return "%s: falta %s" % [id, clave]
		if not d["especial"].has("enfriamiento_turnos"):
			return "%s: el especial no tiene enfriamiento" % id
	return ""


func _prueba_ulti() -> String:
	var p := _partida_plana()
	var j := p.jugador_activo()
	var maximo: int = int(p.reglas["ulti_carga_max"])
	# Sin carga, pedir la ulti dispara normal (y no vacía nada).
	p.paso({"angulo": 60})
	p.paso({"disparar": 50, "ulti": true})
	if p.proyectiles.is_empty() or p.proyectiles[0].ulti:
		return "salió la ulti sin tener la barra llena"
	_hasta_apuntar(p)
	# Recibir daño carga la barra del que lo recibe.
	var rival := p.jugadores[1 - j.id]
	var antes: int = rival.carga_ulti
	p._danar(rival, 200, "explosion", j.id)
	if rival.carga_ulti <= antes:
		return "recibir daño no cargó la ulti"
	if j.carga_ulti < 200:
		return "hacer daño no cargó la ulti (%d)" % j.carga_ulti
	# Con la barra llena sale la ulti y la barra se vacía.
	var activo := p.jugador_activo()
	activo.carga_ulti = maximo
	p.paso({"disparar": 50, "ulti": true})
	if p.proyectiles.is_empty() or not p.proyectiles[0].ulti:
		return "con la barra llena no salió la ulti"
	if activo.carga_ulti != 0:
		return "la barra no se vació al usar la ulti"
	return ""


## Con la escala de tiempo nueva, un tiro tarda más ticks en llegar, pero cae en el
## mismo sitio que con las reglas viejas (velocidad ×2, gravedad y viento ×4).
func _prueba_vuelo_lento() -> String:
	var p := _partida_plana()
	p.viento = 0
	var j := p.jugador_activo()
	var nuevo := p.probar_tiro(j, 45, 70, Partida.MODO_NORMAL)
	var viejas := p.reglas.duplicate()
	p.reglas["gravedad"] = int(viejas["gravedad"]) * 4
	p.reglas["velocidad_por_potencia"] = int(viejas["velocidad_por_potencia"]) * 2
	var viejo := p.probar_tiro(j, 45, 70, Partida.MODO_NORMAL)
	p.reglas = viejas
	if absi(int(nuevo["x"]) - int(viejo["x"])) > 12:
		return "el tiro cae en otro sitio: %d contra %d" % [nuevo["x"], viejo["x"]]
	return ""


func _prueba_ia_acierta() -> String:
	var p := _partida_plana(800, ["brasa", "brasa"])
	p.activo = 1
	p.viento = 0
	var a := p.jugadores[0]
	var b := p.jugadores[1]
	b.x = a.x + 500 * Fijo.ESCALA
	b.y = a.y
	var ia := IA.new(IA.Nivel.DIFICIL, 1, 99)
	var eventos: Array[Dictionary] = []
	for t in 1200:
		if p.fase == Partida.Fase.APUNTAR and p.activo == 1:
			eventos.append_array(p.paso(ia.entrada(p)))
		else:
			eventos.append_array(p.paso({}))
		if p.activo == 0 and p.fase == Partida.Fase.APUNTAR:
			break
	if a.vida >= a.vida_max:
		return "la IA difícil no hizo daño"
	return ""


func _prueba_ia_contra_ia() -> String:
	var combinaciones := [["brasa", "cirro", "pradera_flotante"], ["raiz", "brasa", "canon_ceniza"],
			["cirro", "raiz", "bosque_cristal"]]
	for nivel in 3:
		var c: Array = combinaciones[nivel]
		var p := Datos.partida(500 + nivel, c[2], [c[0], c[1]])
		var ias := [IA.new(nivel, 0, 500 + nivel), IA.new(nivel, 1, 500 + nivel)]
		var terminada := false
		for t in 60 * 60 * 40:
			var entrada := {}
			if p.fase == Partida.Fase.APUNTAR:
				entrada = ias[p.activo].entrada(p)
			p.paso(entrada)
			if p.fase == Partida.Fase.FIN:
				terminada = true
				break
		if not terminada:
			return "nivel %d: no terminó (turno %d, vidas %d/%d)" % [nivel, p.turno,
					p.jugadores[0].vida, p.jugadores[1].vida]
	return ""


func _generar_vector() -> void:
	var hashes := _ejecutar_guion(2026, 1500)
	var vector := {
		"_comentario": "Vector de referencia: la versión en TypeScript de la simulación debe dar estos mismos hashes con la semilla y las entradas indicadas.",
		"semilla": 2026,
		"mapa": "pradera_flotante",
		"personajes": ["brasa", "brasa"],
		"entradas": _guion(),
		"hash_cada_100_ticks": [],
		"hash_final": hashes[hashes.size() - 1],
		"ticks": hashes.size(),
	}
	for i in range(99, hashes.size(), 100):
		vector["hash_cada_100_ticks"].append(hashes[i])
	var f := FileAccess.open(RUTA_VECTOR, FileAccess.WRITE)
	f.store_string(JSON.stringify(vector, "  "))
	f.close()
	print("  (vector de referencia regenerado)")


func _prueba_vector() -> String:
	if not FileAccess.file_exists(RUTA_VECTOR):
		return "falta %s (genéralo con --generar-vectores)" % RUTA_VECTOR
	var vector := Datos.cargar(RUTA_VECTOR)
	var hashes := _ejecutar_guion(int(vector["semilla"]), int(vector["ticks"]))
	if hashes[hashes.size() - 1] != int(vector["hash_final"]):
		return "el hash final cambió: ¿se tocaron las reglas o la simulación?"
	return ""


# v0.6.0: todo el arte pintado que usa el juego tiene que existir y cargar.
func _prueba_arte_pintado() -> String:
	for carpeta: String in Fondo.CARPETAS.values():
		for archivo in ["fondo.jpg", "roca.png"]:
			var ruta := "res://assets/mapas/%s/%s" % [carpeta, archivo]
			if not ResourceLoader.exists(ruta):
				return "falta " + ruta
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/arte_mapas.json"))
	if not datos is Dictionary:
		return "arte_mapas.json no se lee"
	for id_mapa: String in datos["decorado"]:
		var piezas: Array = datos["decorado"][id_mapa]
		if piezas.size() < 8:
			return "%s tiene pocas piezas de decorado" % id_mapa
		for pieza: Dictionary in piezas:
			if not ResourceLoader.exists(str(pieza["textura"])):
				return "falta " + str(pieza["textura"])
	# v0.7.3: el HUD es el kit píxel de tools/generar_ui_pixel.py.
	for pieza in ["marco", "pergamino", "ranura", "barra_gruesa", "cinta", "dial", "placa_rojo", "placa_crema"]:
		if PixelUI.textura(pieza) == null:
			return "falta la pieza píxel " + pieza
	for nombre in ["curacion", "doble", "escudo", "salto", "espejo", "vampiro", "calma", "ulti", "pausa",
			"izquierda", "lluvia", "rafaga", "muro", "destello", "racimo"]:
		if PixelUI.textura("icono_" + nombre) == null:
			return "falta el icono píxel " + nombre
	return ""


# v0.6.1: el final de cada ulti se queda sobre el rival alcanzado, y repetirlo
# sobre el mismo rival no apila dos remates.
func _prueba_remate_ulti() -> String:
	var remate := RemateUlti.new()
	var figura := PersonajeRender.new()
	for id in Datos.PERSONAJES:
		if remate._textura(id) == null:
			remate.free()
			figura.free()
			return "%s no tiene textura de remate" % id
		remate.lanzar(figura, id)
	var n := remate.activos()
	remate.free()
	figura.free()
	return "" if n == 1 else "hay %d remates sobre el mismo rival" % n


# v0.6.3: cada ulti con vídeo pone su cinemática según el ajuste. Desde v0.7.2
# también Raíz (los cinco campeones tienen vídeo).
func _prueba_cinematicas() -> String:
	var antes_modo := Config.cinematicas
	var antes_vistas := Config.cinematicas_vistas.duplicate()
	var error := ""
	Config.cinematicas = Cinematica.Modo.SIEMPRE
	Config.cinematicas_vistas = ["brasa"]
	for id in ["brasa", "cirro", "lumen", "coral", "raiz"]:
		if not Cinematica.toca(id):
			error = "%s no tiene cinemática" % id
	Config.cinematicas = Cinematica.Modo.PRIMERA_VEZ
	if Cinematica.toca("brasa") or not Cinematica.toca("cirro"):
		error = "el modo 'la 1ª vez' no funciona"
	Config.cinematicas = Cinematica.Modo.NUNCA
	if Cinematica.toca("cirro"):
		error = "el modo 'nunca' no funciona"
	Config.cinematicas = antes_modo
	Config.cinematicas_vistas = antes_vistas
	return error


## Pase de temporada (v0.7.1): experiencia por modo de juego, subida de nivel,
## tope en el último nivel y estados de las recompensas. No toca el archivo guardado.
func _prueba_pase() -> String:
	var copia := [PaseBatalla.xp, PaseBatalla.chispas, PaseBatalla.dorado, PaseBatalla.reclamadas.duplicate()]
	PaseBatalla.reiniciar()
	var error := ""
	if PaseBatalla.nivel_max() != 30:
		error = "la temporada debería tener 30 niveles (%d)" % PaseBatalla.nivel_max()
	elif PaseBatalla.xp_partida(false, 2, false) != PaseBatalla.XP_PARTIDA:
		error = "perder debería dar solo la XP fija"
	elif PaseBatalla.xp_partida(true, 2, false) <= PaseBatalla.xp_partida(true, 0, false):
		error = "ganar en difícil debería dar más que en fácil"
	elif PaseBatalla.xp_partida(true, -1, true) != PaseBatalla.XP_PARTIDA:
		error = "2 jugadores en el mismo móvil no debería dar extra por ganar"
	if error == "":
		PaseBatalla.xp = PaseBatalla.xp_por_nivel() - 10
		var antes := PaseBatalla.nivel()
		PaseBatalla.xp += PaseBatalla.xp_partida(true, 1, false)
		if PaseBatalla.nivel() != antes + 1:
			error = "no subió de nivel (%d → %d)" % [antes, PaseBatalla.nivel()]
		elif PaseBatalla.estado(1, "libre") != "lista" or PaseBatalla.estado(1, "dorado") != "dorado":
			error = "estados del nivel 1: %s / %s" % [PaseBatalla.estado(1, "libre"), PaseBatalla.estado(1, "dorado")]
		elif PaseBatalla.estado(2, "libre") != "bloqueada":
			error = "el nivel 2 debería estar bloqueado"
		else:
			# Se reclama sin guardar en disco: se hace a mano lo mismo que reclamar().
			var r := PaseBatalla.recompensa(1, "libre")
			if str(r.get("tipo", "")) == "":
				error = "el nivel 1 no tiene recompensa libre"
			PaseBatalla.reclamadas.append(PaseBatalla.clave(1, "libre"))
			if PaseBatalla.estado(1, "libre") != "reclamada":
				error = "la recompensa no quedó reclamada"
		PaseBatalla.xp = 999999
		if PaseBatalla.nivel() != PaseBatalla.nivel_max() or PaseBatalla.progreso() != 1.0:
			error = "el nivel no tiene tope en %d" % PaseBatalla.nivel_max()
	PaseBatalla.xp = copia[0]
	PaseBatalla.chispas = copia[1]
	PaseBatalla.dorado = copia[2]
	PaseBatalla.reclamadas = copia[3]
	return error


## Si se pierde un paquete, el receptor no avanza hasta que se lo repiten; los
## paquetes repetidos o desordenados no estropean nada.
func _prueba_reenvio() -> String:
	var emisor := Lockstep.new(0)
	var receptor := Lockstep.new(1)
	var paquetes: Array = []
	for t in range(1, 19):
		var p := emisor.registrar_local(t, {"mover": 1} if t == 8 else {}, true)
		if not p.is_empty():
			paquetes.append(p)
	receptor.recibir_paquete(paquetes[0])
	receptor.recibir_paquete(paquetes[2])  # el segundo se pierde
	if receptor.confirmado_rival != 6:
		return "avanzó con un hueco: %d" % receptor.confirmado_rival
	for p: Dictionary in emisor.paquetes_desde(receptor.confirmado_rival + 1):
		receptor.recibir_paquete(p)
	receptor.recibir_paquete(paquetes[0])  # repetido
	if receptor.confirmado_rival != 18 or not receptor._entradas_rival.has(8):
		return "no se recuperó: %d" % receptor.confirmado_rival
	return ""


## Clasificatoria (v0.7.2): ganar a alguien mejor da más que a alguien peor, perder
## siempre resta, la colocación mueve más y las ligas/divisiones salen bien.
## No toca el archivo guardado.
func _prueba_clasificatoria() -> String:
	var a := Clasificatoria.cambio(1200, 1400, 1.0, 20)
	var b := Clasificatoria.cambio(1200, 1000, 1.0, 20)
	if a <= b:
		return "ganar a uno mejor (%d) debería dar más que a uno peor (%d)" % [a, b]
	if Clasificatoria.cambio(1200, 1000, 0.0, 20) >= 0:
		return "perder debería restar"
	if Clasificatoria.cambio(1000, 1000, 1.0, 0) <= Clasificatoria.cambio(1000, 1000, 1.0, 20):
		return "la colocación debería mover más los puntos"
	if Clasificatoria.cambio(1000, 1000, 0.5, 20) != 0:
		return "un empate entre iguales no debería mover puntos"
	var casos := {900: "LIGA_BRONCE", 1000: "LIGA_BRONCE", 1100: "LIGA_PLATA", 1300: "LIGA_ORO",
			1450: "LIGA_PLATINO", 1600: "LIGA_DIAMANTE", 2000: "LIGA_MAESTRO"}
	for p in casos:
		if Clasificatoria.LIGAS[Clasificatoria.liga(p)][0] != casos[p]:
			return "%d puntos deberían ser %s" % [p, casos[p]]
	if Clasificatoria.division(1250) != 0 or Clasificatoria.division(1399) != 2:
		return "divisiones de Oro: %d / %d" % [Clasificatoria.division(1250), Clasificatoria.division(1399)]
	return ""


## Tienda (v0.7.5): se compra con chispas, no se puede comprar lo del pase ni pasar
## de saldo, y lo del pase se tiene al reclamarlo.
func _prueba_tienda() -> String:
	var copia := [PaseBatalla.xp, PaseBatalla.chispas, PaseBatalla.reclamadas.duplicate()]
	PaseBatalla.sin_disco = true
	Cosmeticos.sin_disco = true
	PaseBatalla.reiniciar()
	Cosmeticos.reiniciar()
	var error := ""
	for cat in Cosmeticos.CATEGORIAS:
		if Cosmeticos.catalogo(cat).is_empty():
			error = "la categoría %s está vacía" % cat
		elif not Cosmeticos.tiene(cat, ""):
			error = "falta el de serie de " + cat
	PaseBatalla.chispas = 300
	if error == "":
		if not Cosmeticos.comprar("rastro", "humo"):
			error = "no se pudo comprar el humo"
		elif PaseBatalla.chispas != 300 - Cosmeticos.precio("rastro", "humo"):
			error = "no se cobraron las chispas (%d)" % PaseBatalla.chispas
		elif Cosmeticos.equipado("rastro") != "humo":
			error = "lo comprado no se equipó"
		elif Cosmeticos.comprar("rastro", "humo"):
			error = "se compró dos veces"
		elif Cosmeticos.comprar("rastro", "arcoiris"):
			error = "se compró sin chispas suficientes"
		elif Cosmeticos.comprar("rastro", "chispas"):
			error = "se pudo comprar un premio del pase"
		elif Cosmeticos.tiene("rastro", "chispas") or Cosmeticos.equipar("rastro", "chispas"):
			error = "el premio del pase se tiene sin reclamarlo"
	if error == "":
		var n := Cosmeticos.nivel_pase("rastro", "chispas")
		PaseBatalla.xp = n * PaseBatalla.xp_por_nivel()
		if n <= 0 or not PaseBatalla.reclamar(n, "libre"):
			error = "no se pudo reclamar el rastro del pase (nivel %d)" % n
		elif not Cosmeticos.equipar("rastro", "chispas"):
			error = "el rastro reclamado no se puede equipar"
		elif Cosmeticos.validar({"rastro": "inventado", "titulo": "sin_piedad"}) != \
				{"rastro": "", "explosion": "", "titulo": "sin_piedad", "marco": "", "emblema": ""}:
			error = "validar no limpia los ids desconocidos"
	PaseBatalla.xp = copia[0]
	PaseBatalla.chispas = copia[1]
	PaseBatalla.reclamadas = copia[2]
	PaseBatalla.sin_disco = false
	Cosmeticos.sin_disco = false
	Cosmeticos._cargado = false
	return error


## Retos (v0.7.5): salen 3 + 5, los mismos para el mismo día, suman, dan XP una
## sola vez y los diarios se renuevan al cambiar el día (los semanales no).
func _prueba_retos() -> String:
	var copia := [PaseBatalla.xp, PaseBatalla.chispas, PaseBatalla.reclamadas.duplicate()]
	PaseBatalla.sin_disco = true
	Retos.sin_disco = true
	PaseBatalla.reiniciar()
	Retos.dia_forzado = 20454  # Un jueves: el 20455 (viernes) es la misma semana.
	Retos.reiniciar()
	var error := ""
	var activos := Retos.activos()
	var claves := activos.map(func(r: Dictionary) -> String: return str(r["clave"]))
	if activos.size() != Retos.DIARIOS + Retos.SEMANALES:
		error = "hay %d retos activos" % activos.size()
	elif claves != Retos.activos().map(func(r: Dictionary) -> String: return str(r["clave"])):
		error = "los retos cambian sin cambiar el día"
	var mucho := {"gano": true, "campeon": "brasa", "dificil": true, "aciertos": 999, "dano": 99999, "mayor": 999,
			"items": 99, "especiales": 99, "ultis": 99, "aciertos_viento": 99}
	if error == "":
		var hechos := Retos.sumar_partida(mucho)
		var xp_esperada := 0
		for r: Dictionary in activos:
			if Retos.completado(r):
				xp_esperada += int(r["xp"])
		if hechos.is_empty():
			error = "una partida enorme no completó ningún reto"
		elif PaseBatalla.xp != xp_esperada:
			error = "XP de retos %d, esperada %d" % [PaseBatalla.xp, xp_esperada]
		elif not Retos.sumar_partida(mucho).filter(func(h: Dictionary) -> bool: return h["xp"] > 0 and \
				hechos.any(func(x: Dictionary) -> bool: return x["texto"] == h["texto"])).is_empty():
			error = "un reto dio XP dos veces"
	if error == "":
		var semanales_antes := Retos.completados.filter(func(k: Variant) -> bool: return str(k).begins_with("semanal:"))
		Retos.dia_forzado = 20455
		Retos.cargar()
		if Retos.completados.any(func(k: Variant) -> bool: return str(k).begins_with("diario:")):
			error = "los diarios no se renovaron al cambiar el día"
		elif Retos.completados.filter(func(k: Variant) -> bool: return str(k).begins_with("semanal:")) != semanales_antes:
			error = "los semanales se borraron dentro de la misma semana"
	Retos.dia_forzado = -1
	Retos.reiniciar()
	Retos._cargado = false
	Retos.sin_disco = false
	PaseBatalla.xp = copia[0]
	PaseBatalla.chispas = copia[1]
	PaseBatalla.reclamadas = copia[2]
	PaseBatalla.sin_disco = false
	return error


## Audio (v0.7.6): cada efecto de Sonido.SFX y cada música que pide el juego existe.
func _prueba_audio() -> String:
	for nombre in Sonido.SFX:
		if not load(Sonido.SFX[nombre]) is AudioStream:
			return "no carga el efecto " + nombre
	var musicas := ["menu", "victoria", "derrota"]
	for id in Datos.MAPAS:
		var mapa: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas/%s.json" % id))
		musicas.append(str(mapa["musica"]).get_file().get_basename())
	for m in musicas:
		if not load("res://assets/audio/music/%s.ogg" % m) is AudioStream:
			return "no carga la música " + m
	return ""


## Mundos que juegan contigo (v0.9.0).
func _prueba_mundos() -> String:
	var pj := [Datos.personaje("brasa"), Datos.personaje("brasa")]
	# Cristal: un tiro lanzado de lleno contra un cristal sale rebotado hacia atrás.
	var c := Partida.nueva(5, Datos.reglas(), Datos.mapa("bosque_cristal"), pj.duplicate(true))
	var cr: Array = c.cristales[1]
	var p := ProyectilSim.new()
	p.x = (int(cr[0]) - int(cr[2]) - 30) * Fijo.ESCALA
	p.y = int(cr[1]) * Fijo.ESCALA
	p.vx = 6000
	p.dueno = 0
	p.ticks_vida = 100
	c.viento = 0
	var choque := Partida.Choque.NADA
	for i in 40:
		choque = c.avanzar_proyectil(p, false)
		if choque != Partida.Choque.NADA:
			break
	if choque != Partida.Choque.CRISTAL:
		return "el tiro no tocó el cristal (%d)" % choque
	c.rebotar_cristal(p, c._cristal_tocado)
	if p.vx >= 0:
		return "el cristal no devolvió el tiro (vx %d)" % p.vx
	# Ráfaga: cada turno una franja dentro de los límites, con fuerza en el rango.
	var pr := Partida.nueva(7, Datos.reglas(), Datos.mapa("pradera_flotante"), pj.duplicate(true))
	var md: Dictionary = pr.mundo_datos
	for t in 6:
		var f := absi(pr.rafaga_fuerza)
		if (f != 0 and f < int(md["rafaga_min"])) or f > int(md["rafaga_max"]) or pr.rafaga_y0 < int(md["rafaga_ymin"]) \
				or pr.rafaga_y1 > int(md["rafaga_ymax"]):
			return "ráfaga fuera de rango: %d..%d fuerza %d" % [pr.rafaga_y0, pr.rafaga_y1, pr.rafaga_fuerza]
		pr._pasar_turno()
	# Lava: sube cada turno hasta el tope, quema a quien está debajo y caer en ella mata.
	var ce := Partida.nueva(9, Datos.reglas(), Datos.mapa("canon_ceniza"), pj.duplicate(true))
	var antes := ce.lava_y
	for t in 6:
		ce._pasar_turno()
	if ce.lava_y >= antes:
		return "la lava no subió (%d)" % ce.lava_y
	for t in 60:
		ce._pasar_turno()
	if ce.lava_y != int(ce.mundo_datos["lava_tope"]):
		return "la lava no se para en el tope (%d)" % ce.lava_y
	var j: JugadorSim = ce.jugadores[ce.activo]
	var siguiente: JugadorSim = ce.jugadores[1 - ce.activo]
	siguiente.vivo = true
	siguiente.vida = siguiente.vida_max
	siguiente.cayendo = false
	siguiente.y = (ce.lava_y + 5) * Fijo.ESCALA
	var vida := siguiente.vida
	ce._pasar_turno()
	if siguiente.vida >= vida:
		return "la lava no quemó a quien estaba debajo"
	var bala := ProyectilSim.new()
	bala.x = 1050 * Fijo.ESCALA  # Hueco entre islas.
	bala.y = (ce.lava_y - 10) * Fijo.ESCALA
	bala.vy = 3000
	bala.ticks_vida = 100
	var choque_lava := Partida.Choque.NADA
	for t in 30:
		choque_lava = ce.avanzar_proyectil(bala, false)
		if choque_lava != Partida.Choque.NADA:
			break
	if choque_lava != Partida.Choque.LAVA:
		return "un tiro que cae en la lava no estalla en ella"
	return ""


## Mundos cambiantes (v0.9.0): semillas distintas dan cristales, lava, ráfagas y
## terreno distintos; la misma semilla, exactamente lo mismo (lo necesita el online).
func _prueba_mundos_cambiantes() -> String:
	var pj := [Datos.personaje("brasa"), Datos.personaje("brasa")]
	var cristales := {}
	var lavas := {}
	var terrenos := {}
	for semilla in [1, 2, 3, 4, 5, 6]:
		var c := Partida.nueva(semilla, Datos.reglas(), Datos.mapa("bosque_cristal"), pj.duplicate(true))
		var otra := Partida.nueva(semilla, Datos.reglas(), Datos.mapa("bosque_cristal"), pj.duplicate(true))
		if str(c.cristales) != str(otra.cristales) or c.terreno.mascara != otra.terreno.mascara:
			return "la misma semilla dio dos mundos distintos"
		var n := c.cristales.size()
		if n < int(c.mundo_datos["cantidad_min"]) or n > int(c.mundo_datos["cantidad_max"]):
			return "salieron %d cristales" % n
		cristales[str(c.cristales)] = true
		terrenos[c.terreno.mascara.hex_encode().sha256_text()] = true
		var ce := Partida.nueva(semilla, Datos.reglas(), Datos.mapa("canon_ceniza"), pj.duplicate(true))
		lavas["%d-%d-%d" % [int(ce.mundo_datos["lava_desde_turno"]), int(ce.mundo_datos["lava_subida"]),
				int(ce.mundo_datos["lava_tope"])]] = true
	if cristales.size() < 4 or lavas.size() < 4 or terrenos.size() < 6:
		return "poca variedad: %d cristales, %d lavas, %d terrenos de 6" % [cristales.size(), lavas.size(), terrenos.size()]
	return ""
