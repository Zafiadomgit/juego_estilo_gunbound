class_name PersonajeRender
extends Node2D
## Dibuja a Brasa (gólem de lava) en vectorial, a partir del estado de un
## `JugadorSim`. La silueta oficial es la del gólem de la escena B
## (docs/arte/conceptos-brasa-hud.md): roca redondeada, grietas de magma y un
## cañón-brazo con la boca incandescente.
##
## El origen del nodo está en los pies. Todo se dibuja mirando a la derecha y se
## voltea con `scale.x`. Animaciones (respirar, brasas) solo de decorado.

var jugador: JugadorSim
var es_activo: bool = false
var mostrar_guia: bool = false
var _t: float = 0.0
var _destello: float = 0.0


func golpe() -> void:
	_destello = 1.0


func _process(delta: float) -> void:
	_t += delta
	_destello = maxf(0.0, _destello - delta * 3.0)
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
	var respiro := sin(_t * 2.4) * 1.2
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(m, 1.0))
	var roca := Paleta.ROCA.lerp(Color.WHITE, _destello * 0.6)
	var roca_clara := Paleta.ROCA.lerp(Paleta.CREMA_SOL, 0.22).lerp(Color.WHITE, _destello * 0.6)
	var oscura := Paleta.ROCA_SOMBRA
	var tinta := Paleta.TINTA
	# Piernas.
	_capsula(Vector2(-10, -12), Vector2(-10, -2), 6.5, oscura, tinta)
	_capsula(Vector2(9, -12), Vector2(9, -2), 6.5, oscura, tinta)
	# Brazo trasero (corto, apoyado).
	_capsula(Vector2(-16, -30 + respiro), Vector2(-22, -16 + respiro), 6.0, oscura, tinta)
	# Cuerpo: dos bolas de roca con contorno.
	var cuerpo := Vector2(0, -26 + respiro)
	draw_circle(cuerpo, 21.5, tinta)
	draw_circle(cuerpo + Vector2(-5, -9), 15.5, tinta)
	draw_circle(cuerpo, 19.5, roca)
	draw_circle(cuerpo + Vector2(-5, -9), 13.5, roca)
	draw_circle(cuerpo + Vector2(-8, -12), 7.0, roca_clara)
	# Grieta de magma en el pecho, con brillo.
	var brillo := 0.55 + 0.25 * sin(_t * 3.1)
	var grieta := PackedVector2Array([cuerpo + Vector2(-4, -12), cuerpo + Vector2(1, -5),
			cuerpo + Vector2(-3, 1), cuerpo + Vector2(3, 8), cuerpo + Vector2(0, 14)])
	draw_polyline(grieta, Color(Paleta.MAGMA, 0.35 * brillo), 7.0, true)
	draw_polyline(grieta, Paleta.MAGMA, 2.6, true)
	draw_polyline(PackedVector2Array([cuerpo + Vector2(1, -5), cuerpo + Vector2(9, -8)]), Paleta.MAGMA, 2.0, true)
	# Cabeza y ojos.
	var cabeza := cuerpo + Vector2(8, -19)
	draw_circle(cabeza, 11.5, tinta)
	draw_circle(cabeza, 9.5, roca)
	draw_circle(cabeza + Vector2(-3, -3), 4.0, roca_clara)
	var ojo := Paleta.ORO_ATARDECER.lerp(Paleta.MAGMA, 0.3)
	draw_circle(cabeza + Vector2(4, 0), 3.4, Color(Paleta.MAGMA, 0.35))
	draw_circle(cabeza + Vector2(4, 0), 2.0, ojo)
	draw_circle(cabeza + Vector2(-1, 0), 1.7, ojo)
	# Cañón-brazo orientado al ángulo de tiro.
	var rad := deg_to_rad(float(jugador.angulo))
	var hombro := cuerpo + Vector2(6, 2)
	var direccion := Vector2(cos(rad), -sin(rad))
	var boca := hombro + direccion * 26.0
	_capsula(hombro, boca, 7.5, oscura, tinta)
	draw_circle(boca, 6.5, tinta)
	draw_circle(boca, 5.0, Color(Paleta.MAGMA, 0.4 + 0.2 * brillo))
	draw_circle(boca, 3.0, Paleta.ORO_ATARDECER)
	# Brasas que suben de la cabeza.
	for k in 3:
		var fase := fmod(_t * 0.7 + k * 0.33, 1.0)
		var p := cabeza + Vector2(-4 + k * 4 + sin(_t * 2.0 + k) * 2.0, -8 - fase * 22.0)
		draw_circle(p, 1.8 * (1.0 - fase), Color(Paleta.MAGMA, 1.0 - fase))
	# Guía de apuntado: puntos en la dirección del disparo.
	if mostrar_guia:
		for k in 6:
			var d := 40.0 + k * 16.0
			draw_circle(boca + direccion * d, 3.2 - k * 0.3, Color(Paleta.CREMA_SOL, 0.9 - k * 0.12))
	# Marcador de equipo (no se voltea).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_marcador(Vector2(0, -78 + sin(_t * 3.0) * (3.0 if es_activo else 1.0)))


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


func _capsula(a: Vector2, b: Vector2, r: float, relleno: Color, contorno: Color) -> void:
	draw_line(a, b, contorno, r * 2.0 + 3.0)
	draw_circle(a, r + 1.5, contorno)
	draw_circle(b, r + 1.5, contorno)
	draw_line(a, b, relleno, r * 2.0)
	draw_circle(a, r, relleno)
	draw_circle(b, r, relleno)


func _elipse(c: Vector2, radios: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		puntos.append(c + Vector2(cos(a) * radios.x, sin(a) * radios.y))
	draw_colored_polygon(puntos, color)
