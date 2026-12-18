class_name Fondo
extends Node2D
## Fondo con la luz y la atmósfera del estilo A sobre la base vectorial B.
##
## Se pinta como una ilustración con pocas tintas planas, no con degradados de
## ordenador:
##   - Cielo en franjas de color con bordes suaves (como capas de gouache).
##   - Sol con rayos de luz que se mecen despacio (la "luz de A").
##   - Nubes recortadas con su parte iluminada arriba y una franja de sombra dura abajo.
##   - Tres capas de islas lejanas con árboles y estalactitas en silueta; cuanto más
##     lejos, más se funden con el cielo (perspectiva atmosférica).
##   - Partículas del bioma (polen, ceniza o destellos de cristal).
## Se dibuja en pantalla (dentro de un CanvasLayer) con parallax. Es solo decorado: usa
## `float` y tiempo real porque no afecta a la simulación.

var camara: Camera2D
## Colores del bioma (se rellenan con `configurar`; por defecto, la pradera).
var cielo_arriba: Color = Paleta.CIELO_DIA
var cielo_abajo: Color = Paleta.CIELO_CLARO.lerp(Paleta.CREMA_SOL, 0.35)
var color_sol: Color = Paleta.CREMA_SOL
var color_islas: Color = Paleta.CIELO_CLARO.lerp(Paleta.CIELO_DIA, 0.25)
var color_nube: Color = Paleta.NUBE
## Partículas de ambiente: "polen", "ceniza" o "cristal".
var ambiente: String = "polen"

var _t: float = 0.0
var _nubes: Array[Dictionary] = []
var _islas: Array[Dictionary] = []
var _motas: Array[Dictionary] = []


func _ready() -> void:
	if _islas.is_empty():
		_crear_decorado()


## Aplica la paleta y el ambiente del JSON del mapa.
func configurar(mapa: Dictionary) -> void:
	var p: Dictionary = mapa.get("paleta", {})
	cielo_arriba = Color(str(p.get("cielo_arriba", cielo_arriba.to_html())))
	cielo_abajo = Color(str(p.get("cielo_abajo", cielo_abajo.to_html())))
	color_sol = Color(str(p.get("sol", color_sol.to_html())))
	color_islas = Color(str(p.get("islas_lejanas", color_islas.to_html())))
	color_nube = Color(str(p.get("nube", color_nube.to_html())))
	ambiente = str(mapa.get("ambiente", "polen"))
	_crear_decorado()


func _crear_decorado() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # Decorado fijo; no hace falta que dependa de la partida.
	_nubes.clear()
	for i in 7:
		_nubes.append({
			"x": rng.randf(), "y": rng.randf_range(0.08, 0.40),
			"escala": rng.randf_range(0.7, 1.5), "vel": rng.randf_range(0.003, 0.009),
			"capa": rng.randf_range(0.2, 0.6), "forma": _forma_nube(rng),
		})
	_islas.clear()
	for capa in 3:
		for i in 3:
			_islas.append(_isla_lejana(rng, capa))
	_motas.clear()
	for i in 40:
		_motas.append({"x": rng.randf(), "y": rng.randf(), "vel": rng.randf_range(0.01, 0.04),
				"fase": rng.randf_range(0.0, TAU), "tam": rng.randf_range(1.5, 3.5)})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tam := get_viewport_rect().size
	var mov := Vector2.ZERO
	if camara:
		mov = camara.get_screen_center_position()
	_dibujar_cielo(tam)
	_dibujar_sol(tam, mov)
	# Islas lejanas, de la más lejana a la más cercana.
	for capa in 3:
		for isla in _islas:
			if isla["capa"] == capa:
				_dibujar_isla(isla, tam, mov)
		if capa == 1:
			_dibujar_bruma(tam)
	for n in _nubes:
		var x: float = fposmod(n["x"] * tam.x * 1.4 + _t * n["vel"] * tam.x
				- mov.x * 0.04 * n["capa"], tam.x * 1.4) - tam.x * 0.2
		_dibujar_nube(Vector2(x, n["y"] * tam.y), n["escala"], n["forma"])
	_dibujar_motas(tam)


## Cielo en 6 franjas con bordes ondulados, como capas de pintura (no un degradado).
func _dibujar_cielo(tam: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, tam), cielo_arriba)
	var franjas := 6
	for i in range(1, franjas):
		var k := float(i) / (franjas - 1)
		var y0 := tam.y * pow(float(i) / franjas, 0.85)
		var color := cielo_arriba.lerp(cielo_abajo, k)
		var pts := PackedVector2Array()
		var pasos := 24
		for j in pasos + 1:
			var x := tam.x * j / pasos
			pts.append(Vector2(x, y0 + sin(x * 0.006 + i * 1.7 + _t * 0.05) * 7.0
					+ sin(x * 0.017 + i) * 3.0))
		pts.append(Vector2(tam.x, tam.y))
		pts.append(Vector2(0, tam.y))
		draw_colored_polygon(pts, color)


## Sol plano con dos anillos de halo de borde duro y rayos que se mecen.
func _dibujar_sol(tam: Vector2, mov: Vector2) -> void:
	var sol := Vector2(tam.x * 0.78 - mov.x * 0.015, tam.y * 0.19)
	# Rayos: cuñas largas y transparentes hacia abajo a la izquierda.
	for i in 6:
		var a := deg_to_rad(112.0 + i * 13.0 + sin(_t * 0.25 + i * 1.7) * 2.5)
		var ancho := deg_to_rad(3.0 + (i % 3) * 2.0)
		var largo := tam.y * (1.3 + 0.2 * (i % 2))
		var p1 := sol + Vector2(cos(a - ancho), sin(a - ancho)) * largo
		var p2 := sol + Vector2(cos(a + ancho), sin(a + ancho)) * largo
		draw_colored_polygon(PackedVector2Array([sol, p1, p2]), Color(color_sol, 0.07))
	draw_circle(sol, 150.0, Color(color_sol, 0.08))
	draw_circle(sol, 96.0, Color(color_sol, 0.12))
	draw_circle(sol, 52.0, color_sol)
	# Un pequeño brillo descentrado: el sol "pintado", no un círculo perfecto liso.
	draw_circle(sol + Vector2(-14, -14), 18.0, Color(Color.WHITE, 0.35))


## Bruma con borde ondulado delante de las islas más lejanas.
func _dibujar_bruma(tam: Vector2) -> void:
	var pts := PackedVector2Array()
	var y := tam.y * 0.66
	for j in 25:
		var x := tam.x * j / 24.0
		pts.append(Vector2(x, y + sin(x * 0.01 + _t * 0.1) * 10.0))
	pts.append(Vector2(tam.x, tam.y))
	pts.append(Vector2(0, tam.y))
	draw_colored_polygon(pts, Color(cielo_abajo, 0.45))


## Nube: silueta de varias jorobas unidas, con base casi plana.
func _forma_nube(rng: RandomNumberGenerator) -> Dictionary:
	var jorobas: Array = []
	var x := -60.0
	while x < 60.0:
		var r := rng.randf_range(16.0, 34.0)
		jorobas.append(Vector2(x + r * 0.6, r))
		x += r * rng.randf_range(0.9, 1.3)
	var ancho := x + 60.0
	# Contorno superior: el punto más alto de las jorobas en cada x.
	var arriba := PackedVector2Array()
	var pasos := 28
	for i in pasos + 1:
		var px := -60.0 + ancho * i / pasos
		var py := -4.0
		for j in jorobas:
			var dx: float = px - j.x
			if absf(dx) < j.y:
				py = minf(py, -sqrt(j.y * j.y - dx * dx))
		arriba.append(Vector2(px, py))
	return {"arriba": arriba, "ancho": ancho}


func _dibujar_nube(c: Vector2, s: float, forma: Dictionary) -> void:
	var arriba: PackedVector2Array = forma["arriba"]
	var ancho: float = forma["ancho"]
	var cuerpo := PackedVector2Array()
	for p in arriba:
		cuerpo.append(c + p * s)
	# Base: curva suave hacia arriba en los extremos.
	var base := PackedVector2Array()
	for i in range(8, -1, -1):
		var k := float(i) / 8.0
		base.append(c + Vector2(-60.0 + ancho * k, 6.0 - 4.0 * absf(k - 0.5)) * s)
	var completa := cuerpo + base
	var sombra := cielo_abajo.lerp(color_nube, 0.55).darkened(0.05)
	draw_colored_polygon(completa, sombra)
	# Parte iluminada: la misma silueta subida y recortada antes de la base.
	var luz := PackedVector2Array()
	for p in arriba:
		luz.append(c + p * s)
	for i in range(8, -1, -1):
		var k := float(i) / 8.0
		luz.append(c + Vector2(-60.0 + ancho * k, -3.0 - 6.0 * sin(k * PI)) * s)
	draw_colored_polygon(luz, color_nube)
	# Toque de luz del sol en el borde superior derecho.
	var brillo := PackedVector2Array()
	for i in range(arriba.size() / 2, arriba.size()):
		brillo.append(c + (arriba[i] + Vector2(-1, 2)) * s)
	if brillo.size() > 1:
		draw_polyline(brillo, Color(color_sol.lightened(0.3), 0.8), 2.5 * s, true)


## Isla lejana: panza con estalactitas y una fila de árboles o rocas encima.
func _isla_lejana(rng: RandomNumberGenerator, capa: int) -> Dictionary:
	var ancho := rng.randf_range(0.06, 0.12) * (1.0 + capa * 0.4)
	var puntos := PackedVector2Array()
	var n := 16
	# Superficie (de izquierda a derecha).
	for i in n + 1:
		var t := float(i) / n
		puntos.append(Vector2((t - 0.5) * ancho, -0.012 * sin(t * PI) - rng.randf_range(0.0, 0.006)))
	# Panza con estalactitas (de derecha a izquierda).
	for i in range(n, -1, -1):
		var t := float(i) / n
		var hondo := sin(t * PI) * ancho * 0.55 * (0.55 + 0.45 * sin(t * PI * 2.0 + 1.0))
		if i % 3 == 1:
			hondo += ancho * rng.randf_range(0.05, 0.18) * sin(t * PI)
		puntos.append(Vector2((t - 0.5) * ancho * 0.94, 0.008 + hondo))
	var arboles: Array = []
	for i in rng.randi_range(2, 6):
		arboles.append(Vector2(rng.randf_range(-0.42, 0.42) * ancho, rng.randf_range(0.6, 1.2)))
	return {"capa": capa, "puntos": puntos, "arboles": arboles, "ancho": ancho,
			"cx": rng.randf(), "cy": rng.randf_range(0.40, 0.52) + capa * 0.08}


func _dibujar_isla(isla: Dictionary, tam: Vector2, mov: Vector2) -> void:
	var capa: int = isla["capa"]
	var factor := 0.03 + capa * 0.04
	# Más lejos = más parecida al color del cielo.
	# Se funde con el color del cielo a su altura: siempre más oscura que el cielo,
	# nunca un "agujero" más claro.
	var cielo_aqui := cielo_arriba.lerp(cielo_abajo, clampf(isla["cy"], 0.0, 1.0))
	var color := color_islas.lerp(cielo_aqui, 0.5 - capa * 0.2)
	var cx: float = isla["cx"] * tam.x
	var ox := fposmod(cx - mov.x * factor, tam.x * 1.5) - tam.x * 0.25
	var origen := Vector2(ox, isla["cy"] * tam.y - mov.y * factor * 0.4)
	var forma := PackedVector2Array()
	for p in isla["puntos"]:
		forma.append(origen + Vector2(p.x * tam.x, p.y * tam.x))
	draw_colored_polygon(forma, color)
	# Árboles en silueta (copas redondeadas o pinos según el ambiente).
	for a in isla["arboles"]:
		var base := origen + Vector2(a.x * tam.x, -0.008 * tam.x)
		var alto: float = a.y * (10.0 + capa * 6.0)
		if ambiente == "polen":
			draw_line(base, base + Vector2(0, -alto), color, 2.0 + capa)
			draw_circle(base + Vector2(0, -alto), alto * 0.55, color)
			draw_circle(base + Vector2(alto * 0.35, -alto * 0.8), alto * 0.4, color)
		elif ambiente == "cristal":
			draw_colored_polygon(PackedVector2Array([base + Vector2(-alto * 0.2, 0),
					base + Vector2(0, -alto * 1.6), base + Vector2(alto * 0.2, 0)]), color)
			draw_colored_polygon(PackedVector2Array([base + Vector2(alto * 0.1, 0),
					base + Vector2(alto * 0.45, -alto * 0.9), base + Vector2(alto * 0.5, 0)]), color)
		else:
			# Árboles secos: tronco y dos ramas.
			draw_line(base, base + Vector2(0, -alto), color, 2.0 + capa * 0.5)
			draw_line(base + Vector2(0, -alto * 0.6), base + Vector2(alto * 0.4, -alto), color, 1.5 + capa * 0.5)
			draw_line(base + Vector2(0, -alto * 0.45), base + Vector2(-alto * 0.35, -alto * 0.75), color, 1.5 + capa * 0.5)
	# Borde iluminado arriba (la luz viene de la derecha).
	var n: int = 17
	var borde := PackedVector2Array()
	for i in range(n / 2, n):
		borde.append(forma[i])
	draw_polyline(borde, Color(color_sol, 0.25 + capa * 0.1), 2.0, true)


## Partículas de ambiente: polen que flota, ceniza que cae o destellos de cristal.
func _dibujar_motas(tam: Vector2) -> void:
	for m in _motas:
		var fase: float = m["fase"]
		var x: float
		var y: float
		var color: Color
		match ambiente:
			"ceniza":
				x = fposmod(m["x"] + sin(_t * 0.5 + fase) * 0.01 + _t * 0.006, 1.0) * tam.x
				y = fposmod(m["y"] + _t * m["vel"], 1.0) * tam.y
				color = Color(0.85, 0.8, 0.78, 0.55) if int(fase * 10.0) % 4 else Color(Paleta.MAGMA, 0.8)
			"cristal":
				x = m["x"] * tam.x
				y = fposmod(m["y"] - _t * m["vel"] * 0.3, 1.0) * tam.y
				color = Color(0.65, 0.95, 1.0, 0.35 + 0.45 * absf(sin(_t * 1.5 + fase)))
			_:
				x = fposmod(m["x"] + _t * m["vel"] * 0.5, 1.0) * tam.x
				y = (m["y"] + sin(_t * 0.8 + fase) * 0.02) * tam.y
				color = Color(color_sol, 0.45)
		# Motas en rombo (hechas a mano), no círculos.
		var r: float = m["tam"]
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - r), Vector2(x + r * 0.7, y),
				Vector2(x, y + r), Vector2(x - r * 0.7, y)]), color)
