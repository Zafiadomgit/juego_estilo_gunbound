class_name Datos
## Carga de los datos de balance (JSON en `res://data/`).
##
## Ojo: el JSON de Godot devuelve los números como `float`. La simulación los pasa
## siempre por `int()`, que con números enteros es exacto, así que no entra ningún
## decimal en la simulación.


static func cargar(ruta: String) -> Dictionary:
	var texto := FileAccess.get_file_as_string(ruta)
	var datos: Variant = JSON.parse_string(texto)
	if typeof(datos) != TYPE_DICTIONARY:
		push_error("No se pudo leer el JSON: %s" % ruta)
		return {}
	return datos


static func reglas() -> Dictionary:
	return cargar("res://data/reglas.json")


static func mapa(id: String) -> Dictionary:
	return cargar("res://data/mapas/%s.json" % id)


static func personaje(id: String) -> Dictionary:
	return cargar("res://data/personajes/%s.json" % id)


## Crea una partida 1v1 de Brasa contra Brasa en Pradera flotante (hito 1).
static func partida_hito1(semilla: int) -> Partida:
	var brasa := personaje("brasa")
	return Partida.nueva(semilla, reglas(), mapa("pradera_flotante"), [brasa, brasa.duplicate(true)])


## Personajes jugables, en el orden de la pantalla de selección.
const PERSONAJES: Array[String] = ["brasa", "cirro", "raiz", "lumen", "coral"]
## Mapas, en el orden de la pantalla de selección.
const MAPAS: Array[String] = ["pradera_flotante", "canon_ceniza", "bosque_cristal"]


## Crea una partida con los personajes y el mapa elegidos (un id por jugador).
## `potenciadores`: los elegidos por cada jugador (lista de listas; vacío = por defecto).
static func partida(semilla: int, id_mapa: String, ids_personajes: Array, potenciadores: Array = []) -> Partida:
	var lista: Array = []
	for i in ids_personajes.size():
		var pj := personaje(str(ids_personajes[i])).duplicate(true)
		if i < potenciadores.size():
			pj["potenciadores"] = Partida.potenciadores_validos(potenciadores[i])
		lista.append(pj)
	return Partida.nueva(semilla, reglas(), mapa(id_mapa), lista)
