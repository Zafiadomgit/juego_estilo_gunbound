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
	_probar("Repetición: mismas entradas, mismo estado", _prueba_repeticion)
	_probar("Partidas completas con bots al azar terminan", _prueba_partidas_completas)
	if generar:
		_generar_vector()
	_probar("Vector de referencia (para la versión en TypeScript)", _prueba_vector)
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
func _partida_plana(alto_suelo: int = 800) -> Partida:
	var p := Datos.partida_hito1(1234)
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
		[60, {"disparar": 71}],
		[400, {"mover": -1}], [401, {"mover": -1}], [420, {"angulo": 38}],
		[430, {"disparar": 64, "especial": true}],
		[900, {"angulo": 60}], [905, {"disparar": 88}],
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
	var b := Terreno.reconstruir(5, mapa, a.crateres)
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
	if p.terreno.crateres.size() != 1:
		return "se esperaba 1 cráter y hay %d" % p.terreno.crateres.size()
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
		return "el rival no recibió daño (cráteres: %s)" % str(p.terreno.crateres)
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
		var p := Datos.partida_hito1(semilla)
		var bot := Prng.new(semilla * 31)
		var terminada := false
		for t in 60 * 60 * 30:
			var entrada := {}
			if p.fase == Partida.Fase.APUNTAR:
				var r := bot.rango(0, 99)
				if r < 3:
					entrada = {"disparar": bot.rango(35, 95), "especial": bot.rango(0, 3) == 0,
							"angulo": bot.rango(20, 75)}
				elif r < 30:
					entrada = {"mover": bot.rango(-1, 1)}
			p.paso(entrada)
			if p.fase == Partida.Fase.FIN:
				terminada = true
				break
		if not terminada:
			return "la partida con semilla %d no terminó (turno %d)" % [semilla, p.turno]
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
