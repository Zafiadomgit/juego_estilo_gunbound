class_name Aspectos
## Aspectos (skins) de los campeones: variantes de color puramente cosméticas. No
## cambian nada de la simulación (ni daño, ni tamaño, ni el hash de la partida
## online); solo qué texturas usa `RigCampeon` al dibujar.
##
## La lista está en `data/skins.json` y las texturas se hornean con
## `tools/hornear_skins.py` en `assets/campeones/<pj>/skins/<aspecto>/`, con los mismos
## nombres y tamaños que las capas originales, así el rig sirve para todos.
## "original" es siempre el primero y usa las capas de siempre.
##
## Monetización solo cosmética: cada aspecto tiene un campo "obtener" (tienda o
## logro) para el futuro; en el prototipo están todos desbloqueados.

const RUTA := "res://data/skins.json"
const ORIGINAL := "original"

static var _datos: Dictionary = {}


static func _cargar() -> void:
	if not _datos.is_empty():
		return
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	if json is Dictionary and (json as Dictionary).has("campeones"):
		_datos = (json as Dictionary)["campeones"]
	else:
		_datos = {"_vacio": true}


## Aspectos de un campeón, en orden (el primero es "original").
static func lista(pj: String) -> Array:
	_cargar()
	var l: Array = _datos.get(pj, [])
	if l.is_empty():
		return [{"id": ORIGINAL, "nombre": {"es": "Original", "en": "Original"}}]
	return l


static func ids(pj: String) -> Array[String]:
	var r: Array[String] = []
	for a: Dictionary in lista(pj):
		r.append(str(a["id"]))
	return r


static func existe(pj: String, aspecto: String) -> bool:
	return aspecto in ids(pj)


## Nombre visible en el idioma actual.
static func nombre(pj: String, aspecto: String) -> String:
	for a: Dictionary in lista(pj):
		if str(a["id"]) == aspecto:
			return Textos.de_datos(a.get("nombre", aspecto))
	return aspecto


## Si el jugador lo tiene. En el prototipo, todos.
static func desbloqueado(_pj: String, _aspecto: String) -> bool:
	return true


## Ruta de la textura de una capa con este aspecto (la original si no hay variante).
static func textura(ruta_original: String, aspecto: String) -> String:
	if aspecto == "" or aspecto == ORIGINAL:
		return ruta_original
	var corte := ruta_original.rfind("/")
	return ruta_original.substr(0, corte) + "/skins/" + aspecto + ruta_original.substr(corte)


## Aspecto válido: el pedido si existe, si no el original (por ejemplo si llega uno
## desconocido de un móvil con otra versión).
static func validar(pj: String, aspecto: String) -> String:
	return aspecto if existe(pj, aspecto) else ORIGINAL


## Aspecto que lleva la IA: uno al azar pero fijo para la partida (no usa el
## generador de la simulación, para no tocar la partida).
static func para_ia(pj: String, semilla: int) -> String:
	var l := ids(pj)
	return l[absi(hash(str(semilla) + pj)) % l.size()]
