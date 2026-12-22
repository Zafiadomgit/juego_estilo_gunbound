class_name Terreno
extends RefCounted
## Terreno destructible como máscara de bits.
##
## - `mascara[y * ancho + x]` vale 255 si el píxel es sólido y 0 si está vacío. Usar
##   255 permite subir la máscara tal cual como textura L8 para el shader.
## - El estado completo del terreno es **semilla + parámetros del mapa + lista de
##   operaciones** (cráteres y muros). La máscara se puede reconstruir desde ahí (así lo hará el servidor
##   en el hito 3), y lo que se envía por red ocupa muy poco.

const SOLIDO: int = 255
const VACIO: int = 0

var ancho: int = 0
var alto: int = 0
var semilla: int = 0
var mascara: PackedByteArray = PackedByteArray()
const OP_CRATER: int = 0
const OP_MURO: int = 1

## Operaciones en el orden en que ocurrieron (en píxeles):
##   [OP_CRATER, x, y, radio]   o   [OP_MURO, x, y_base, ancho, alto]
var operaciones: Array = []


## Crea el terreno de un mapa a partir de su semilla y sus parámetros (de JSON).
static func generar(p_semilla: int, mapa: Dictionary) -> Terreno:
	var t := Terreno.new()
	t.ancho = int(mapa["ancho"])
	t.alto = int(mapa["alto"])
	t.semilla = p_semilla
	t.mascara.resize(t.ancho * t.alto)
	t.mascara.fill(VACIO)
	var prng := Prng.new(p_semilla ^ 0x5EED7E44)
	# Mundos cambiantes (v0.9.0): cada partida mueve un poco la altura y los bordes
	# de cada isla (bloque "variacion" del mapa), con su propio generador para no
	# alterar el resto del terreno.
	var variacion: Dictionary = mapa.get("variacion", {})
	var pv := Prng.new(p_semilla ^ 0x0BA2A7E5)
	for isla in mapa["islas"]:
		var copia: Dictionary = isla
		if not variacion.is_empty():
			copia = isla.duplicate()
			var dh: int = int(variacion.get("altura", 0))
			var db: int = int(variacion.get("bordes", 0))
			copia["altura_base"] = int(isla["altura_base"]) + pv.rango(-dh, dh)
			copia["x0"] = int(isla["x0"]) + pv.rango(-db, db)
			copia["x1"] = int(isla["x1"]) + pv.rango(-db, db)
			copia["amplitud_superficie"] = int(isla["amplitud_superficie"]) * pv.rango(70, 150) / 100
		t._generar_isla(prng, copia)
	return t


## Reconstruye un terreno desde su estado mínimo (semilla + operaciones).
static func reconstruir(p_semilla: int, mapa: Dictionary, p_operaciones: Array) -> Terreno:
	var t := generar(p_semilla, mapa)
	for op in p_operaciones:
		if int(op[0]) == OP_CRATER:
			t.excavar(int(op[1]), int(op[2]), int(op[3]))
		else:
			t.levantar_muro(int(op[1]), int(op[2]), int(op[3]), int(op[4]))
	return t


## Dibuja una isla flotante: una superficie ondulada arriba y una panza que cuelga
## debajo, más gruesa en el centro y que se afina hacia los extremos.
func _generar_isla(prng: Prng, isla: Dictionary) -> void:
	var x0: int = int(isla["x0"])
	var x1: int = int(isla["x1"])
	var base: int = int(isla["altura_base"])
	var grosor: int = int(isla["grosor"])
	var amp_sup: int = int(isla["amplitud_superficie"])
	var paso_sup: int = int(isla["paso_superficie"])
	var amp_inf: int = int(isla["amplitud_panza"])
	var caida_bordes: int = int(isla["caida_bordes"])

	var ruido_sup := _ruido_1d(prng, x1 - x0 + 1, paso_sup, amp_sup)
	var ruido_det := _ruido_1d(prng, x1 - x0 + 1, paso_sup / 4 + 1, amp_sup / 6)
	var ruido_inf := _ruido_1d(prng, x1 - x0 + 1, paso_sup / 2 + 1, amp_inf)
	var mitad: int = (x1 - x0) / 2
	for x in range(x0, x1 + 1):
		if x < 0 or x >= ancho:
			continue
		var i: int = x - x0
		# u va de -1000 (borde izquierdo) a 1000 (borde derecho).
		var u: int = (i - mitad) * 1000 / maxi(mitad, 1)
		# e es la "elipse": 1000 en el centro, 0 en los bordes.
		var e: int = Fijo.raiz(maxi(0, 1000000 - u * u))
		var arriba: int = base + ruido_sup[i] + ruido_det[i] + (1000 - e) * caida_bordes / 1000
		var abajo: int = arriba + 12 + e * grosor / 1000 + ruido_inf[i] * e / 1000
		arriba = clampi(arriba, 0, alto - 1)
		abajo = clampi(abajo, 0, alto - 1)
		for y in range(arriba, abajo + 1):
			mascara[y * ancho + x] = SOLIDO


## Ruido de valores en 1D: puntos aleatorios cada `paso` píxeles, unidos con una
## curva suave. Devuelve `largo` enteros entre -amplitud y +amplitud.
func _ruido_1d(prng: Prng, largo: int, paso: int, amplitud: int) -> PackedInt32Array:
	var paso_ok: int = maxi(paso, 1)
	var n_puntos: int = largo / paso_ok + 2
	var puntos := PackedInt32Array()
	puntos.resize(n_puntos)
	for k in n_puntos:
		puntos[k] = prng.rango(-amplitud, amplitud)
	var salida := PackedInt32Array()
	salida.resize(largo)
	for i in largo:
		var k: int = i / paso_ok
		var t: int = Fijo.suavizar((i % paso_ok) * 1000 / paso_ok)
		salida[i] = puntos[k] + (puntos[k + 1] - puntos[k]) * t / 1000
	return salida


## ¿Es sólido el píxel (x, y)? Fuera del mapa se considera vacío.
func es_solido(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= ancho or y >= alto:
		return false
	return mascara[y * ancho + x] != VACIO


## Abre un cráter circular y lo apunta en la lista de operaciones.
func excavar(cx: int, cy: int, radio: int) -> void:
	operaciones.append([OP_CRATER, cx, cy, radio])
	var r2: int = radio * radio
	for y in range(maxi(cy - radio, 0), mini(cy + radio, alto - 1) + 1):
		var dy: int = y - cy
		var resto: int = r2 - dy * dy
		if resto < 0:
			continue
		var dx: int = Fijo.raiz(resto)
		var desde: int = maxi(cx - dx, 0)
		var hasta: int = mini(cx + dx, ancho - 1)
		var fila: int = y * ancho
		for x in range(desde, hasta + 1):
			mascara[fila + x] = VACIO


## Levanta un muro de terreno (raíces) de `ancho_muro` × `alto_muro` píxeles,
## apoyado en `y_base` y con la parte de arriba redondeada.
func levantar_muro(cx: int, y_base: int, ancho_muro: int, alto_muro: int) -> void:
	operaciones.append([OP_MURO, cx, y_base, ancho_muro, alto_muro])
	var mitad: int = ancho_muro / 2
	for x in range(maxi(cx - mitad, 0), mini(cx + mitad, ancho - 1) + 1):
		var dx: int = x - cx
		# Remate redondeado: las columnas de los lados son un poco más bajas.
		var recorte: int = mitad - Fijo.raiz(maxi(0, mitad * mitad - dx * dx))
		var arriba: int = maxi(y_base - alto_muro + recorte, 0)
		for y in range(arriba, mini(y_base + 6, alto - 1) + 1):
			mascara[y * ancho + x] = SOLIDO


## Primera fila sólida bajando desde `desde_y` en la columna x, o -1 si no hay.
func primer_solido_bajo(x: int, desde_y: int) -> int:
	if x < 0 or x >= ancho:
		return -1
	for y in range(maxi(desde_y, 0), alto):
		if mascara[y * ancho + x] != VACIO:
			return y
	return -1


## Hash de la máscara completa (para pruebas).
func hash_mascara() -> int:
	var h: int = Fijo.HASH_INICIAL
	# Se mezcla cada fila como un recuento de píxeles sólidos y su primera
	# posición: es rápido y detecta cualquier diferencia real entre máscaras.
	for y in alto:
		var fila: int = y * ancho
		var cuenta: int = 0
		var suma_x: int = 0
		for x in ancho:
			if mascara[fila + x] != VACIO:
				cuenta += 1
				suma_x += x
		h = Fijo.hash_mezclar(h, cuenta)
		h = Fijo.hash_mezclar(h, suma_x)
	return h
