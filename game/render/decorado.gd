class_name Decorado
extends Node2D
## Elementos de decorado sobre las islas: árboles, matas, flores y rocas (pradera);
## columnas de basalto y troncos secos (ceniza); racimos de cristal y setas que
## brillan (cristal). Dan escala y hacen que el mundo parezca pensado, no vacío.
##
## Solo es decorado: no afecta a la simulación ni a las colisiones. Se coloca con la
## semilla de la partida, así que el mismo mapa y la misma semilla dan el mismo
## decorado. Si el suelo bajo un elemento se destruye, se cae y desaparece.
##
## Todo se dibuja con la misma luz que el resto: sol arriba a la derecha, sombra
## plana del lado izquierdo y contorno de tinta.

var terreno: Terreno
var _elementos: Array[Dictionary] = []
var _cayendo: Array[Dictionary] = []
var _t: float = 0.0
var _comprobar: float = 0.0
## Viento del turno (lo pone el juego). Las plantas se inclinan hacia donde sopla y
## se mecen más rápido cuanto más fuerte es; el cambio es suave, no de golpe.
var viento: float = 0.0
var _viento_suave: float = 0.0


func configurar(p_terreno: Terreno, mapa: Dictionary, semilla: int, evitar_x: Array) -> void:
	terreno = p_terreno
	_elementos.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 31 + 7
	var ambiente: String = str(mapa.get("ambiente", "polen"))
	var tipos: Array = {
		"polen": ["arbol", "arbol", "mata", "mata", "flores", "roca"],
		"ceniza": ["columna", "seco", "seco", "roca", "humo"],
		"cristal": ["cristal", "cristal", "seta", "seta", "roca"],
	}.get(ambiente, ["roca"])
	var x := rng.randi_range(20, 80)
	while x < terreno.ancho - 20:
		var y := terreno.primer_solido_bajo(x, 0)
		var lejos := true
		for ex in evitar_x:
			if absi(x - int(ex)) < 70:
				lejos = false
		# Solo en suelo casi llano (para que no floten de lado).
		if y > 0 and lejos and absi(terreno.primer_solido_bajo(x - 8, 0) - y) < 6 \
				and absi(terreno.primer_solido_bajo(x + 8, 0) - y) < 6:
			_elementos.append({"x": x, "y": y, "tipo": tipos[rng.randi() % tipos.size()],
					"escala": rng.randf_range(0.8, 1.3), "giro": 1.0 if rng.randf() < 0.5 else -1.0,
					"fase": rng.randf() * TAU, "semilla": rng.randi()})
		x += rng.randi_range(45, 150)


func _process(delta: float) -> void:
	_t += delta
	_viento_suave = lerpf(_viento_suave, viento, minf(delta * 1.5, 1.0))
	_comprobar += delta
	# Cada pocas décimas mira si a algún elemento le quitaron el suelo.
	if _comprobar > 0.15 and terreno:
		_comprobar = 0.0
		for e in _elementos.duplicate():
			if not terreno.es_solido(int(e["x"]), int(e["y"]) + 1):
				_elementos.erase(e)
				e["vy"] = -120.0
				e["vida"] = 0.0
				_cayendo.append(e)
	for e in _cayendo:
		e["vy"] += 900.0 * delta
		e["y"] += e["vy"] * delta
		e["vida"] += delta
	_cayendo = _cayendo.filter(func(e: Dictionary) -> bool: return e["vida"] < 1.2)
	queue_redraw()


func _draw() -> void:
	for e in _elementos:
		_dibujar(e, 1.0)
	for e in _cayendo:
		_dibujar(e, 1.0 - e["vida"] / 1.2)


func _dibujar(e: Dictionary, alfa: float) -> void:
	var base := Vector2(e["x"], e["y"] + 2)
	var s: float = e["escala"]
	var tinta := Color(Paleta.TINTA, alfa)
	var fuerza := absf(_viento_suave)
	var vaiven := sin(_t * (1.3 + fuerza * 0.18) + e["fase"]) * (1.5 + fuerza * 0.3) \
			+ _viento_suave * 0.7 * float(e["giro"])
	draw_set_transform(base, 0.0, Vector2(s * e["giro"], s))
	match str(e["tipo"]):
		"arbol":
			# Tronco con contorno y copa en tres masas, con su lado de sombra.
			_poligono([Vector2(-4, 0), Vector2(-3, -26), Vector2(3, -26), Vector2(5, 0)],
					Color("#7A5A3E", alfa), tinta)
			var copa := Vector2(vaiven, -40)
			for parte in [[Vector2(-12, 4), 14.0], [Vector2(11, 3), 13.0], [Vector2(0, -8), 17.0]]:
				draw_circle(copa + parte[0], parte[1] + 2.0, tinta)
			for parte in [[Vector2(-12, 4), 14.0], [Vector2(11, 3), 13.0], [Vector2(0, -8), 17.0]]:
				draw_circle(copa + parte[0], parte[1], Color("#4E8A3A", alfa))
			for parte in [[Vector2(-10, 1), 10.0], [Vector2(13, 0), 9.0], [Vector2(3, -11), 12.0]]:
				draw_circle(copa + parte[0] + Vector2(2, -2), parte[1], Color("#6FA94A", alfa))
			draw_circle(copa + Vector2(8, -16), 4.0, Color("#A8CE68", alfa))
		"mata":
			for i in 5:
				var a := -PI / 2.0 + (i - 2) * 0.35
				var punta := Vector2(cos(a), sin(a)) * (12.0 + (i % 2) * 5.0) + Vector2(vaiven * 0.6, 0)
				_poligono([Vector2(-2.5 + i, 0), punta, Vector2(2.5 + i, 0)], Color("#5E9B40", alfa), tinta)
		"flores":
			for i in 3:
				var p := Vector2(-8 + i * 8, -8 - (i % 2) * 4 + vaiven * 0.4)
				draw_line(Vector2(-8 + i * 8, 0), p, Color("#4E8A3A", alfa), 2.0)
				draw_circle(p, 3.5, tinta)
				draw_circle(p, 2.5, Color(["#F3E4CB", "#E8705A", "#F5C79A"][i], alfa))
		"roca":
			_poligono([Vector2(-12, 0), Vector2(-9, -9), Vector2(0, -13), Vector2(10, -8), Vector2(13, 0)],
					Color(Paleta.ROCA, alfa), tinta)
			_poligono([Vector2(0, -13), Vector2(10, -8), Vector2(12, -3), Vector2(3, -7)],
					Color(Paleta.ROCA.lightened(0.18), alfa), Color(0, 0, 0, 0))
		"columna":
			# Columnas de basalto hexagonales de distintas alturas.
			for i in 3:
				var alto := 18.0 + float((int(e["semilla"]) >> (i * 3)) % 6) * 5.0
				var x0 := -12.0 + i * 8.0
				_poligono([Vector2(x0, 0), Vector2(x0, -alto), Vector2(x0 + 4, -alto - 3),
						Vector2(x0 + 8, -alto), Vector2(x0 + 8, 0)], Color("#3A3030", alfa), tinta)
				draw_line(Vector2(x0 + 4, -alto - 2), Vector2(x0 + 8, -alto), Color("#7A6A62", alfa), 1.5)
		"seco":
			var gris := Color("#5A4A44", alfa)
			draw_line(Vector2(0, 0), Vector2(1, -30), tinta, 6.0)
			draw_line(Vector2(0, 0), Vector2(1, -30), gris, 3.5)
			for r in [[Vector2(1, -18), Vector2(12, -30)], [Vector2(1, -12), Vector2(-10, -22)],
					[Vector2(8, -26), Vector2(13, -24)]]:
				draw_line(r[0], r[1], tinta, 4.5)
				draw_line(r[0], r[1], gris, 2.2)
		"humo":
			# Grieta que echa humo.
			draw_line(Vector2(-6, 0), Vector2(6, 0), Color(Paleta.MAGMA, alfa), 3.0)
			for i in 3:
				var k := fmod(_t * 0.4 + i * 0.33 + e["fase"], 1.0)
				draw_circle(Vector2(sin(k * 6.0 + i) * 4.0 + _viento_suave * k * 4.0 * float(e["giro"]), -k * 40.0), 4.0 + k * 8.0,
						Color(0.55, 0.5, 0.5, 0.35 * (1.0 - k) * alfa))
		"cristal":
			var brillo := 0.6 + 0.4 * sin(_t * 2.0 + e["fase"])
			for c in [[Vector2(-7, 0), 16.0, -0.25], [Vector2(5, 0), 24.0, 0.15], [Vector2(13, 0), 11.0, 0.4]]:
				var b: Vector2 = c[0]
				var alto: float = c[1]
				var g: float = c[2]
				var dir := Vector2(sin(g), -cos(g))
				var lado := Vector2(-dir.y, dir.x) * 4.0
				var pts := [b - lado, b - lado + dir * alto * 0.8, b + dir * alto, b + lado + dir * alto * 0.8, b + lado]
				_poligono(pts, Color("#5FA8C8", alfa), tinta)
				# Cara iluminada (lado del sol).
				_poligono([b, b + dir * alto, b + lado + dir * alto * 0.8, b + lado],
						Color(Color("#9BE3F0"), alfa * brillo), Color(0, 0, 0, 0))
		"seta":
			draw_line(Vector2(0, 0), Vector2(0, -12), tinta, 6.0)
			draw_line(Vector2(0, 0), Vector2(0, -12), Color("#D8D2E8", alfa), 3.5)
			var sombrero := [Vector2(-11, -11), Vector2(-6, -19), Vector2(0, -21), Vector2(7, -19), Vector2(11, -11)]
			_poligono(sombrero, Color("#7C5CC4", alfa), tinta)
			var luz := 0.5 + 0.5 * sin(_t * 1.7 + e["fase"])
			draw_circle(Vector2(-4, -15), 1.8, Color(Color("#7FE8FF"), alfa * (0.5 + luz * 0.5)))
			draw_circle(Vector2(4, -17), 1.5, Color(Color("#7FE8FF"), alfa * (0.5 + luz * 0.5)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Polígono relleno con contorno de tinta (si el color del contorno no es transparente).
func _poligono(pts: Array, relleno: Color, contorno: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, relleno)
	if contorno.a > 0.0:
		var cerrado := p.duplicate()
		cerrado.append(p[0])
		draw_polyline(cerrado, contorno, 2.0, true)
