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
## Todo se dibuja con la misma luz que el resto (sol arriba a la derecha) y en el
## estilo pintado del juego: sombra de contacto en el suelo, masas de color con su
## lado de sombra y de luz, y un contorno oscuro suave (no una línea de tinta dura).

var terreno: Terreno
var _elementos: Array[Dictionary] = []
var _cayendo: Array[Dictionary] = []
var _t: float = 0.0
var _comprobar: float = 0.0
## Viento del turno (lo pone el juego). Las plantas se inclinan hacia donde sopla y
## se mecen más rápido cuanto más fuerte es; el cambio es suave, no de golpe.
var viento: float = 0.0
var _viento_suave: float = 0.0
## Piezas pintadas del bioma (v0.6.0, `data/arte_mapas.json`): {textura, tipo, tam}.
## Si no hay, se usa el decorado dibujado por código de más abajo.
var _piezas: Array = []
var _texturas: Array[Texture2D] = []
## Escala de las piezas pintadas: px del mapa por px de la textura.
const ESCALA_PINTADA := 0.3


func configurar(p_terreno: Terreno, mapa: Dictionary, semilla: int, evitar_x: Array) -> void:
	terreno = p_terreno
	_elementos.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 31 + 7
	var ambiente: String = str(mapa.get("ambiente", "polen"))
	_cargar_piezas(str(mapa.get("id", "")))
	var tipos: Array = {
		"polen": ["arbol", "arbol", "mata", "mata", "flores", "roca", "ruina", "estandarte"],
		"ceniza": ["columna", "seco", "seco", "roca", "humo", "brasero"],
		"cristal": ["cristal", "cristal", "seta", "seta", "roca", "farol"],
	}.get(ambiente, ["roca"])
	var x := rng.randi_range(20, 80)
	while x < terreno.ancho - 20:
		var y := terreno.primer_solido_bajo(x, 0)
		var lejos := true
		for ex in evitar_x:
			if absi(x - int(ex)) < 70:
				lejos = false
		var pieza := rng.randi() % _piezas.size() if not _piezas.is_empty() else -1
		var escala := rng.randf_range(0.8, 1.3)
		# Medio ancho de lo que se va a poner, para mirar que el suelo sea llano.
		var medio := 8
		if pieza >= 0:
			escala = rng.randf_range(0.85, 1.1)
			medio = clampi(int(float(_piezas[pieza]["tam"][0]) * ESCALA_PINTADA * escala * 0.35), 8, 30)
		# Solo en suelo casi llano (para que no floten de lado).
		if y > 0 and lejos and absi(terreno.primer_solido_bajo(x - medio, 0) - y) < 6 \
				and absi(terreno.primer_solido_bajo(x + medio, 0) - y) < 6:
			_elementos.append({"x": x, "y": y, "tipo": tipos[rng.randi() % tipos.size()],
					"escala": escala, "giro": 1.0 if rng.randf() < 0.5 else -1.0,
					"fase": rng.randf() * TAU, "semilla": rng.randi(), "pieza": pieza})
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


func _cargar_piezas(id_mapa: String) -> void:
	_piezas = []
	_texturas.clear()
	if not Fondo.usar_pintado:
		return
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/arte_mapas.json"))
	if json is Dictionary:
		_piezas = ((json as Dictionary).get("decorado", {}) as Dictionary).get(id_mapa, [])
	for p: Dictionary in _piezas:
		_texturas.append(load(str(p["textura"])))


## Pieza pintada: textura con los pies en el suelo, su sombra de contacto y, según el
## tipo, vaivén con el viento, llama, humo, luz o brillo.
func _dibujar_pintada(e: Dictionary, alfa: float) -> void:
	var p: Dictionary = _piezas[int(e["pieza"])]
	var tex := _texturas[int(e["pieza"])]
	var s: float = float(e["escala"]) * ESCALA_PINTADA
	var tam := tex.get_size()
	var base := Vector2(e["x"], e["y"] + 3)
	var tipo := str(p["tipo"])
	var fuerza := absf(_viento_suave)
	draw_set_transform(base, 0.0, Vector2.ONE)
	_elipse(Vector2(0, -1), Vector2(tam.x * s * 0.42, 3.5), Color(Paleta.TINTA, 0.25 * alfa))
	# Vaivén: inclina la parte de arriba (cizalla), los pies quedan quietos.
	var inclinar := 0.0
	if tipo == "planta":
		inclinar = (sin(_t * (1.3 + fuerza * 0.18) + e["fase"]) * (0.03 + fuerza * 0.006)
				+ _viento_suave * 0.012)
	var alto := 0.0
	if tipo == "flota":
		alto = -6.0 + sin(_t * 1.4 + e["fase"]) * 3.0
	# Se voltea al azar salvo las piezas con la luz pintada de un lado (casi todas):
	# solo las plantas simétricas.
	var voltear: float = e["giro"] if tipo == "planta" else 1.0
	draw_set_transform_matrix(Transform2D(Vector2(s * voltear, 0), Vector2(-inclinar * s, s), base + Vector2(0, alto)))
	var color := Color(1, 1, 1, alfa)
	if tipo == "brillo":
		var b := 1.0 + 0.12 * sin(_t * 2.0 + e["fase"])
		color = Color(b, b, b, alfa)
	draw_texture(tex, Vector2(-tam.x / 2.0, -tam.y), color)
	draw_set_transform(base, 0.0, Vector2.ONE)
	var arriba := Vector2(0, -tam.y * s)
	match tipo:
		"fuego":
			var llama := 0.8 + 0.2 * sin(_t * 9.0 + e["fase"]) + 0.1 * sin(_t * 23.0)
			draw_circle(arriba * 0.75, 16.0 * llama, Color(Paleta.MAGMA, 0.16 * alfa))
			draw_circle(arriba * 0.75, 8.0 * llama, Color(Color("#FFD45C"), 0.18 * alfa))
		"luz":
			var luz := 0.6 + 0.4 * sin(_t * 1.6 + e["fase"])
			var farol := Vector2(tam.x * s * 0.22, -tam.y * s * 0.62)
			draw_circle(farol, 18.0, Color(Color("#FFE27A"), 0.12 * luz * alfa))
			draw_circle(farol, 9.0, Color(Color("#FFE27A"), 0.2 * luz * alfa))
		"humo":
			for i in 3:
				var k := fmod(_t * 0.35 + i * 0.33 + e["fase"], 1.0)
				draw_circle(arriba + Vector2(sin(k * 6.0 + i) * 4.0 + _viento_suave * k * 4.0, -k * 40.0),
						4.0 + k * 9.0, Color(0.55, 0.5, 0.5, 0.3 * (1.0 - k) * alfa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dibujar(e: Dictionary, alfa: float) -> void:
	if int(e.get("pieza", -1)) >= 0 and int(e["pieza"]) < _piezas.size():
		_dibujar_pintada(e, alfa)
		return
	var base := Vector2(e["x"], e["y"] + 2)
	var s: float = e["escala"]
	var tinta := Color(Paleta.TINTA, alfa * 0.45)
	# Sombra de contacto (sin voltear ni escalar en vertical).
	draw_set_transform(base, 0.0, Vector2(s, s))
	_elipse(Vector2(-2, 0), Vector2(15.0, 3.0), Color(Paleta.TINTA, 0.22 * alfa))
	var fuerza := absf(_viento_suave)
	var vaiven := sin(_t * (1.3 + fuerza * 0.18) + e["fase"]) * (1.5 + fuerza * 0.3) \
			+ _viento_suave * 0.7 * float(e["giro"])
	# Las piezas con cara iluminada no se voltean, para que la luz venga siempre de
	# la derecha como en el terreno y el fondo.
	var voltear: float = e["giro"] if str(e["tipo"]) in ["mata", "flores", "seco", "humo", "columna"] else 1.0
	draw_set_transform(base, 0.0, Vector2(s * voltear, s))
	match str(e["tipo"]):
		"arbol":
			# Tronco con su lado iluminado y copa pintada por masas: sombra, medio tono,
			# luz y unos toques de oro del sol arriba a la derecha.
			_poligono([Vector2(-4, 0), Vector2(-3, -26), Vector2(3, -26), Vector2(5, 0)],
					Color("#6B4A33", alfa), tinta)
			_poligono([Vector2(1, 0), Vector2(1, -26), Vector2(3, -26), Vector2(5, 0)],
					Color("#8E6A48", alfa), Color(0, 0, 0, 0))
			var copa := Vector2(vaiven, -40)
			var masas := [[Vector2(-13, 5), 13.0], [Vector2(12, 4), 12.0], [Vector2(0, -9), 16.0],
					[Vector2(-8, -16), 10.0], [Vector2(9, -14), 11.0], [Vector2(-2, 6), 12.0]]
			for parte in masas:
				draw_circle(copa + parte[0], parte[1] + 1.5, tinta)
			for parte in masas:
				draw_circle(copa + parte[0], parte[1], Color("#3F7434", alfa))
			for parte in masas:
				draw_circle(copa + parte[0] + Vector2(2.5, -2.5), parte[1] * 0.72, Color("#5E9B40", alfa))
			for parte in masas:
				draw_circle(copa + parte[0] + Vector2(4.5, -4.5), parte[1] * 0.38, Color("#8CC05A", alfa))
			for p in [Vector2(12, -20), Vector2(17, -6), Vector2(4, -24)]:
				draw_circle(copa + p, 2.2, Color("#F2D88B", alfa * 0.85))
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
		"ruina":
			# Columna rota de piedra clara con musgo.
			var piedra := Color("#C9BFA8", alfa)
			_poligono([Vector2(-7, 0), Vector2(-7, -30), Vector2(-2, -34), Vector2(3, -29), Vector2(7, -31), Vector2(7, 0)],
					piedra, tinta)
			_poligono([Vector2(2, 0), Vector2(3, -29), Vector2(7, -31), Vector2(7, 0)],
					Color("#E3DAC4", alfa), Color(0, 0, 0, 0))
			for k in 3:
				draw_line(Vector2(-7, -8 - k * 9), Vector2(7, -8 - k * 9), Color("#9A8F7A", alfa * 0.7), 1.0)
			draw_circle(Vector2(-5, -2), 4.0, Color("#5E9B40", alfa))
			draw_circle(Vector2(-6, -33), 3.0, Color("#6FA94A", alfa))
			# Base caída a un lado.
			_poligono([Vector2(9, 0), Vector2(11, -6), Vector2(19, -5), Vector2(19, 0)], piedra, tinta)
		"estandarte":
			# Asta de madera con un estandarte coral que ondea con el viento.
			draw_line(Vector2(0, 0), Vector2(0, -42), Color("#6B4A33", alfa), 3.0)
			draw_circle(Vector2(0, -43), 2.5, Color("#C9A35A", alfa))
			var ondea := sin(_t * 3.0 + e["fase"]) * 2.0 + _viento_suave * 0.6 * float(e["giro"])
			_poligono([Vector2(1, -40), Vector2(16 + ondea, -38), Vector2(14 + ondea * 1.3, -30),
					Vector2(17 + ondea * 1.5, -22), Vector2(1, -24)], Color("#E8705A", alfa), tinta)
			_poligono([Vector2(1, -40), Vector2(16 + ondea, -38), Vector2(14 + ondea * 1.3, -34), Vector2(1, -35)],
					Color("#F29B82", alfa), Color(0, 0, 0, 0))
		"brasero":
			# Cuenco de hierro sobre tres patas, con llama que se mueve.
			draw_line(Vector2(-6, 0), Vector2(-4, -8), Color("#2E2626", alfa), 2.0)
			draw_line(Vector2(6, 0), Vector2(4, -8), Color("#2E2626", alfa), 2.0)
			_poligono([Vector2(-9, -8), Vector2(9, -8), Vector2(6, -14), Vector2(-6, -14)], Color("#3A3030", alfa), tinta)
			var llama := 1.0 + 0.15 * sin(_t * 9.0 + e["fase"])
			draw_circle(Vector2(0, -18), 9.0 * llama, Color(Paleta.MAGMA, 0.25 * alfa))
			_poligono([Vector2(-5, -14), Vector2(0, -14 - 14 * llama), Vector2(5, -14)], Color(Paleta.MAGMA, alfa), Color(0, 0, 0, 0))
			_poligono([Vector2(-2.5, -14), Vector2(0, -14 - 8 * llama), Vector2(2.5, -14)], Color("#FFD45C", alfa), Color(0, 0, 0, 0))
		"farol":
			# Farol de latón sobre un poste, con luz que late.
			draw_line(Vector2(0, 0), Vector2(0, -30), Color("#4A4F6E", alfa), 2.5)
			var luz_f := 0.6 + 0.4 * sin(_t * 1.6 + e["fase"])
			draw_circle(Vector2(0, -34), 12.0, Color(Color("#FFE27A"), 0.18 * luz_f * alfa))
			_poligono([Vector2(-4, -30), Vector2(4, -30), Vector2(5, -38), Vector2(-5, -38)], Color("#C9A35A", alfa), tinta)
			draw_rect(Rect2(Vector2(-3, -37), Vector2(6, 6)), Color(Color("#FFE27A"), alfa * (0.7 + 0.3 * luz_f)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _elipse(c: Vector2, radios: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		puntos.append(c + Vector2(cos(a) * radios.x, sin(a) * radios.y))
	draw_colored_polygon(puntos, color)


## Polígono relleno con contorno de tinta (si el color del contorno no es transparente).
func _poligono(pts: Array, relleno: Color, contorno: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, relleno)
	if contorno.a > 0.0:
		var cerrado := p.duplicate()
		cerrado.append(p[0])
		draw_polyline(cerrado, contorno, 2.0, true)
