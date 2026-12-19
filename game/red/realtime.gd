class_name RealtimeSupabase
extends Node
## Cliente mínimo de Supabase Realtime (protocolo Phoenix sobre WebSocket).
##
## Solo usa lo que el juego necesita y no toca la base de datos:
## - "broadcast": mensajes entre los jugadores de un canal (las entradas del turno).
## - "presence": quién está conectado a un canal (salas y emparejamiento rápido).
##
## Uso:
##   conectar(url, clave)                    → señal `conectado`
##   unirse("sala:ABCDE", "mi-id")           → señal `unido(canal)`
##   seguir("sala:ABCDE", {"rol": "..."})    → publica mi presencia
##   enviar("sala:ABCDE", "entradas", {...}) → los demás reciben `mensaje`
##
## Formato de los mensajes (Realtime v2, vsn 1.0.0): cada uno es un JSON con
## topic, event, payload, ref y join_ref. Los canales se llaman "realtime:<nombre>".

signal conectado
signal desconectado(motivo: String)
signal unido(canal: String)
signal error_canal(canal: String, motivo: String)
## Mensaje de "broadcast" de otro jugador.
signal mensaje(canal: String, evento: String, datos: Dictionary)
## Presencia completa del canal: {clave: [metas...]}, tras cada cambio.
signal presencia(canal: String, estado: Dictionary)

const LATIDO_S := 25.0

var _ws := WebSocketPeer.new()
var _clave: String = ""
var _ref: int = 0
var _abierto: bool = false
var _latido: float = 0.0
## canal → {"join_ref": String, "estado": Dictionary, "unido": bool}
var _canales: Dictionary = {}


## Abre la conexión. `url` es la del proyecto (https://<ref>.supabase.co) y `clave`
## la clave pública (anon/publishable). También acepta ws:// para el servidor de
## pruebas local.
func conectar(url: String, clave: String) -> Error:
	_clave = clave
	var base := url.strip_edges().trim_suffix("/")
	if base.begins_with("https://"):
		base = "wss://" + base.substr(8)
	elif base.begins_with("http://"):
		base = "ws://" + base.substr(7)
	var destino := "%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [base, clave.uri_encode()]
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	_abierto = false
	return _ws.connect_to_url(destino)


func esta_conectado() -> bool:
	return _abierto


func cerrar() -> void:
	for canal in _canales.keys():
		dejar(canal)
	_ws.close()
	_abierto = false
	_canales.clear()


## Se suscribe a un canal. `clave_presencia` identifica a este jugador en la presencia.
func unirse(canal: String, clave_presencia: String) -> void:
	var ref := _siguiente_ref()
	_canales[canal] = {"join_ref": ref, "estado": {}, "unido": false}
	_mandar({
		"topic": "realtime:" + canal,
		"event": "phx_join",
		"payload": {
			"config": {
				"broadcast": {"ack": false, "self": false},
				"presence": {"key": clave_presencia, "enabled": true},
				"postgres_changes": [],
				"private": false,
			},
			"access_token": _clave,
		},
		"ref": ref,
		"join_ref": ref,
	})


func dejar(canal: String) -> void:
	if not _canales.has(canal):
		return
	_mandar({"topic": "realtime:" + canal, "event": "phx_leave", "payload": {},
			"ref": _siguiente_ref(), "join_ref": _canales[canal]["join_ref"]})
	_canales.erase(canal)


## Publica (o actualiza) mi presencia en el canal.
func seguir(canal: String, meta: Dictionary) -> void:
	if not _canales.has(canal):
		return
	_mandar({"topic": "realtime:" + canal, "event": "presence",
			"payload": {"type": "presence", "event": "track", "payload": meta},
			"ref": _siguiente_ref(), "join_ref": _canales[canal]["join_ref"]})


## Manda un mensaje a los demás del canal (no vuelve a mí).
func enviar(canal: String, evento: String, datos: Dictionary) -> void:
	if not _canales.has(canal):
		return
	_mandar({"topic": "realtime:" + canal, "event": "broadcast",
			"payload": {"type": "broadcast", "event": evento, "payload": datos},
			"ref": _siguiente_ref(), "join_ref": _canales[canal]["join_ref"]})


func presencia_de(canal: String) -> Dictionary:
	return _canales[canal]["estado"] if _canales.has(canal) else {}


func _process(delta: float) -> void:
	_ws.poll()
	var estado := _ws.get_ready_state()
	if estado == WebSocketPeer.STATE_OPEN:
		if not _abierto:
			_abierto = true
			_latido = 0.0
			conectado.emit()
		while _ws.get_available_packet_count() > 0:
			_recibir(_ws.get_packet().get_string_from_utf8())
		_latido += delta
		if _latido >= LATIDO_S:
			_latido = 0.0
			_mandar({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": _siguiente_ref()})
	elif estado == WebSocketPeer.STATE_CLOSED and _abierto:
		_abierto = false
		desconectado.emit("%d %s" % [_ws.get_close_code(), _ws.get_close_reason()])


func _recibir(texto: String) -> void:
	var m: Variant = JSON.parse_string(texto)
	if not m is Dictionary:
		return
	var topic: String = str(m.get("topic", ""))
	var canal := topic.trim_prefix("realtime:")
	var evento: String = str(m.get("event", ""))
	var payload: Dictionary = m.get("payload", {}) if m.get("payload") is Dictionary else {}
	if not _canales.has(canal):
		return
	match evento:
		"phx_reply":
			if str(m.get("ref", "")) == str(_canales[canal]["join_ref"]) and not _canales[canal]["unido"]:
				if str(payload.get("status", "")) == "ok":
					_canales[canal]["unido"] = true
					unido.emit(canal)
				else:
					error_canal.emit(canal, JSON.stringify(payload.get("response", {})))
		"phx_error", "phx_close":
			error_canal.emit(canal, evento)
		"broadcast":
			var datos: Variant = payload.get("payload", {})
			mensaje.emit(canal, str(payload.get("event", "")), datos if datos is Dictionary else {})
		"presence_state":
			_canales[canal]["estado"] = _metas(payload)
			presencia.emit(canal, _canales[canal]["estado"])
		"presence_diff":
			var estado: Dictionary = _canales[canal]["estado"]
			var salidas: Dictionary = _metas(payload.get("leaves", {}))
			for clave in salidas:
				estado.erase(clave)
			var entradas: Dictionary = _metas(payload.get("joins", {}))
			for clave in entradas:
				estado[clave] = entradas[clave]
			presencia.emit(canal, estado)


## {clave: {"metas": [...]}} → {clave: [...]}
static func _metas(bruto: Variant) -> Dictionary:
	var salida := {}
	if not bruto is Dictionary:
		return salida
	for clave in bruto:
		var v: Variant = bruto[clave]
		if v is Dictionary and v.get("metas") is Array:
			salida[str(clave)] = v["metas"]
	return salida


func _mandar(m: Dictionary) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(m))


func _siguiente_ref() -> String:
	_ref += 1
	return str(_ref)
