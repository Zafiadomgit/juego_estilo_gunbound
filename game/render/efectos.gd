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
## Anillos que se expanden (ráfaga, escudo, curación).
var _anillos: Array[Dictionary] = []
## Fogonazos en la boca del arma al disparar (aparte de la pose del campeón).
var _fogonazos: Array[Dictionary] = []
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


## `tipo` es el tipo de proyectil ("bala", "semilla", "rafaga", "muro").
func explosion(pos: Vector2, radio: float, tipo: String = "bala") -> void:
	if tipo == "muro":
		# El muro no explota: polvo y astillas de raíz.
		for i in 26:
			var a := _rng.randf_range(PI * 1.1, PI * 1.9)
			_particulas.append({"pos": pos + Vector2(_rng.randf_range(-35, 35), 0),
					"vel": Vector2(cos(a), sin(a)) * _rng.randf_range(80.0, 260.0),
					"vida": _rng.randf_range(0.4, 0.9), "t": 0.0, "r": _rng.randf_range(2.0, 4.0),
					"color": [DibujoPersonajes.COLOR_CORTEZA, Paleta.MUSGO, Paleta.CREMA_SOL][_rng.randi() % 3]})
		return
	if tipo == "salto":
		_anillos.append({"pos": pos, "t": 0.0, "color": DibujoPersonajes.COLOR_LUZ_LUMEN, "radio": 70.0})
	if tipo == "rafaga":
		_anillos.append({"pos": pos, "t": 0.0, "color": Color.WHITE, "radio": 110.0})
		radio = maxf(radio, 22.0)
	_explosiones.append({"pos": pos, "radio": radio, "t": 0.0})
	for i in int(radio * 0.6) + 8:
		var a := _rng.randf_range(PI * 1.05, PI * 1.95)  # Sobre todo hacia arriba.
		var v := _rng.randf_range(120.0, 380.0) * (radio / 46.0)
		_particulas.append({
			"pos": pos, "vel": Vector2(cos(a), sin(a)) * v, "vida": _rng.randf_range(0.5, 1.1),
			"t": 0.0, "r": _rng.randf_range(2.0, 4.5),
			"color": [Paleta.ROCA, Paleta.ROCA_SOMBRA, Paleta.MUSGO, Paleta.MAGMA][_rng.randi() % 4],
		})


func anillo(pos: Vector2, color: Color, radio: float = 60.0) -> void:
	_anillos.append({"pos": pos, "t": 0.0, "color": color, "radio": radio})


## Chispas que suben (curación) o polvo (excavando).
func chispas(pos: Vector2, color: Color, cantidad: int = 14) -> void:
	for i in cantidad:
		_particulas.append({"pos": pos + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 10)),
				"vel": Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-260, -120)),
				"vida": _rng.randf_range(0.5, 0.9), "t": 0.0, "r": _rng.randf_range(2.0, 3.5),
				"color": color, "flota": true})


## Fogonazo al disparar: estrella de luz en la boca del arma, humo en bolas y unas
## chispas en la dirección del tiro. Va aparte del dibujo del campeón (las poses
## pintadas traían el efecto pegado; aquí se separa para que valga con cualquier pose).
func fogonazo(pos: Vector2, direccion: Vector2, color: Color) -> void:
	_fogonazos.append({"pos": pos, "dir": direccion, "t": 0.0, "color": color})
	for i in 5:
		var d := direccion.rotated(_rng.randf_range(-0.5, 0.5))
		_particulas.append({"pos": pos, "vel": d * _rng.randf_range(30.0, 90.0) + Vector2(0, -30),
				"vida": _rng.randf_range(0.5, 0.9), "t": 0.0, "r": _rng.randf_range(4.0, 7.0),
				"color": Color(Paleta.ROCA_SOMBRA.lightened(0.45), 0.7), "flota": true})
	for i in 7:
		var d := direccion.rotated(_rng.randf_range(-0.35, 0.35))
		_particulas.append({"pos": pos, "vel": d * _rng.randf_range(160.0, 320.0),
				"vida": _rng.randf_range(0.2, 0.4), "t": 0.0, "r": _rng.randf_range(1.5, 2.8),
				"color": color.lightened(0.3)})


func texto(pos: Vector2, cadena: String, color: Color) -> void:
	_textos.append({"pos": pos, "texto": cadena, "color": color, "t": 0.0})


func _process(delta: float) -> void:
	_t += delta
	# Estela: guarda la posición de cada proyectil activo.
	if partida:
		for p in partida.proyectiles:
			if p.activo:
				_estelas.append({"pos": Vector2(p.x, p.y) / Fijo.ESCALA, "t": 0.0,
						"especial": p.especial, "ulti": p.ulti, "color": _color_estela(p)})
	for e in _estelas:
		e["t"] += delta
	_estelas = _estelas.filter(func(e: Dictionary) -> bool: return e["t"] < 0.45)
	for e in _explosiones:
		e["t"] += delta
	_explosiones = _explosiones.filter(func(e: Dictionary) -> bool: return e["t"] < 0.6)
	for p in _particulas:
		p["t"] += delta
		if not p.get("flota", false):
			p["vel"] += Vector2(0, 900.0) * delta
		p["pos"] += p["vel"] * delta
	_particulas = _particulas.filter(func(p: Dictionary) -> bool: return p["t"] < p["vida"])
	for t in _textos:
		t["t"] += delta
	for a in _anillos:
		a["t"] += delta
	_anillos = _anillos.filter(func(a: Dictionary) -> bool: return a["t"] < 0.5)
	for f in _fogonazos:
		f["t"] += delta
	_fogonazos = _fogonazos.filter(func(f: Dictionary) -> bool: return f["t"] < 0.24)
	_textos = _textos.filter(func(t: Dictionary) -> bool: return t["t"] < 1.4)
	queue_redraw()


func _draw() -> void:
	for e in _estelas:
		var k: float = 1.0 - e["t"] / 0.45
		var r := (4.0 if e["especial"] else (10.0 if e["ulti"] else 6.0)) * k
		var c: Color = e["color"]
		if e["ulti"]:
			# La estela de la ulti va teñida de violeta.
			c = c.lerp(Hud.BotonHud.COLOR_ULTI, 0.45)
		draw_circle(e["pos"], r, Color(c.lerp(Color.WHITE, (1.0 - k) * 0.5), 0.55 * k))
	if partida:
		for p in partida.proyectiles:
			if p.activo and not p.perforando:
				_dibujar_proyectil(p)
	for a in _anillos:
		var k: float = a["t"] / 0.5
		draw_arc(a["pos"], a["radio"] * (0.3 + k), 0.0, TAU, 48, Color(a["color"], 0.8 * (1.0 - k)),
				6.0 * (1.0 - k) + 1.0, true)
	for f in _fogonazos:
		var k: float = f["t"] / 0.24
		var d: Vector2 = f["dir"]
		var c: Vector2 = f["pos"] + d * 6.0
		var giro := d.angle()
		_estrella(c, 28.0 * (1.0 - k * 0.5), 8.0, giro, Color(f["color"], 0.75 * (1.0 - k)), 2.0)
		_estrella(c, 18.0 * (1.0 - k * 0.5), 5.0, giro + PI / 8.0, Color(Paleta.CREMA_SOL, 1.0 - k), 0.0)
		draw_circle(c, 8.0 * (1.0 - k), Color(Color.WHITE, 1.0 - k))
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


func _id_dueno(p: ProyectilSim) -> String:
	return str(partida.jugadores[p.dueno].personaje.get("id", "brasa"))


func _color_estela(p: ProyectilSim) -> Color:
	match p.tipo:
		"semilla", "muro":
			return Paleta.MUSGO
		"rafaga":
			return Color.WHITE
		"rebote", "salto":
			return DibujoPersonajes.COLOR_LUZ_LUMEN
		"racimo":
			return DibujoPersonajes.COLOR_CORAL_CLARO
	if _id_dueno(p) == "coral":
		return DibujoPersonajes.COLOR_CARACOLA
	return DibujoPersonajes.COLOR_VELA_RAYA.lerp(Color.WHITE, 0.4) if _id_dueno(p) == "cirro" else Paleta.MAGMA


## Cada tipo de proyectil tiene su forma (se lee de la simulación; no la cambia).
func _dibujar_proyectil(p: ProyectilSim) -> void:
	var c := Vector2(p.x, p.y) / Fijo.ESCALA
	var dir := Vector2(p.vx, p.vy).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	if p.ulti:
		# Aura de la ulti: halo violeta que late y tres chispas en órbita.
		var pulso := 0.5 + 0.5 * sin(_t * 14.0)
		draw_circle(c, 30.0 + pulso * 6.0, Color(Hud.BotonHud.COLOR_ULTI, 0.28))
		draw_circle(c, 21.0, Color(Hud.BotonHud.COLOR_ULTI.lightened(0.35), 0.45))
		draw_arc(c, 26.0 + pulso * 4.0, 0.0, TAU, 32, Color(Color.WHITE, 0.7), 2.5, true)
		for k in 3:
			var a := _t * 9.0 + TAU * k / 3.0
			draw_circle(c + Vector2(cos(a), sin(a)) * 26.0, 3.5, Color.WHITE)
	match p.tipo:
		"semilla", "muro":
			# Semilla alargada con punta, girando en la dirección del vuelo.
			var n := Vector2(-dir.y, dir.x)
			var forma := PackedVector2Array([c + dir * 12.0, c + n * 6.0, c - dir * 8.0, c - n * 6.0])
			var borde := PackedVector2Array([c + dir * 14.5, c + n * 8.0, c - dir * 10.0, c - n * 8.0])
			draw_colored_polygon(borde, Paleta.TINTA)
			draw_colored_polygon(forma, DibujoPersonajes.COLOR_CORTEZA if p.tipo == "semilla" else Paleta.MUSGO)
			draw_line(c - dir * 4.0, c + dir * 8.0, Paleta.MUSGO.lightened(0.3), 2.0)
		"rafaga":
			draw_circle(c, 14.0, Color(Color.WHITE, 0.25))
			draw_arc(c, 10.0, _t * 12.0, _t * 12.0 + PI * 1.4, 16, Color.WHITE, 3.0, true)
			draw_arc(c, 5.0, -_t * 16.0, -_t * 16.0 + PI * 1.2, 12, Paleta.CIELO_CLARO, 2.5, true)
		"rebote":
			# Chispa: estrella de cuatro puntas que gira, con halo.
			draw_circle(c, 13.0, Color(DibujoPersonajes.COLOR_LUZ_LUMEN, 0.25))
			_estrella(c, 9.0, 3.5, _t * 9.0, Paleta.TINTA, 2.0)
			_estrella(c, 9.0, 3.5, _t * 9.0, DibujoPersonajes.COLOR_LUZ_LUMEN, 0.0)
			draw_circle(c, 2.5, Color.WHITE)
			for k in p.rebotes:
				draw_circle(c + Vector2(-6 + k * 12, 14), 2.0, DibujoPersonajes.COLOR_LUZ_LUMEN)
		"salto":
			# Destello: anillo de luz con el núcleo blanco.
			var pulso := 1.0 + 0.2 * sin(_t * 25.0)
			draw_circle(c, 16.0 * pulso, Color(DibujoPersonajes.COLOR_LUZ_LUMEN, 0.3))
			draw_circle(c, 8.5, Paleta.TINTA)
			draw_circle(c, 7.0, DibujoPersonajes.COLOR_LUZ_LUMEN)
			draw_circle(c, 3.5, Color.WHITE)
			draw_arc(c, 12.0, _t * 10.0, _t * 10.0 + PI, 12, Color.WHITE, 2.0, true)
		"racimo":
			# Vaina de esporas: bola rosada con puntos claros.
			draw_circle(c, 11.5, Paleta.TINTA)
			draw_circle(c, 10.0, DibujoPersonajes.COLOR_CORAL)
			draw_circle(c + Vector2(2, -2), 7.0, DibujoPersonajes.COLOR_CORAL_CLARO)
			for k in 5:
				var a := TAU * k / 5.0 + _t * 2.0
				draw_circle(c + Vector2(cos(a), sin(a)) * 6.0, 1.8, DibujoPersonajes.COLOR_CARACOLA)
		_:
			if _id_dueno(p) == "coral":
				if p.especial:
					# Espora (fragmento del racimo).
					draw_circle(c, 6.0, Paleta.TINTA)
					draw_circle(c, 4.5, DibujoPersonajes.COLOR_CORAL_CLARO)
					draw_circle(c + Vector2(-1, -1), 1.8, Color.WHITE)
				else:
					# Perla: blanca nacarada con brillo.
					draw_circle(c, 10.5, Paleta.TINTA)
					draw_circle(c, 9.0, DibujoPersonajes.COLOR_CARACOLA)
					draw_circle(c + Vector2(1.5, 1.5), 6.5, DibujoPersonajes.COLOR_CARACOLA.darkened(0.12))
					draw_circle(c + Vector2(-3, -3), 3.0, Color.WHITE)
			elif _id_dueno(p) == "cirro":
				# Dardo: triángulo fino con plumas.
				var n := Vector2(-dir.y, dir.x)
				draw_line(c - dir * 12.0, c + dir * 4.0, Paleta.TINTA, 5.0)
				draw_line(c - dir * 12.0, c + dir * 4.0, DibujoPersonajes.COLOR_MADERA, 2.5)
				draw_colored_polygon(PackedVector2Array([c + dir * 12.0, c + dir * 3.0 + n * 4.0,
						c + dir * 3.0 - n * 4.0]), Paleta.TINTA)
				draw_colored_polygon(PackedVector2Array([c - dir * 8.0, c - dir * 14.0 + n * 6.0,
						c - dir * 12.0]), DibujoPersonajes.COLOR_VELA_RAYA)
				draw_colored_polygon(PackedVector2Array([c - dir * 8.0, c - dir * 14.0 - n * 6.0,
						c - dir * 12.0]), DibujoPersonajes.COLOR_VELA_RAYA)
			else:
				_dibujar_bola(c, 15.0 if p.ulti else (6.0 if p.especial else 9.0))


## Estrella de cuatro puntas (chispa de Lumen). Con `borde` > 0 se dibuja más grande
## (contorno de tinta).
func _estrella(c: Vector2, largo: float, ancho: float, giro: float, color: Color, borde: float) -> void:
	var puntos := PackedVector2Array()
	for i in 8:
		var r := (largo if i % 2 == 0 else ancho) + borde
		var a := giro + TAU * i / 8.0
		puntos.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(puntos, color)


func _dibujar_bola(c: Vector2, r: float) -> void:
	var pulso := 1.0 + 0.12 * sin(_t * 30.0)
	draw_circle(c, r * 2.0 * pulso, Color(Paleta.MAGMA, 0.25))
	draw_circle(c, r + 1.5, Paleta.TINTA)
	draw_circle(c, r, Paleta.MAGMA)
	draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.45, Paleta.ORO_ATARDECER)
