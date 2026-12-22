class_name SalaOnline
extends Node
## Salas online sobre Supabase Realtime: crear una sala con código, unirse con un
## código o buscar rival con el emparejamiento rápido. No usa tablas: todo va por
## canales de "broadcast" y "presence", así que no hay que crear nada en la base.
##
## Canales (con el prefijo `PREFIJO` para no chocar con otros juegos del proyecto):
##   skyfire:emparejamiento   presencia de quien busca rival
##   skyfire:clasificatoria   igual, para partidas clasificatorias (con sus puntos)
##   skyfire:sala:<CÓDIGO>    los dos jugadores de una sala
##
## Saludo en la sala:
##   invitado → "hola"   {personaje, aspecto, version, puntos}
##   anfitrión → "inicio" {semilla, mapa, personajes, aspectos, version, puntos}
## (puntos: los de liga, para que cada uno calcule su cambio en la clasificatoria)
## (el aspecto es la skin: solo cosmético, no entra en la simulación ni en el hash)   (o "llena" / "version")
## Durante la partida:
##   "entradas" {hasta, entradas}   (Lockstep)
##   "control"  {turno, hash}
##   "reenviar" {desde}              (me faltan entradas desde ese tick)
##   "adios"    {}                  (se rinde o sale)

signal estado(texto: String)
## La partida puede empezar. `config` = {semilla, mapa, personajes, local}.
signal empezar(config: Dictionary)
signal mensaje_partida(evento: String, datos: Dictionary)
signal rival_se_fue
## Se cayó MI conexión a mitad de partida (no es una victoria).
signal conexion_perdida
signal fallo(motivo: String)

const PREFIJO := "skyfire:"
## Versión del protocolo: dos móviles con versiones distintas no juegan juntos.
## v2 (0.7.3): el saludo y el inicio llevan los potenciadores elegidos.
## v3 (0.9.0): los mundos tienen mecánica propia (cristales, ráfagas, lava) en la simulación.
const VERSION := 3
## Letras del código (sin 0/O ni 1/I/L, que se confunden).
const ALFABETO := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const LARGO_CODIGO := 5

enum Modo { NADA, CREAR, UNIRSE, RAPIDA, CLASIFICATORIA }

var rt: RealtimeSupabase
var mi_id: String = ""
var personaje: String = "brasa"
var codigo: String = ""
var modo: Modo = Modo.NADA
var en_partida: bool = false
## Id de presencia del rival dentro de la sala.
var _rival: String = ""
var _rng := RandomNumberGenerator.new()
var _invite_enviado: bool = false
## Última configuración de "inicio" (se repite si el invitado vuelve a saludar).
var _inicio: Dictionary = {}
## El invitado repite "hola" cada pocos segundos hasta recibir "inicio" (por si el
## anfitrión aún no había entrado a la sala).
var _reintento: float = 0.0
var _sala_unida: bool = false
## La sala viene del emparejamiento clasificatorio (cuenta para la liga).
var es_clasificatoria: bool = false
var _puntos_rival: int = Clasificatoria.INICIAL


## Se prepara al crearse (no en _ready) para poder usarla nada más instanciarla.
func _init() -> void:
	_rng.randomize()
	mi_id = "%08x%04x" % [_rng.randi(), _rng.randi() & 0xFFFF]
	rt = RealtimeSupabase.new()
	add_child(rt)
	rt.conectado.connect(_al_conectar)
	rt.desconectado.connect(func(motivo: String) -> void:
		if en_partida:
			conexion_perdida.emit()
		fallo.emit(Textos.t("ONLINE_SIN_CONEXION") + " (" + motivo + ")"))
	rt.unido.connect(_al_unirse)
	rt.error_canal.connect(func(canal: String, motivo: String) -> void:
		fallo.emit("%s: %s" % [canal, motivo]))
	rt.mensaje.connect(_al_mensaje)
	rt.presencia.connect(_al_cambiar_presencia)


## Configuración del servidor (data/online.json): {"url": ..., "clave": ...}.
static func configuracion() -> Dictionary:
	if Engine.has_meta("online_config"):
		return Engine.get_meta("online_config")
	return Datos.cargar("res://data/online.json")


func crear_sala() -> void:
	modo = Modo.CREAR
	codigo = _codigo_nuevo()
	_conectar()


func unirse_a(p_codigo: String) -> void:
	modo = Modo.UNIRSE
	codigo = p_codigo.strip_edges().to_upper()
	_conectar()


func partida_rapida() -> void:
	modo = Modo.RAPIDA
	es_clasificatoria = false
	_invite_enviado = false
	_conectar()


## Busca rival para una partida clasificatoria (empareja por puntos de liga).
func clasificatoria() -> void:
	modo = Modo.CLASIFICATORIA
	es_clasificatoria = true
	_invite_enviado = false
	_conectar()


func _canal_emparejamiento() -> String:
	return PREFIJO + ("clasificatoria" if es_clasificatoria else "emparejamiento")


func cancelar() -> void:
	if codigo != "" and en_partida:
		enviar("adios", {})
	rt.cerrar()
	modo = Modo.NADA
	en_partida = false
	_sala_unida = false
	_rival = ""
	_inicio = {}


func enviar(evento: String, datos: Dictionary) -> void:
	rt.enviar(_canal_sala(), evento, datos)


func _conectar() -> void:
	var conf := configuracion()
	if str(conf.get("url", "")) == "" or str(conf.get("clave", "")) == "":
		fallo.emit(Textos.t("ONLINE_SIN_CONFIG"))
		return
	estado.emit(Textos.t("ONLINE_CONECTANDO"))
	if rt.esta_conectado():
		_al_conectar()
		return
	var err := rt.conectar(str(conf["url"]), str(conf["clave"]))
	if err != OK:
		fallo.emit(Textos.t("ONLINE_SIN_CONEXION"))


func _al_conectar() -> void:
	match modo:
		Modo.CREAR, Modo.UNIRSE:
			rt.unirse(_canal_sala(), mi_id)
		Modo.RAPIDA, Modo.CLASIFICATORIA:
			rt.unirse(_canal_emparejamiento(), mi_id)


func _al_unirse(canal: String) -> void:
	if canal == _canal_emparejamiento():
		Clasificatoria.cargar()
		rt.seguir(canal, {"id": mi_id, "version": VERSION, "puntos": Clasificatoria.puntos})
		estado.emit(Textos.t("ONLINE_BUSCANDO"))
		return
	if canal != _canal_sala():
		return
	var anfitrion := modo == Modo.CREAR
	_sala_unida = true
	_reintento = 0.0
	rt.seguir(canal, {"id": mi_id, "anfitrion": anfitrion})
	if anfitrion:
		estado.emit(Textos.t("ONLINE_ESPERANDO", [codigo]))
	else:
		estado.emit(Textos.t("ONLINE_SALUDANDO"))
		rt.enviar(canal, "hola", {"id": mi_id, "personaje": personaje,
				"aspecto": Config.aspecto(personaje), "version": VERSION,
				"potenciadores": Partida.potenciadores_validos(Config.potenciadores),
				"cosmeticos": Cosmeticos.perfil(),
				"puntos": Clasificatoria.puntos})


func _al_cambiar_presencia(canal: String, presentes: Dictionary) -> void:
	if canal == _canal_emparejamiento():
		_emparejar(presentes)
	elif canal == _canal_sala() and en_partida and _rival != "" and not presentes.has(_rival):
		rival_se_fue.emit()


## Emparejamiento rápido: entre quienes buscan, el de id menor invita al siguiente.
## Así los dos deciden lo mismo sin servidor propio.
func _emparejar(presentes: Dictionary) -> void:
	if _invite_enviado:
		return
	var otros: Array[String] = []
	for clave in presentes:
		var metas: Array = presentes[clave]
		var compatible: bool = not metas.is_empty() and int(metas[0].get("version", -1)) == VERSION
		if str(clave) != mi_id and compatible:
			otros.append(str(clave))
	otros.sort()
	var pareja := ""
	if es_clasificatoria:
		pareja = _pareja_por_puntos(presentes, otros)
	elif not otros.is_empty():
		pareja = otros[0]
	if pareja == "" or mi_id > pareja:
		return
	# Soy el menor de la pareja: invito al otro y creo su sala.
	_invite_enviado = true
	var nuevo := _codigo_nuevo()
	rt.enviar(_canal_emparejamiento(), "invitacion", {"para": pareja, "codigo": nuevo})
	rt.dejar(_canal_emparejamiento())
	modo = Modo.CREAR
	codigo = nuevo
	_sala_unida = false
	rt.unirse(_canal_sala(), mi_id)


## Clasificatoria: todos los que buscan (yo incluido) se ordenan por puntos y se
## emparejan de dos en dos (1.º con 2.º, 3.º con 4.º…). Todos ven la misma lista, así
## que todos deciden las mismas parejas sin servidor. Devuelve mi pareja ("" si no hay).
func _pareja_por_puntos(presentes: Dictionary, otros: Array[String]) -> String:
	var lista: Array = [[Clasificatoria.puntos, mi_id]]
	for id in otros:
		var metas: Array = presentes[id]
		lista.append([int(metas[0].get("puntos", Clasificatoria.INICIAL)), id])
	lista.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] if a[0] != b[0] else str(a[1]) < str(b[1]))
	for i in range(0, lista.size() - 1, 2):
		if lista[i][1] == mi_id:
			return str(lista[i + 1][1])
		if lista[i + 1][1] == mi_id:
			return str(lista[i][1])
	return ""


func _al_mensaje(canal: String, evento: String, datos: Dictionary) -> void:
	if canal == _canal_emparejamiento():
		if evento == "invitacion" and str(datos.get("para", "")) == mi_id and not _invite_enviado:
			_invite_enviado = true
			rt.dejar(canal)
			modo = Modo.UNIRSE
			codigo = str(datos.get("codigo", ""))
			_sala_unida = false
			rt.unirse(_canal_sala(), mi_id)
		return
	if canal != _canal_sala():
		return
	match evento:
		"hola":
			if modo != Modo.CREAR:
				return
			if str(datos.get("id", "")) == _rival and not _inicio.is_empty():
				rt.enviar(canal, "inicio", _inicio)
				return
			if en_partida or _rival != "":
				rt.enviar(canal, "llena", {"para": str(datos.get("id", ""))})
				return
			if int(datos.get("version", -1)) != VERSION:
				rt.enviar(canal, "version", {"para": str(datos.get("id", ""))})
				return
			_rival = str(datos.get("id", ""))
			_puntos_rival = int(datos.get("puntos", Clasificatoria.INICIAL))
			var rival_pj := str(datos.get("personaje", "brasa"))
			if not rival_pj in Datos.PERSONAJES:
				rival_pj = "brasa"
			var config := {
				"semilla": _rng.randi() & 0x7FFFFFFF,
				"mapa": Datos.MAPAS[_rng.randi() % Datos.MAPAS.size()],
				"personajes": [personaje, rival_pj],
				"aspectos": [Config.aspecto(personaje),
						Aspectos.validar(rival_pj, str(datos.get("aspecto", Aspectos.ORIGINAL)))],
				"potenciadores": [Partida.potenciadores_validos(Config.potenciadores),
						Partida.potenciadores_validos(datos.get("potenciadores", []))],
				# Cosméticos (v0.7.5): solo se ven, no cambian la partida, así que no
				# suben la versión del protocolo (un cliente viejo los ignora).
				"cosmeticos": [Cosmeticos.perfil(), Cosmeticos.validar(datos.get("cosmeticos", {}))],
				"version": VERSION,
				"para": _rival,
				"puntos": Clasificatoria.puntos,
			}
			_inicio = config
			rt.enviar(canal, "inicio", config)
			_empezar(config, 0)
		"inicio":
			if modo != Modo.UNIRSE or str(datos.get("para", "")) != mi_id or en_partida:
				return
			_rival = "anfitrion"
			_puntos_rival = int(datos.get("puntos", Clasificatoria.INICIAL))
			# El id de presencia del anfitrión: el otro de la sala.
			for clave in rt.presencia_de(canal):
				if str(clave) != mi_id:
					_rival = str(clave)
			_empezar(datos, 1)
		"llena", "version":
			if str(datos.get("para", "")) == mi_id:
				fallo.emit(Textos.t("ONLINE_SALA_LLENA") if evento == "llena" else Textos.t("ONLINE_VERSION"))
		"adios":
			if en_partida:
				rival_se_fue.emit()
		_:
			if en_partida:
				mensaje_partida.emit(evento, datos)


func _process(delta: float) -> void:
	if modo == Modo.UNIRSE and _sala_unida and not en_partida:
		_reintento += delta
		if _reintento >= 2.0:
			_reintento = 0.0
			rt.enviar(_canal_sala(), "hola", {"id": mi_id, "personaje": personaje,
					"aspecto": Config.aspecto(personaje), "version": VERSION,
				"potenciadores": Partida.potenciadores_validos(Config.potenciadores),
				"cosmeticos": Cosmeticos.perfil(),
				"puntos": Clasificatoria.puntos})


func _empezar(datos: Dictionary, local: int) -> void:
	en_partida = true
	var ids: Array[String] = []
	for id in datos.get("personajes", ["brasa", "brasa"]):
		ids.append(str(id))
	empezar.emit({"semilla": int(datos.get("semilla", 1)), "mapa": str(datos.get("mapa", Datos.MAPAS[0])),
			"personajes": ids, "local": local, "aspectos": datos.get("aspectos", []),
			"potenciadores": datos.get("potenciadores", []),
			"cosmeticos": datos.get("cosmeticos", []),
			"clasificatoria": es_clasificatoria, "puntos_rival": _puntos_rival})


func _canal_sala() -> String:
	return PREFIJO + "sala:" + codigo


func _codigo_nuevo() -> String:
	var c := ""
	for i in LARGO_CODIGO:
		c += ALFABETO[_rng.randi() % ALFABETO.length()]
	return c
