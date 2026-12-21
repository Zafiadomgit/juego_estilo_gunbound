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


func golpe() -> void:
	_destello = 1.0


## Retroceso del arma al disparar (el fogonazo lo dibuja `Efectos`).
func disparo() -> void:
	_retroceso = 1.0


func _process(delta: float) -> void:
	_t += delta
	_destello = maxf(0.0, _destello - delta * 3.0)
	_retroceso = maxf(0.0, _retroceso - delta * 4.0)
	if jugador:
		position = Vector2(jugador.x, jugador.y) / Fijo.ESCALA
	queue_redraw()


func _draw() -> void:
	if jugador == null:
		return
	var m := float(jugador.mirando)
	# Sombra en el suelo (no se voltea).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_elipse(Vector2(0, 1), Vector2(22, 5), Color(Paleta.ROCA_SOMBRA, 0.35))
	if not jugador.vivo:
		_dibujar_escombros()
		return
	DibujoPersonajes.transformar(self, Vector2.ZERO, 0.0, Vector2(m, 1.0))
	var id: String = str(jugador.personaje.get("id", "brasa"))
	# El retroceso se suaviza con una curva: golpe seco y vuelta lenta.
	var boca := DibujoPersonajes.dibujar(self, id, _t, float(jugador.angulo), _destello, m,
			_retroceso * _retroceso, aspecto)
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
