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
## Marcas de quemado que dejan las explosiones y se van apagando.
var _marcas: Array[Dictionary] = []
const DURA_MARCA := 6.0
var _rng := RandomNumberGenerator.new()
## Cosméticos de cada jugador (v0.7.5), por id: {"rastro": "humo", "explosion": "veneno"}.
var estilos: Array = [{}, {}]
## Contador de puntos de estela (para alternar colores y figuras).
var _n_estela: int = 0


func estilo(jugador: int, categoria: String) -> String:
	if jugador < 0 or jugador >= estilos.size():
		return ""
	return str((estilos[jugador] as Dictionary).get(categoria, ""))


## `tipo` es el tipo de proyectil ("bala", "semilla", "rafaga", "muro").
## `estilo` es la explosión cosmética del que disparó ("" = la clásica).
func explosion(pos: Vector2, radio: float, tipo: String = "bala", estilo: String = "") -> void:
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
	var cols: Array = Cosmeticos.colores("explosion", estilo) if estilo != "" else []
	_explosiones.append({"pos": pos, "radio": radio, "t": 0.0, "colores": cols})
	_marcas.append({"pos": pos, "radio": radio, "t": 0.0})
	# Cascotes grandes que saltan y caen (v0.8).
	for i in int(radio * 0.18) + 3:
		var a := _rng.randf_range(PI * 1.15, PI * 1.85)
		_particulas.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * _rng.randf_range(220.0, 480.0),
				"vida": _rng.randf_range(0.8, 1.4), "t": 0.0, "r": _rng.randf_range(4.0, 7.0), "cuadrado": true,
				"color": [Paleta.ROCA, Paleta.ROCA_SOMBRA][_rng.randi() % 2]})
	for i in int(radio * 0.6) + 8:
		var a := _rng.randf_range(PI * 1.05, PI * 1.95)  # Sobre todo hacia arriba.
		var v := _rng.randf_range(120.0, 380.0) * (radio / 46.0)
		var col: Color = [Paleta.ROCA, Paleta.ROCA_SOMBRA, Paleta.MUSGO, Paleta.MAGMA][_rng.randi() % 4]
		if not cols.is_empty() and i % 2 == 0:
			col = cols[_rng.randi() % cols.size()]
		_particulas.append({
			"pos": pos, "vel": Vector2(cos(a), sin(a)) * v, "vida": _rng.randf_range(0.5, 1.1),
			"t": 0.0, "r": _rng.randf_range(2.0, 4.5), "color": col,
		})
	# Extras: confeti (cuadritos que caen despacio) y lluvia de oro (monedas).
	if estilo == "confeti" or estilo == "dorada":
		for i in 26:
			var a := _rng.randf_range(PI * 1.1, PI * 1.9)
			_particulas.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * _rng.randf_range(160.0, 420.0),
					"vida": _rng.randf_range(1.0, 1.6), "t": 0.0, "r": 4.0, "cuadrado": true,
					"color": cols[_rng.randi() % cols.size()] if not cols.is_empty() else Color.WHITE,
					"lento": true})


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


func texto(pos: Vector2, cadena: String, color: Color, tam: int = 30) -> void:
	_textos.append({"pos": pos, "texto": cadena, "color": color, "t": 0.0, "tam": tam})


func _process(delta: float) -> void:
	_t += delta
	# Estela: guarda la posición de cada proyectil activo.
	if partida:
		for p in partida.proyectiles:
			if p.activo:
				_n_estela += 1
				_estelas.append({"pos": Vector2(p.x, p.y) / Fijo.ESCALA, "t": 0.0,
						"especial": p.especial, "ulti": p.ulti, "color": _color_estela(p),
						"rastro": estilo(p.dueno, "rastro"), "n": _n_estela})
	for e in _estelas:
		e["t"] += delta
	_estelas = _estelas.filter(func(e: Dictionary) -> bool: return e["t"] < 0.45)
	for m in _marcas:
		m["t"] += delta
	_marcas = _marcas.filter(func(m: Dictionary) -> bool: return m["t"] < DURA_MARCA)
	for e in _explosiones:
		e["t"] += delta
	_explosiones = _explosiones.filter(func(e: Dictionary) -> bool: return e["t"] < 0.6)
	for p in _particulas:
		p["t"] += delta
		if p.get("lento", false):
			# Confeti y monedas: frenan en el aire y caen despacio, meciéndose.
			p["vel"] = p["vel"] * (1.0 - 2.5 * delta) + Vector2(sin(p["t"] * 9.0) * 30.0, 160.0) * delta
		elif not p.get("flota", false):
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
	for m in _marcas:
		# Arco oscuro en el fondo del cráter (la parte de arriba ya es aire).
		var vivo: float = 1.0 - m["t"] / DURA_MARCA
		draw_arc(m["pos"], m["radio"] * 0.96, PI * 0.1, PI * 0.9, 24, Color(0.08, 0.04, 0.03, 0.6 * vivo), 7.0, true)
		draw_arc(m["pos"], m["radio"] * 0.9, PI * 0.25, PI * 0.75, 16, Color(Paleta.MAGMA, maxf(0.0, 1.0 - m["t"] / 1.5) * 0.8), 3.0, true)
	for e in _estelas:
		var k: float = 1.0 - e["t"] / 0.45
		var r := (4.0 if e["especial"] else (10.0 if e["ulti"] else 6.0)) * k
		var c: Color = e["color"]
		if e["ulti"]:
			# La estela de la ulti va teñida de violeta.
			c = c.lerp(Hud.BotonHud.COLOR_ULTI, 0.45)
		if str(e.get("rastro", "")) != "":
			_dibujar_rastro(e, k, r)
		else:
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
		var cols: Array = e.get("colores", [])
		var c0: Color = cols[0] if cols.size() > 0 else Paleta.CREMA_SOL
		var c1: Color = cols[1] if cols.size() > 1 else Paleta.ORO_ATARDECER
		var c2: Color = cols[2] if cols.size() > 2 else Paleta.MAGMA
		draw_circle(e["pos"], r, Color(c0, 0.55 * (1.0 - k)))
		draw_circle(e["pos"], r * 0.7, Color(c1, 0.7 * (1.0 - k)))
		draw_circle(e["pos"], r * 0.45 * (1.0 - k), Color(c2, 0.9))
		draw_arc(e["pos"], r * 1.1, 0.0, TAU, 40, Color(Color.WHITE, 0.6 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
	for p in _particulas:
		var k: float = 1.0 - p["t"] / p["vida"]
		if p.get("cuadrado", false):
			var lado: float = p["r"] * 2.0
			draw_rect(Rect2(p["pos"] - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), Color(p["color"], minf(1.0, k * 2.0)))
		else:
			draw_circle(p["pos"], p["r"] * (0.5 + 0.5 * k), Color(p["color"], k))
	if fuente:
		for t in _textos:
			var k: float = t["t"] / 1.4
			var pos: Vector2 = t["pos"] + Vector2(0, -40.0 * k)
			var alfa := 1.0 - maxf(0.0, k - 0.6) / 0.4
			# Aparece grande y se asienta (golpe).
			var tam := int(int(t.get("tam", 30)) * (1.0 + maxf(0.0, 1.0 - t["t"] / 0.15) * 0.6))
			var ancho := fuente.get_string_size(t["texto"], HORIZONTAL_ALIGNMENT_CENTER, -1, tam).x
			draw_string_outline(fuente, pos - Vector2(ancho / 2.0, 0), t["texto"],
					HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(Paleta.TINTA, alfa))
			draw_string(fuente, pos - Vector2(ancho / 2.0, 0), t["texto"],
					HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(t["color"], alfa))


## Rastro cosmético de un punto de estela (v0.7.5).
func _dibujar_rastro(e: Dictionary, k: float, r: float) -> void:
	var id := str(e["rastro"])
	var cols := Cosmeticos.colores("rastro", id)
	if cols.is_empty():
		return
	var n: int = e["n"]
	var pos: Vector2 = e["pos"]
	var col: Color = cols[n % cols.size()]
	match id:
		"humo":
			# Bolas de humo que crecen y se apagan.
			draw_circle(pos + Vector2(0, -(1.0 - k) * 14.0), r * (1.0 + (1.0 - k) * 1.8), Color(col, 0.35 * k))
		"petalos":
			# Pétalos que caen meciéndose.
			var q := pos + Vector2(sin(n * 1.7 + e["t"] * 8.0) * 8.0, (1.0 - k) * 26.0)
			draw_set_transform(q, n * 0.9 + e["t"] * 5.0, Vector2(1.0, 0.55))
			draw_circle(Vector2.ZERO, r * 1.2, Color(col, 0.85 * k))
			draw_set_transform(Vector2.ZERO)
		"escarcha":
			# Rombos de hielo.
			var s := r * 1.4
			draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s * 0.6, 0),
					pos + Vector2(0, s), pos + Vector2(-s * 0.6, 0)]), Color(col, 0.8 * k))
		"estrellas":
			if n % 3 == 0:
				_estrella(pos, r * 2.2, r * 0.8, n * 0.7, Color(col, k), 0.0)
			else:
				draw_circle(pos, r * 0.4, Color(cols[0], 0.6 * k))
		"arcoiris":
			# Franja de cuadros que va cambiando de color.
			var lado := floorf(r * 0.8 + 2.0) * 3.0
			draw_rect(Rect2(pos.snapped(Vector2(3, 3)) - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), Color(col, 0.9 * k))
		_:
			# Chispas: cuadritos de luz que saltan alrededor de la estela.
			var lado := floorf(r * 0.6 + 1.0) * 3.0
			var q := pos + Vector2(sin(n * 2.3) * 7.0, cos(n * 1.9) * 7.0) * (1.0 - k)
			draw_rect(Rect2(q - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), Color(col, k))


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
