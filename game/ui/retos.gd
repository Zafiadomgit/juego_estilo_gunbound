class_name Retos
## Retos del pase de temporada (v0.7.5): 3 diarios y 5 semanales que dan XP.
##
## - La lista está en `data/retos.json`. Cada día (y cada semana, de lunes a domingo)
##   se eligen con la fecha como semilla: todos los jugadores ven los mismos.
## - Al acabar una partida contra la IA u online se suman sus datos (aciertos, daño,
##   ultis…). Al llegar a la meta, el reto se completa solo y da su XP al pase.
## - Se guarda en local (`user://retos.cfg`); al cambiar el día o la semana se
##   reinicia el progreso de esos retos.

const RUTA_DATOS := "res://data/retos.json"
const RUTA := "user://retos.cfg"
const DIARIOS := 3
const SEMANALES := 5

static var _datos: Dictionary = {}
static var _cargado := false
static var _dia := -1
static var _semana := -1
## Progreso por "diario:<id>" / "semanal:<id>" (número) y campeones con victoria
## de la semana (para "gana con N campeones distintos").
static var progreso: Dictionary = {}
static var completados: Array = []
static var campeones_semana: Array = []
## Para pruebas: fija el día (días desde 1970); -1 = el de hoy.
static var dia_forzado := -1


static func datos() -> Dictionary:
	if _datos.is_empty():
		var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_DATOS))
		_datos = json if json is Dictionary else {"diarios": [], "semanales": []}
	return _datos


## Días desde el 1-1-1970 en la fecha local del móvil.
static func hoy() -> int:
	if dia_forzado >= 0:
		return dia_forzado
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400)


## Semana (de lunes a domingo): el 1-1-1970 fue jueves.
static func semana_de(dia: int) -> int:
	return (dia + 3) / 7


static func cargar() -> void:
	if not _cargado:
		_cargado = true
		var c := ConfigFile.new()
		if c.load(RUTA) == OK:
			_dia = int(c.get_value("retos", "dia", -1))
			_semana = int(c.get_value("retos", "semana", -1))
			progreso = Dictionary(c.get_value("retos", "progreso", {}))
			completados = Array(c.get_value("retos", "completados", []))
			campeones_semana = Array(c.get_value("retos", "campeones", []))
	_al_dia()


## Si cambió el día o la semana, borra el progreso de esos retos.
static func _al_dia() -> void:
	var d := hoy()
	var s := semana_de(d)
	if d != _dia:
		_dia = d
		_borrar("diario:")
	if s != _semana:
		_semana = s
		_borrar("semanal:")
		campeones_semana = []


static func _borrar(prefijo: String) -> void:
	for k in progreso.keys():
		if str(k).begins_with(prefijo):
			progreso.erase(k)
	completados = completados.filter(func(k: Variant) -> bool: return not str(k).begins_with(prefijo))


## Pruebas: no tocar los archivos del jugador.
static var sin_disco := false


static func guardar() -> void:
	if sin_disco:
		return
	var c := ConfigFile.new()
	c.set_value("retos", "dia", _dia)
	c.set_value("retos", "semana", _semana)
	c.set_value("retos", "progreso", progreso)
	c.set_value("retos", "completados", completados)
	c.set_value("retos", "campeones", campeones_semana)
	c.save(RUTA)


## Elige `n` retos de `lista` con `semilla` (siempre los mismos para esa semilla).
static func _elegir(lista: Array, n: int, semilla: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 2654435761 + 97
	var resto := lista.duplicate()
	var elegidos: Array = []
	while elegidos.size() < n and not resto.is_empty():
		elegidos.append(resto.pop_at(rng.randi() % resto.size()))
	return elegidos


## Retos activos: [{clave, tipo, id, dato, meta, xp, texto, maximo}].
static func activos() -> Array:
	cargar()
	var lista: Array = []
	for r: Dictionary in _elegir(datos().get("diarios", []), DIARIOS, _dia):
		lista.append(_activo(r, "diario"))
	for r: Dictionary in _elegir(datos().get("semanales", []), SEMANALES, _semana + 100000):
		lista.append(_activo(r, "semanal"))
	return lista


static func _activo(r: Dictionary, tipo: String) -> Dictionary:
	var a := r.duplicate()
	a["tipo"] = tipo
	a["clave"] = "%s:%s" % [tipo, str(r["id"])]
	return a


static func valor(reto: Dictionary) -> int:
	if str(reto["dato"]) == "campeones_ganados":
		return campeones_semana.size()
	return int(progreso.get(reto["clave"], 0))


static func completado(reto: Dictionary) -> bool:
	return reto["clave"] in completados


static func texto(reto: Dictionary) -> String:
	return Textos.de_datos(reto.get("texto", "")) % int(reto["meta"])


## Suma una partida. `datos_partida` lleva los datos del jugador de este móvil
## (aciertos, dano, mayor, items, especiales, ultis, aciertos_viento) y del resultado
## (gano, campeon, dificil). Devuelve los retos que se acaban de completar, con su XP
## ya sumada al pase: [{texto, xp}].
static func sumar_partida(datos_partida: Dictionary) -> Array:
	cargar()
	var gano: bool = datos_partida.get("gano", false)
	var valores := datos_partida.duplicate()
	valores["partidas"] = 1
	valores["victorias"] = 1 if gano else 0
	valores["victorias_dificil"] = 1 if gano and datos_partida.get("dificil", false) else 0
	if gano and str(datos_partida.get("campeon", "")) != "" and not datos_partida["campeon"] in campeones_semana:
		campeones_semana.append(str(datos_partida["campeon"]))
	var hechos: Array = []
	for r: Dictionary in activos():
		if completado(r):
			continue
		var dato := str(r["dato"])
		if dato != "campeones_ganados":
			var v := int(valores.get(dato, 0))
			progreso[r["clave"]] = maxi(valor(r), v) if r.get("maximo", false) else valor(r) + v
		if valor(r) >= int(r["meta"]):
			completados.append(r["clave"])
			PaseBatalla.sumar_xp(int(r["xp"]))
			hechos.append({"texto": texto(r), "xp": int(r["xp"])})
	guardar()
	return hechos


## Horas que faltan para el cambio de día (para la pantalla de retos).
static func horas_hasta_manana() -> int:
	var t := Time.get_time_dict_from_system()
	return 24 - int(t["hour"])


static func dias_hasta_lunes() -> int:
	return 7 - (hoy() + 3) % 7


## Solo para pruebas.
static func reiniciar() -> void:
	_cargado = true
	_dia = -1
	_semana = -1
	progreso = {}
	completados = []
	campeones_semana = []
	_al_dia()
