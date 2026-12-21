class_name PersonajeRender
extends Node2D
## Dibuja a un personaje en combate a partir del estado de un `JugadorSim`. El dibujo
## en sí está en `DibujoPersonajes` (lo comparte con los retratos del menú); aquí se
## añaden la sombra, la guía de tiro, el escudo y el marcador de equipo.
##
## El origen del nodo está en los pies. Todo se dibuja mirando a la derecha y se
## voltea con `scale.x`. Animaciones (respirar, brasas) solo de decorado.

var jugador: JugadorSim
var es_activo: bool = false
var mostrar_guia: bool = false
## Aspecto (skin) del campeón: solo cambia el dibujo.
var aspecto: String = ""
var _t: float = 0.0
var _destello: float = 0.0
var _retroceso: float = 0.0
## Boca del arma en coordenadas del mundo (la última vez que se dibujó).
var boca_mundo: Vector2 = Vector2.ZERO
## Derribo (tras una ulti o un KO): segundos desde que cayó, o -1 si está de pie.
var _derribo: float = -1.0
## Si cayó para no levantarse (KO).
var _ko: bool = false

## Caminar: fase de la zancada, cuánto camina (0..1) y tiempo sin moverse.
var _paso: float = 0.0
var _andar: float = 0.0
var _quieto: float = 1.0
var _x_anterior: float = NAN
## Segundos desde el último disparo (-1 = ninguno reciente).
var _desde_disparo: float = -1.0
## Potencia que se está cargando (0..1), o -1. La pone la escena de juego.
var carga: float = -1.0
## Polvo de las pisadas, en coordenadas del mundo: {pos, t}.
var _polvo: Array[Dictionary] = []

## Px de juego que avanza el campeón en una zancada completa (dos pasos).
const ZANCADA := 30.0
const CAIDA := 0.35
const TUMBADO := 1.5
const LEVANTARSE := 0.45


func golpe() -> void:
	_destello = 1.0


## Cae de espaldas. Si `ko`, se queda tumbado, gris y con estrellas dando vueltas;
## si no, se levanta al rato.
func derribar(ko: bool) -> void:
	if _ko:
		return
	_ko = ko
	_derribo = 0.0


## Retroceso del arma al disparar (el fogonazo lo dibuja `Efectos`).
func disparo() -> void:
	_retroceso = 1.0
	_desde_disparo = 0.0


func _process(delta: float) -> void:
	_t += delta
	_destello = maxf(0.0, _destello - delta * 3.0)
	_retroceso = maxf(0.0, _retroceso - delta * 2.8)
	if _derribo >= 0.0:
		_derribo += delta
		if not _ko and _derribo > CAIDA + TUMBADO + LEVANTARSE:
			_derribo = -1.0
	# En KO el campeón se apaga a gris poco a poco (tinta todo su dibujo).
	var gris := clampf((_derribo - CAIDA) / 0.6, 0.0, 1.0) if _ko else 0.0
	self_modulate = Color.WHITE.lerp(Color(0.62, 0.6, 0.68, 0.92), gris)
	if _desde_disparo >= 0.0:
		_desde_disparo += delta
		if _desde_disparo > 1.0:
			_desde_disparo = -1.0
	if jugador:
		position = Vector2(jugador.x, jugador.y) / Fijo.ESCALA
		_animar_paso(delta)
	for p in _polvo:
		p["t"] = float(p["t"]) + delta
	_polvo = _polvo.filter(func(p: Dictionary) -> bool: return float(p["t"]) < 0.45)
	queue_redraw()


## La zancada avanza con la distancia andada (no con el tiempo), así los pies no
## patinan; al pararse, las piernas vuelven a su sitio poco a poco.
func _animar_paso(delta: float) -> void:
	if is_nan(_x_anterior):
		_x_anterior = position.x
	var dx := absf(position.x - _x_anterior)
	_x_anterior = position.x
	if dx > 0.05 and dx < 20.0 and not jugador.cayendo and jugador.vivo:
		var antes := sin(_paso)
		_paso += dx / ZANCADA * TAU
		_quieto = 0.0
		# Cada vez que un pie apoya (cambia el signo), una nube de polvo.
		if signf(antes) != signf(sin(_paso)):
			_polvo.append({"pos": position + Vector2(-8.0 * float(jugador.mirando), 0), "t": 0.0})
	else:
		_quieto += delta
	_andar = move_toward(_andar, 1.0 if _quieto < 0.12 else 0.0, delta * 7.0)
	if _andar <= 0.0:
		# Parado: la siguiente vez empieza con el pie trasero.
		_paso = 0.0


func _draw() -> void:
	if jugador == null:
		return
	var m := float(jugador.mirando)
	# Sombra en el suelo (no se voltea).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_elipse(Vector2(0, 1), Vector2(22, 5), Color(Paleta.ROCA_SOMBRA, 0.35))
	for p in _polvo:
		var k := float(p["t"]) / 0.45
		var c: Vector2 = p["pos"] - position
		for i in 3:
			var lado := float(i - 1)
			draw_circle(c + Vector2(lado * (4.0 + k * 10.0), -2.0 - k * 6.0 - absf(lado) * 1.0),
					2.5 + k * 4.0, Color(0.86, 0.8, 0.7, 0.55 * (1.0 - k)))
	var id: String = str(jugador.personaje.get("id", "brasa"))
	if not jugador.vivo and not _ko:
		# Muerto sin haber visto la caída (p. ej. al cargar): directamente tumbado.
		_ko = true
		_derribo = CAIDA + TUMBADO
	var tumbado := _tumbado()
	if tumbado > 0.0:
		_dibujar_derribado(id, m, tumbado)
		return
	DibujoPersonajes.transformar(self, Vector2.ZERO, 0.0, Vector2(m, 1.0))
	# El retroceso se suaviza con una curva: golpe seco y vuelta lenta.
	var pose := {"paso": _paso, "andar": _andar, "carga": carga, "disparo": _desde_disparo}
	var boca := DibujoPersonajes.dibujar(self, id, _t, float(jugador.angulo), _destello, m,
			_retroceso * _retroceso, aspecto, pose)
	boca_mundo = position + Vector2(boca.x * m, boca.y)
	var rad := deg_to_rad(float(jugador.angulo))
	var direccion := Vector2(cos(rad), -sin(rad))
	# Guía de apuntado: puntos en la dirección del disparo.
	if mostrar_guia:
		for k in 6:
			var d := 40.0 + k * 16.0
			draw_circle(boca + direccion * d, 3.2 - k * 0.3, Color(Paleta.CREMA_SOL, 0.9 - k * 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Escudo activo: burbuja que late.
	if jugador.escudo > 0:
		var r := 40.0 + sin(_t * 4.0) * 1.5
		draw_circle(Vector2(0, -26), r, Color(Paleta.CIELO_CLARO, 0.18))
		draw_arc(Vector2(0, -26), r, 0.0, TAU, 40, Color(Color.WHITE, 0.75), 2.5, true)
	# Marcador de equipo (no se voltea). Cirro es más alto por la vela.
	var alto := 92.0 if id == "cirro" else 78.0
	if DibujoPersonajes.pintados and RigCampeon.tiene(id):
		alto = RigCampeon.alto(id) + 14.0
	_marcador(Vector2(0, -alto + sin(_t * 3.0) * (3.0 if es_activo else 1.0)))


func _marcador(c: Vector2) -> void:
	var color := Paleta.equipo(jugador.equipo)
	var r := 9.0 if es_activo else 7.0
	if jugador.equipo == 0:
		draw_circle(c, r + 2.5, Color.WHITE)
		draw_circle(c, r, color)
	else:
		var rombo := PackedVector2Array([c + Vector2(0, -r - 3), c + Vector2(r + 3, 0),
				c + Vector2(0, r + 3), c + Vector2(-r - 3, 0)])
		draw_colored_polygon(rombo, Color.WHITE)
		var interior := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0),
				c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(interior, color)
	if es_activo:
		# Flechita que apunta al personaje.
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5, r + 6), c + Vector2(5, r + 6),
				c + Vector2(0, r + 12)]), Color.WHITE)


## Cuánto está tumbado (0 de pie, 1 en el suelo), con un rebote al caer.
func _tumbado() -> float:
	if _derribo < 0.0:
		return 0.0
	if _derribo < CAIDA:
		var k := _derribo / CAIDA
		return k * k
	if _ko or _derribo < CAIDA + TUMBADO:
		# Rebote corto justo después de tocar el suelo.
		var r := _derribo - CAIDA
		return 1.0 - maxf(0.0, sin(r * 14.0)) * exp(-r * 6.0) * 0.18
	return 1.0 - clampf((_derribo - CAIDA - TUMBADO) / LEVANTARSE, 0.0, 1.0)


## El campeón cae de espaldas girando sobre los pies. En KO se queda gris; mientras
## está en el suelo le dan vueltas unas estrellas pintadas sobre la cabeza.
func _dibujar_derribado(id: String, m: float, k: float) -> void:
	var giro := -m * k * 1.45
	DibujoPersonajes.transformar(self, Vector2(0, -2.0 * k), giro, Vector2(m, 1.0))
	DibujoPersonajes.dibujar(self, id, _t * (0.2 if _ko else 1.0), 10.0, 0.0, m, 0.0, aspecto)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if k < 0.9:
		return
	var alto := 60.0
	if DibujoPersonajes.pintados and RigCampeon.tiene(id):
		alto = RigCampeon.alto(id) * 0.75
	var cabeza := Vector2(0, -alto).rotated(giro) + Vector2(0, -16)
	var estrella: Texture2D = _estrella()
	if estrella == null:
		return
	# Tres estrellas en órbita aplastada; en KO giran más despacio y se apagan.
	var apagado := 1.0 - clampf((_derribo - CAIDA - 2.5) / 1.0, 0.0, 1.0) if _ko else 1.0
	for i in 3:
		var a := _t * (3.0 if not _ko else 1.8) + i * TAU / 3.0
		var p := cabeza + Vector2(cos(a) * 20.0, sin(a) * 6.0)
		var lado := 15.0 + sin(a) * 3.0
		draw_texture_rect(estrella, Rect2(p - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
				Color(1, 1, 1, apagado))


static var _tex_estrella: Texture2D = null


static func _estrella() -> Texture2D:
	if _tex_estrella == null and ResourceLoader.exists("res://assets/efectos/ulti/estrella.png"):
		_tex_estrella = load("res://assets/efectos/ulti/estrella.png")
	return _tex_estrella


func _dibujar_escombros() -> void:
	for p in [Vector2(-12, -6), Vector2(4, -8), Vector2(14, -5), Vector2(-2, -15)]:
		draw_circle(p, 9.0, Paleta.TINTA)
		draw_circle(p, 7.5, Paleta.ROCA_SOMBRA.lerp(Paleta.ROCA, 0.4))


func _elipse(c: Vector2, radios: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		puntos.append(c + Vector2(cos(a) * radios.x, sin(a) * radios.y))
	draw_colored_polygon(puntos, color)
