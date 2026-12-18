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
