class_name Efectos
extends Node2D
## Proyectiles, estelas, explosiones, escombros y números de daño.
## Los proyectiles se leen de la simulación; el resto son efectos visuales que
## nacen de los eventos (no influyen en la partida).

var partida: Partida
var fuente: Font

var _estelas: Array[Dictionary] = []
var _explosiones: Array[Dictionary] = []
var _particulas: Array[Dictionary] = []
var _textos: Array[Dictionary] = []
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


func explosion(pos: Vector2, radio: float) -> void:
	_explosiones.append({"pos": pos, "radio": radio, "t": 0.0})
	for i in int(radio * 0.6) + 8:
		var a := _rng.randf_range(PI * 1.05, PI * 1.95)  # Sobre todo hacia arriba.
		var v := _rng.randf_range(120.0, 380.0) * (radio / 46.0)
		_particulas.append({
			"pos": pos, "vel": Vector2(cos(a), sin(a)) * v, "vida": _rng.randf_range(0.5, 1.1),
			"t": 0.0, "r": _rng.randf_range(2.0, 4.5),
			"color": [Paleta.ROCA, Paleta.ROCA_SOMBRA, Paleta.MUSGO, Paleta.MAGMA][_rng.randi() % 4],
		})


func texto(pos: Vector2, cadena: String, color: Color) -> void:
	_textos.append({"pos": pos, "texto": cadena, "color": color, "t": 0.0})


func _process(delta: float) -> void:
	_t += delta
	# Estela: guarda la posición de cada proyectil activo.
	if partida:
		for p in partida.proyectiles:
			if p.activo:
				_estelas.append({"pos": Vector2(p.x, p.y) / Fijo.ESCALA, "t": 0.0,
						"especial": p.tipo == "especial"})
	for e in _estelas:
		e["t"] += delta
	_estelas = _estelas.filter(func(e: Dictionary) -> bool: return e["t"] < 0.45)
	for e in _explosiones:
		e["t"] += delta
	_explosiones = _explosiones.filter(func(e: Dictionary) -> bool: return e["t"] < 0.6)
	for p in _particulas:
		p["t"] += delta
		p["vel"] += Vector2(0, 900.0) * delta
		p["pos"] += p["vel"] * delta
	_particulas = _particulas.filter(func(p: Dictionary) -> bool: return p["t"] < p["vida"])
	for t in _textos:
		t["t"] += delta
	_textos = _textos.filter(func(t: Dictionary) -> bool: return t["t"] < 1.4)
	queue_redraw()


func _draw() -> void:
	for e in _estelas:
		var k: float = 1.0 - e["t"] / 0.45
		var r := (4.0 if e["especial"] else 6.0) * k
		draw_circle(e["pos"], r, Color(Paleta.MAGMA.lerp(Paleta.ORO_ATARDECER, 1.0 - k), 0.55 * k))
	if partida:
		for p in partida.proyectiles:
			if p.activo:
				_dibujar_bola(Vector2(p.x, p.y) / Fijo.ESCALA, 6.0 if p.tipo == "especial" else 9.0)
	for e in _explosiones:
		var k: float = e["t"] / 0.6
		var r: float = e["radio"] * (0.6 + k * 0.8)
		draw_circle(e["pos"], r, Color(Paleta.CREMA_SOL, 0.55 * (1.0 - k)))
		draw_circle(e["pos"], r * 0.7, Color(Paleta.ORO_ATARDECER, 0.7 * (1.0 - k)))
		draw_circle(e["pos"], r * 0.45 * (1.0 - k), Color(Paleta.MAGMA, 0.9))
		draw_arc(e["pos"], r * 1.1, 0.0, TAU, 40, Color(Color.WHITE, 0.6 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
	for p in _particulas:
		var k: float = 1.0 - p["t"] / p["vida"]
		draw_circle(p["pos"], p["r"] * (0.5 + 0.5 * k), Color(p["color"], k))
	if fuente:
		for t in _textos:
			var k: float = t["t"] / 1.4
			var pos: Vector2 = t["pos"] + Vector2(0, -40.0 * k)
			var alfa := 1.0 - maxf(0.0, k - 0.6) / 0.4
			var tam := 30
			var ancho := fuente.get_string_size(t["texto"], HORIZONTAL_ALIGNMENT_CENTER, -1, tam).x
			draw_string_outline(fuente, pos - Vector2(ancho / 2.0, 0), t["texto"],
					HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(Paleta.TINTA, alfa))
			draw_string(fuente, pos - Vector2(ancho / 2.0, 0), t["texto"],
					HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(t["color"], alfa))


func _dibujar_bola(c: Vector2, r: float) -> void:
	var pulso := 1.0 + 0.12 * sin(_t * 30.0)
	draw_circle(c, r * 2.0 * pulso, Color(Paleta.MAGMA, 0.25))
	draw_circle(c, r + 1.5, Paleta.TINTA)
	draw_circle(c, r, Paleta.MAGMA)
	draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.45, Paleta.ORO_ATARDECER)
