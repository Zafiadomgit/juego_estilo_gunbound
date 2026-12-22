class_name Lockstep
extends RefCounted
## Sincronización de una partida online por entradas ("lockstep" por turnos).
##
## La simulación es determinista: si los dos móviles aplican las mismas entradas en
## los mismos ticks, llegan al mismo estado. Por eso por la red solo viajan las
## entradas del jugador que tiene el turno, nunca el estado.
##
## Reglas:
## - Mientras le toca apuntar al jugador LOCAL, este móvil avanza solo y va guardando
##   sus entradas. Cada `TICKS_POR_PAQUETE` ticks (y en cuanto dispara o se acaba su
##   fase de apuntar) manda un paquete {"desde", "hasta", "entradas": [[tick, entrada]...]}.
##   Confirma que entre "desde" y "hasta" no hubo otras entradas. Los paquetes se
##   aplican en orden: si llega uno adelantado, espera a que llegue el que falta.
## - Mientras le toca apuntar al RIVAL, este móvil solo avanza un tick si el rival ya
##   lo confirmó; si no, espera (la pantalla se queda quieta un instante).
## - En las demás fases (vuelo, asentado) nadie mete entradas: los dos avanzan solos.
## - Al empezar cada turno se compara el hash del estado ("control") para detectar una
##   desincronización.

const TICKS_POR_PAQUETE := 6

## Id del jugador de este móvil en la partida (0 = anfitrión, 1 = invitado).
var local: int = 0
## Último tick confirmado por el rival (sus entradas hasta ese tick ya están aquí).
var confirmado_rival: int = 0
## Entradas del rival por tick.
var _entradas_rival: Dictionary = {}
## Paquetes del rival que llegaron antes de tiempo, por su "desde".
var _adelantados: Dictionary = {}
## Entradas locales aún sin mandar, y desde qué tick empezó el paquete.
var _pendientes: Array = []
var _ultimo_enviado: int = 0
## Paquetes ya mandados, para repetirlos si al rival le faltó alguno.
var _enviados: Array[Dictionary] = []
const MAX_GUARDADOS := 600
## Hashes de control: turno → hash (los míos y los del rival).
var _hash_local: Dictionary = {}
var _hash_rival: Dictionary = {}
var desincronizado: bool = false


func _init(p_local: int) -> void:
	local = p_local


## ¿Este tick lo decide el jugador local? (le toca y está apuntando)
func turno_local(p: Partida) -> bool:
	return p.fase == Partida.Fase.APUNTAR and p.activo == local


## ¿Puede avanzar la partida un tick ahora mismo?
func puede_avanzar(p: Partida) -> bool:
	if p.fase != Partida.Fase.APUNTAR or p.activo == local:
		return true
	return confirmado_rival >= p.tick + 1


## Entrada que se aplicará en el próximo tick cuando apunta el rival.
func entrada_rival(p: Partida) -> Dictionary:
	var e: Variant = _entradas_rival.get(p.tick + 1, {})
	_entradas_rival.erase(p.tick + 1)
	return e if e is Dictionary else {}


## Guarda la entrada local del tick que se acaba de simular. Devuelve un paquete
## para mandar (o {} si todavía no toca).
func registrar_local(tick: int, entrada: Dictionary, sigue_apuntando: bool) -> Dictionary:
	if not entrada.is_empty():
		_pendientes.append([tick, entrada])
	var urgente: bool = entrada.has("disparar") or not sigue_apuntando
	if urgente or tick - _ultimo_enviado >= TICKS_POR_PAQUETE:
		var paquete := {"desde": _ultimo_enviado + 1, "hasta": tick, "entradas": _pendientes.duplicate()}
		_pendientes.clear()
		_ultimo_enviado = tick
		_enviados.append(paquete)
		if _enviados.size() > MAX_GUARDADOS:
			_enviados.pop_front()
		return paquete
	return {}


## Llamar al empezar cada turno local o remoto: anota el hash para compararlo.
func control_local(turno: int, hash_estado: int) -> Dictionary:
	_hash_local[turno] = hash_estado
	_comparar(turno)
	return {"turno": turno, "hash": hash_estado}


func recibir_control(datos: Dictionary) -> void:
	var turno: int = int(datos.get("turno", -1))
	_hash_rival[turno] = int(datos.get("hash", 0))
	_comparar(turno)


## Paquetes míos que cubren del tick `desde` en adelante (el rival los pide si los perdió).
func paquetes_desde(desde: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for paquete in _enviados:
		if int(paquete["hasta"]) >= desde:
			lista.append(paquete)
	return lista


func recibir_paquete(datos: Dictionary) -> void:
	# Un paquete repetido que ya se aplicó no se guarda.
	if int(datos.get("hasta", 0)) <= confirmado_rival:
		return
	_adelantados[int(datos.get("desde", 0))] = datos
	# Aplica en orden todos los paquetes que ya encajan.
	while _adelantados.has(confirmado_rival + 1):
		var paquete: Dictionary = _adelantados[confirmado_rival + 1]
		_adelantados.erase(confirmado_rival + 1)
		for par in paquete.get("entradas", []):
			if par is Array and par.size() == 2 and par[1] is Dictionary:
				_entradas_rival[int(par[0])] = _normalizar(par[1])
		confirmado_rival = maxi(confirmado_rival, int(paquete.get("hasta", 0)))


func _comparar(turno: int) -> void:
	if _hash_local.has(turno) and _hash_rival.has(turno):
		if int(_hash_local[turno]) != int(_hash_rival[turno]):
			desincronizado = true


## JSON convierte los enteros en float: la simulación los quiere enteros.
static func _normalizar(e: Dictionary) -> Dictionary:
	var salida := {}
	for clave in e:
		var v: Variant = e[clave]
		if v is float:
			salida[clave] = int(v)
		else:
			salida[clave] = v
	return salida
