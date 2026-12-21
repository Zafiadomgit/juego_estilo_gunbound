class_name PaseBatalla
## Pase de temporada (v0.7.1), primera versión, guardado en local
## (`user://pase.cfg`). Más adelante se sincronizará con Supabase.
##
## - Cada partida da experiencia (XP): una parte fija por jugar y un extra por ganar,
##   mayor cuanto más difícil la IA. Las partidas de 2 jugadores en el mismo móvil dan
##   solo la parte fija, para que no se pueda subir de nivel jugando contra uno mismo.
## - Cada `xp_por_nivel` XP se sube un nivel; cada nivel tiene una recompensa en la
##   pista libre y otra en la dorada (`data/pase.json`).
## - Todo es cosmético (aspectos, emblemas, títulos, marcos y chispas, la moneda de la
##   futura tienda de cosméticos). El Pase Dorado aún no se vende: se ve bloqueado.

const RUTA_DATOS := "res://data/pase.json"
const RUTA := "user://pase.cfg"
## XP por jugar una partida (gane o pierda).
const XP_PARTIDA := 60
## XP total por ganar a la IA según la dificultad (fácil, normal, difícil), incluida
## la de jugar. También la de ganar online (como "normal").
const XP_VICTORIA := [140, 200, 280]

static var _datos: Dictionary = {}
static var xp: int = 0
static var chispas: int = 0
static var dorado: bool = false
## Recompensas ya reclamadas: "libre:5", "dorado:12"…
static var reclamadas: Array = []
static var _cargado := false


static func datos() -> Dictionary:
	if _datos.is_empty():
		var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_DATOS))
		_datos = json if json is Dictionary else {"niveles": [], "xp_por_nivel": 300}
	return _datos


static func cargar() -> void:
	if _cargado:
		return
	_cargado = true
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		xp = int(c.get_value("pase", "xp", 0))
		chispas = int(c.get_value("pase", "chispas", 0))
		dorado = bool(c.get_value("pase", "dorado", false))
		reclamadas = Array(c.get_value("pase", "reclamadas", []))


## Pruebas: no tocar los archivos del jugador.
static var sin_disco := false


static func guardar() -> void:
	if sin_disco:
		return
	var c := ConfigFile.new()
	c.set_value("pase", "temporada", int(datos().get("temporada", 1)))
	c.set_value("pase", "xp", xp)
	c.set_value("pase", "chispas", chispas)
	c.set_value("pase", "dorado", dorado)
	c.set_value("pase", "reclamadas", reclamadas)
	c.save(RUTA)


static func xp_por_nivel() -> int:
	return int(datos().get("xp_por_nivel", 300))


static func niveles() -> Array:
	return datos().get("niveles", [])


static func nivel_max() -> int:
	return niveles().size()


## Nivel alcanzado (0 = ninguno) con `puntos` de XP.
static func nivel_de(puntos: int) -> int:
	return mini(puntos / xp_por_nivel(), nivel_max())


static func nivel() -> int:
	cargar()
	return nivel_de(xp)


## Progreso (0..1) hacia el siguiente nivel.
static func progreso() -> float:
	cargar()
	if nivel() >= nivel_max():
		return 1.0
	return float(xp % xp_por_nivel()) / float(xp_por_nivel())


## XP que da una partida. `ia`: nivel de la IA (0..2), -1 si no fue contra la IA.
## `local`: 2 jugadores en el mismo móvil (solo cuenta la parte fija).
static func xp_partida(gano: bool, ia: int, local: bool) -> int:
	if local or not gano:
		return XP_PARTIDA
	return XP_VICTORIA[clampi(ia, 0, 2)] if ia >= 0 else XP_VICTORIA[1]


## Suma la partida al pase y devuelve {xp, nivel_antes, nivel_despues}.
static func sumar_partida(gano: bool, ia: int, local: bool) -> Dictionary:
	cargar()
	var antes := nivel()
	var ganado := xp_partida(gano, ia, local)
	xp = mini(xp + ganado, nivel_max() * xp_por_nivel())
	guardar()
	return {"xp": ganado, "nivel_antes": antes, "nivel_despues": nivel()}


static func clave(n: int, pista: String) -> String:
	return "%s:%d" % [pista, n]


## Estado de una recompensa: "reclamada", "lista" (se puede reclamar), "bloqueada"
## (nivel no alcanzado) o "dorado" (falta el Pase Dorado).
static func estado(n: int, pista: String) -> String:
	cargar()
	if clave(n, pista) in reclamadas:
		return "reclamada"
	if n > nivel():
		return "bloqueada"
	if pista == "dorado" and not dorado:
		return "dorado"
	return "lista"


static func recompensa(n: int, pista: String) -> Dictionary:
	for d: Dictionary in niveles():
		if int(d["nivel"]) == n:
			return d.get(pista, {})
	return {}


## Reclama una recompensa si está lista. Las chispas se suman al saldo; lo demás
## queda apuntado como reclamado (los aspectos del prototipo ya están todos abiertos).
static func reclamar(n: int, pista: String) -> bool:
	if estado(n, pista) != "lista":
		return false
	var r := recompensa(n, pista)
	if str(r.get("tipo", "")) == "chispas":
		chispas += int(r.get("cantidad", 0))
	reclamadas.append(clave(n, pista))
	guardar()
	return true


## Cuántas recompensas hay por reclamar (para el aviso del botón del menú).
static func pendientes() -> int:
	var total := 0
	for n in range(1, nivel() + 1):
		for pista in ["libre", "dorado"]:
			if estado(n, pista) == "lista":
				total += 1
	return total


## Nombre visible de una recompensa.
static func nombre(r: Dictionary) -> String:
	match str(r.get("tipo", "")):
		"chispas":
			return Textos.t("CHISPAS_N", [int(r.get("cantidad", 0))])
		"aspecto":
			return "%s %s" % [Datos.personaje(str(r["campeon"])).get("nombre", ""),
					Aspectos.nombre(str(r["campeon"]), str(r["aspecto"]))]
		"rastro", "explosion":
			return Cosmeticos.nombre(str(r["tipo"]), str(r.get("id", "")))
	return Textos.de_datos(r.get("nombre", ""))


## Suma XP sin partida (retos). Devuelve {xp, nivel_antes, nivel_despues}.
static func sumar_xp(cantidad: int) -> Dictionary:
	cargar()
	var antes := nivel()
	xp = mini(xp + cantidad, nivel_max() * xp_por_nivel())
	guardar()
	return {"xp": cantidad, "nivel_antes": antes, "nivel_despues": nivel()}


## Solo para pruebas: vuelve a empezar.
static func reiniciar() -> void:
	xp = 0
	chispas = 0
	dorado = false
	reclamadas = []
	_cargado = true
