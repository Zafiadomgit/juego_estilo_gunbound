class_name Fondo
extends Node2D
## Fondo pintado a mano (docs/direccion-de-arte.md §2 y §3), todo por código:
##   - Cielo en bandas suaves con pinceladas horizontales: se pinta una vez en una
##     textura pequeña al cambiar de mapa y se estira (el filtrado suaviza el trazo).
##   - Astro: sol blando con halo y rayos diagonales; en el bosque de cristal, luna fría
##     con estrellas.
##   - Nubes de cúmulo pintadas por masas: base plana en sombra azul gris, cima
##     iluminada crema y borde de luz dorada.
##   - Islas lejanas en tres capas de parallax, con forma de punta de roca invertida
##     facetada, hierba arriba, raíces y cascadas que caen al vacío, y elementos de
##     mundo pequeños (ruinas y pinos, rocas y braseros, cristales).
##   - Mar de nubes abajo, que tapa la base de las islas y da sensación de altura.
##   - Partículas del bioma (polen, ceniza o destellos de cristal).
## El fondo nunca compite con un proyectil: menos contraste y nada de blancos puros.
## Es solo decorado: usa `float` y tiempo real porque no afecta a la simulación.
##
## Desde v0.6.0, si el bioma tiene ilustración pintada (`assets/mapas/<bioma>/fondo.jpg`,
## ver `tools/procesar_arte_ia.py`), se usa esa imagen con un poco de parallax y encima
## solo las partículas; lo dibujado por código queda de reserva.

## Carpeta de arte de cada ambiente.
const CARPETAS := {"polen": "pradera", "ceniza": "ceniza", "cristal": "cristal"}
## Usar las ilustraciones pintadas cuando existan.
static var usar_pintado: bool = true

var camara: Camera2D
## Colores del bioma (se rellenan con `configurar`; por defecto, la pradera).
var cielo_arriba: Color = Paleta.CIELO_DIA
var cielo_abajo: Color = Paleta.CIELO_CLARO.lerp(Paleta.CREMA_SOL, 0.35)
var color_sol: Color = Paleta.CREMA_SOL
var color_islas: Color = Paleta.CIELO_CLARO.lerp(Paleta.CIELO_DIA, 0.25)
var color_nube: Color = Paleta.NUBE
## Partículas de ambiente: "polen", "ceniza" o "cristal".
var ambiente: String = "polen"
## Altura del astro (0 = arriba, 1 = abajo) y si es luna.
var altura_astro: float = 0.2
var es_luna: bool = false

var _t: float = 0.0
var _nubes: Array[Dictionary] = []
var _islas: Array[Dictionary] = []
var _motas: Array[Dictionary] = []
var _estrellas: Array[Vector3] = []
var _mar: Array[Dictionary] = []
var _cielo: ImageTexture
var _pintado: Texture2D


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
	es_luna = ambiente == "cristal"
	altura_astro = float(p.get("altura_astro", 60 if ambiente == "ceniza" else 20)) / 100.0
	_pintado = null
	var ruta := "res://assets/mapas/%s/fondo.jpg" % CARPETAS.get(ambiente, "pradera")
	if usar_pintado and ResourceLoader.exists(ruta):
		_pintado = load(ruta)
	_crear_decorado()


func _crear_decorado() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # Decorado fijo; no hace falta que dependa de la partida.
	_pintar_cielo(rng)
	_nubes.clear()
	for i in 6:
		_nubes.append({
			"x": rng.randf(), "y": rng.randf_range(0.10, 0.38),
			"escala": rng.randf_range(0.8, 1.5), "vel": rng.randf_range(0.003, 0.008),
			"capa": rng.randf_range(0.2, 0.6), "bolas": _forma_nube(rng),
		})
	_islas.clear()
	for capa in 3:
		for i in 3:
			_islas.append(_isla_lejana(rng, capa))
	_mar.clear()
	for capa in 2:
		var x := -0.1
		while x < 1.6:
			var r := rng.randf_range(0.05, 0.11) * (1.0 + capa * 0.35)
			_mar.append({"x": x, "r": r, "capa": capa, "dy": rng.randf_range(-0.02, 0.02)})
			x += r * rng.randf_range(0.9, 1.3)
	_motas.clear()
	for i in 40:
		_motas.append({"x": rng.randf(), "y": rng.randf(), "vel": rng.randf_range(0.01, 0.04),
				"fase": rng.randf_range(0.0, TAU), "tam": rng.randf_range(1.5, 3.5)})
	_estrellas.clear()
	if es_luna:
		for i in 70:
			_estrellas.append(Vector3(rng.randf(), rng.randf_range(0.0, 0.55), rng.randf_range(0.6, 2.0)))


## Cielo pintado en una textura de 256 x 144: bandas de color con el borde movido
## por pinceladas horizontales y un poco de grano. Se pinta solo al cambiar de mapa.
func _pintar_cielo(rng: RandomNumberGenerator) -> void:
	var ancho := 256
	var alto := 144
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGB8)
	var trazos := PackedFloat32Array()
	trazos.resize(alto * 4)
	for i in trazos.size():
		trazos[i] = rng.randf()
	var bandas := 7.0
	for y in alto:
		for x in ancho:
			# Pincelada: desplaza el borde de banda con ruido estirado en horizontal.
			var fila := y * 4 + int(x / 64.0) % 4
			var mezcla := fmod(x / 64.0, 1.0)
			var trazo := lerpf(trazos[fila], trazos[(fila + 1) % trazos.size()], mezcla)
			var k := (float(y) + (trazo - 0.5) * 6.0) / alto
			# (se limita antes de la potencia: pow de un negativo da NaN y sale negro)
			k = pow(clampf(k, 0.0, 1.0), 0.9)
			# Bandas suaves: escalones con una transición corta.
			var escalon := floorf(k * bandas)
			var dentro := k * bandas - escalon
			var kb := (escalon + smoothstep(0.75, 1.0, dentro)) / bandas
			var c := cielo_arriba.lerp(cielo_abajo, kb)
			c = c.lightened((trazo - 0.5) * 0.04)
			img.set_pixel(x, y, c)
	_cielo = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tam := get_viewport_rect().size
	var mov := Vector2.ZERO
	if camara:
		mov = camara.get_screen_center_position()
	if _pintado:
		_dibujar_pintado(tam, mov)
		return
	if _cielo:
		draw_texture_rect(_cielo, Rect2(Vector2.ZERO, tam), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, tam), cielo_arriba)
	for e in _estrellas:
		var brillo := 0.45 + 0.4 * absf(sin(_t * 0.9 + e.x * 40.0))
		_estrella(Vector2(e.x * tam.x, e.y * tam.y), e.z, Color(color_sol, brillo))
	_dibujar_astro(tam, mov)
	# Islas lejanas, de la más lejana a la más cercana, con el mar de nubes entre medias.
	for capa in 3:
		for isla in _islas:
			if isla["capa"] == capa:
				_dibujar_isla(isla, tam, mov)
		if capa == 0:
			_dibujar_mar(tam, mov, 0)
	_dibujar_mar(tam, mov, 1)
	for n in _nubes:
		var x: float = fposmod(n["x"] * tam.x * 1.4 + _t * n["vel"] * tam.x
				- mov.x * 0.04 * n["capa"], tam.x * 1.4) - tam.x * 0.2
		_dibujar_nube(Vector2(x, n["y"] * tam.y), n["escala"], n["bolas"])
	_dibujar_motas(tam)


## Ilustración pintada que cubre la pantalla (recortando lo que sobre) con un
## parallax muy lento según la cámara y un balanceo mínimo, más las partículas.
func _dibujar_pintado(tam: Vector2, mov: Vector2) -> void:
	var tex := _pintado.get_size()
	var escala := maxf(tam.x / tex.x, tam.y / tex.y) * 1.08
	var dibujo := tex * escala
	var sobra := dibujo - tam
	var desplaza := Vector2(clampf(-mov.x * 0.02, -sobra.x / 2.0, sobra.x / 2.0),
			clampf(-mov.y * 0.015 + sin(_t * 0.15) * 3.0, -sobra.y / 2.0, sobra.y / 2.0))
	draw_texture_rect(_pintado, Rect2(-sobra / 2.0 + desplaza, dibujo), false)
	for e in _estrellas:
		# Algunas estrellas titilan por encima de las pintadas.
		if e.z > 1.4:
			var brillo := 0.25 + 0.35 * absf(sin(_t * 0.9 + e.x * 40.0))
			_estrella(Vector2(e.x * tam.x, e.y * tam.y * 0.5), e.z * 0.8, Color(color_sol, brillo))
	_dibujar_motas(tam)


## Sol blando (o luna fría) con halo en capas y rayos diagonales suaves.
func _dibujar_astro(tam: Vector2, mov: Vector2) -> void:
	var c := Vector2(tam.x * 0.78 - mov.x * 0.015, tam.y * altura_astro)
	var radio := 46.0 if not es_luna else 34.0
	if not es_luna:
		for i in 4:
			var a := deg_to_rad(118.0 + i * 15.0 + sin(_t * 0.2 + i * 1.7) * 2.0)
			var ancho := deg_to_rad(2.5 + (i % 2) * 2.5)
			var largo := tam.y * 1.4
			var p1 := c + Vector2(cos(a - ancho), sin(a - ancho)) * largo
			var p2 := c + Vector2(cos(a + ancho), sin(a + ancho)) * largo
			draw_colored_polygon(PackedVector2Array([c, p1, p2]), Color(color_sol, 0.06))
	# Halo: varios círculos muy transparentes, como veladuras.
	for i in 5:
		draw_circle(c, radio * (1.4 + i * 0.55), Color(color_sol, 0.05))
	draw_circle(c, radio, color_sol.darkened(0.04))
	if es_luna:
		# Mares de la luna: manchas algo más oscuras.
		draw_circle(c + Vector2(-9, -6), 9.0, Color(cielo_abajo, 0.35))
		draw_circle(c + Vector2(10, 8), 6.0, Color(cielo_abajo, 0.3))
		draw_circle(c + Vector2(4, -14), 4.0, Color(cielo_abajo, 0.25))
	else:
		# Pinceladas de luz dentro del sol (no un disco liso).
		draw_circle(c + Vector2(-radio * 0.25, -radio * 0.25), radio * 0.55, Color(Color.WHITE, 0.18))
		draw_arc(c, radio * 0.82, deg_to_rad(200), deg_to_rad(320), 16, Color(Color.WHITE, 0.15), 5.0)


## Nube de cúmulo: bolas de distintos tamaños con la base recortada plana.
func _forma_nube(rng: RandomNumberGenerator) -> Array:
	var bolas: Array = []
	var x := -70.0
	while x < 70.0:
		var r := rng.randf_range(18.0, 36.0) * (1.0 - absf(x) / 140.0)
		bolas.append(Vector3(x, -r * 0.55 - rng.randf_range(0.0, 10.0), r))
		x += r * rng.randf_range(0.7, 1.1)
	# Una o dos bolas encima, para la cima.
	for i in rng.randi_range(1, 2):
		var r := rng.randf_range(20.0, 30.0)
		bolas.append(Vector3(rng.randf_range(-30.0, 30.0), -r - 18.0, r))
	return bolas


func _dibujar_nube(c: Vector2, s: float, bolas: Array) -> void:
	var sombra := cielo_abajo.lerp(color_nube, 0.45).lerp(Color("#7F95A8"), 0.15)
	var luz := color_nube
	var oro := color_sol.lerp(Color("#F2C46B"), 0.5)
	# 1) Masa en sombra (con la base plana: las bolas no bajan de y = 0).
	for b: Vector3 in bolas:
		_bola_cortada(c + Vector2(b.x, b.y) * s, b.z * s, c.y + 4.0 * s, sombra)
	# 2) Cima iluminada: la misma masa algo más pequeña y subida hacia el sol.
	for b: Vector3 in bolas:
		_bola_cortada(c + Vector2(b.x + b.z * 0.12, b.y - b.z * 0.18) * s, b.z * 0.82 * s,
				c.y - 6.0 * s, luz)
	# 3) Borde de luz dorada arriba a la derecha de las bolas más altas.
	for b: Vector3 in bolas:
		if b.y < -b.z * 0.6:
			draw_arc(c + Vector2(b.x + b.z * 0.12, b.y - b.z * 0.18) * s, b.z * 0.8 * s,
					deg_to_rad(-80), deg_to_rad(-10), 10, Color(oro, 0.75), 2.5 * s, true)


## Círculo sin la parte que queda por debajo de `corte` (base plana de la nube).
func _bola_cortada(centro: Vector2, r: float, corte: float, color: Color) -> void:
	if centro.y + r <= corte:
		draw_circle(centro, r, color)
		return
	var puntos := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		puntos.append(centro + Vector2(cos(a), sin(a)) * r)
	# Parte de abajo hasta el corte.
	var dy := clampf(corte - centro.y, -r, r)
	var dx := sqrt(maxf(r * r - dy * dy, 0.0))
	if dy > 0.0:
		puntos.append(centro + Vector2(r, 0))
		puntos.append(centro + Vector2(dx, dy))
		puntos.append(centro + Vector2(-dx, dy))
		puntos.append(centro + Vector2(-r, 0))
	draw_colored_polygon(puntos, color)


## Isla lejana: punta de roca invertida, con caras (facetas) y detalles encima.
func _isla_lejana(rng: RandomNumberGenerator, capa: int) -> Dictionary:
	var ancho := rng.randf_range(0.045, 0.09) * (1.0 + capa * 0.35)
	var hondo := ancho * rng.randf_range(1.1, 1.7)
	var n := 7
	var arriba := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		arriba.append(Vector2((t - 0.5) * ancho, -0.006 * sin(t * PI) - rng.randf_range(0.0, 0.004)))
	# Punta: el borde baja en escalones irregulares hasta un vértice algo desplazado.
	var punta := Vector2(rng.randf_range(-0.15, 0.15) * ancho, hondo)
	var izquierda := PackedVector2Array()
	var derecha := PackedVector2Array()
	for i in range(1, 4):
		var t := float(i) / 4.0
		# Se estrecha rápido al principio (panza redonda) y luego cae en punta.
		var curva := Vector2(0, 0)
		curva.x = sin(t * PI) * 0.12 * ancho
		izquierda.append(arriba[0].lerp(punta, t * t) + Vector2(-curva.x + rng.randf_range(-0.06, 0.04) * ancho, 0))
		derecha.append(arriba[n].lerp(punta, t * t) + Vector2(curva.x + rng.randf_range(-0.04, 0.06) * ancho, 0))
	var detalles: Array = []
	for i in rng.randi_range(1, 3):
		detalles.append(Vector3(rng.randf_range(-0.38, 0.38) * ancho, rng.randf_range(0.6, 1.2),
				float(rng.randi() % 3)))
	var cascada := rng.randf() < 0.55
	return {"capa": capa, "arriba": arriba, "izquierda": izquierda, "derecha": derecha,
			"punta": punta, "detalles": detalles, "ancho": ancho, "cascada": cascada,
			"cascada_x": rng.randf_range(-0.3, 0.3) * ancho,
			"cx": rng.randf(), "cy": rng.randf_range(0.42, 0.52) + capa * 0.07}


func _dibujar_isla(isla: Dictionary, tam: Vector2, mov: Vector2) -> void:
	var capa: int = isla["capa"]
	var factor := 0.03 + capa * 0.04
	# Perspectiva atmosférica: cuanto más lejos, más se funde con el cielo de su altura.
	var cielo_aqui := cielo_arriba.lerp(cielo_abajo, clampf(isla["cy"], 0.0, 1.0))
	var base := color_islas.lerp(cielo_aqui, 0.62 - capa * 0.18)
	var luz := base.lerp(color_sol, 0.18 + capa * 0.05)
	var sombra := base.darkened(0.12 + capa * 0.04)
	var hierba := base.lerp(Color("#7FB04A") if ambiente == "polen" else (Color("#5FB3A1") if ambiente == "cristal" else Color("#8C8580")), 0.25 + capa * 0.1)
	var cx: float = isla["cx"] * tam.x
	var ox := fposmod(cx - mov.x * factor, tam.x * 1.5) - tam.x * 0.25
	var o := Vector2(ox, isla["cy"] * tam.y - mov.y * factor * 0.4)
	var e := tam.x
	var arriba: PackedVector2Array = isla["arriba"]
	var izquierda: PackedVector2Array = isla["izquierda"]
	var derecha: PackedVector2Array = isla["derecha"]
	var punta: Vector2 = isla["punta"]
	# Cascada detrás de la roca: cae al vacío y se deshace.
	if isla["cascada"]:
		var x0: float = isla["cascada_x"]
		var arriba_c := o + Vector2(x0 * e, 0.004 * e)
		var largo := tam.y * (0.35 + capa * 0.1)
		draw_rect(Rect2(arriba_c + Vector2(-2.0 - capa, 0), Vector2(4.0 + capa * 2.0, largo)),
				Color(cielo_abajo.lerp(Color.WHITE, 0.3), 0.35))
		for k in 4:
			var y := fposmod(_t * 40.0 + k * largo / 4.0, largo)
			draw_rect(Rect2(arriba_c + Vector2(-1.0, y), Vector2(2.0 + capa, 10.0)),
					Color(Color.WHITE, 0.25 * (1.0 - y / largo)))
	# Caras de la roca: cada tramo entre el borde y la punta es un triángulo; las que
	# miran a la derecha (al sol) más claras.
	var borde := PackedVector2Array([arriba[0]])
	borde.append_array(izquierda)
	borde.append(punta)
	var borde_d := PackedVector2Array([arriba[arriba.size() - 1]])
	borde_d.append_array(derecha)
	borde_d.append(punta)
	var centro := Vector2(0, 0.25 * punta.y)
	var cuerpo := PackedVector2Array()
	for p in arriba:
		cuerpo.append(o + p * e)
	for p in derecha:
		cuerpo.append(o + p * e)
	cuerpo.append(o + punta * e)
	for i in range(izquierda.size() - 1, -1, -1):
		cuerpo.append(o + izquierda[i] * e)
	draw_colored_polygon(cuerpo, base)
	for i in borde.size() - 1:
		draw_colored_polygon(PackedVector2Array([o + centro * e, o + borde[i] * e, o + borde[i + 1] * e]),
				sombra if i % 2 == 0 else base.darkened(0.06))
	for i in borde_d.size() - 1:
		draw_colored_polygon(PackedVector2Array([o + centro * e, o + borde_d[i] * e, o + borde_d[i + 1] * e]),
				luz if i % 2 == 0 else base.lerp(luz, 0.5))
	# Raíces y lianas que cuelgan del borde superior.
	for i in 3:
		var p := o + arriba[1 + i * 2] * e + Vector2(0, 0.008 * e)
		var largo := (6.0 + i * 5.0) * (1.0 + capa * 0.5)
		draw_line(p, p + Vector2(sin(_t * 0.6 + i) * 1.5, largo), sombra, 1.0 + capa * 0.5)
	# Hierba arriba, con el borde iluminado del lado del sol.
	var techo := PackedVector2Array()
	for p in arriba:
		techo.append(o + p * e + Vector2(0, -1.5))
	for i in range(arriba.size() - 1, -1, -1):
		techo.append(o + arriba[i] * e + Vector2(0, 0.006 * e))
	draw_colored_polygon(techo, hierba)
	var brillo := PackedVector2Array()
	for i in range(arriba.size() / 2, arriba.size()):
		brillo.append(o + arriba[i] * e + Vector2(0, -1.5))
	draw_polyline(brillo, Color(color_sol, 0.35 + capa * 0.1), 1.5 + capa * 0.5, true)
	# Elementos de mundo, pequeños y lejanos.
	for d: Vector3 in isla["detalles"]:
		var pie := o + Vector2(d.x * e, -0.004 * e)
		var alto: float = d.y * (9.0 + capa * 6.0)
		_detalle(pie, alto, int(d.z), base.darkened(0.08), luz, capa)


## Ruinas y pinos (pradera), rocas y braseros (ceniza), cristales (cristal).
func _detalle(pie: Vector2, alto: float, tipo: int, color: Color, luz: Color, capa: int) -> void:
	match ambiente:
		"cristal":
			var c := Color("#7FE8FF").lerp(color, 0.55 - capa * 0.12)
			draw_colored_polygon(PackedVector2Array([pie + Vector2(-alto * 0.22, 0),
					pie + Vector2(0, -alto * 1.5), pie + Vector2(alto * 0.22, 0)]), c)
			draw_colored_polygon(PackedVector2Array([pie + Vector2(0, -alto * 1.5),
					pie + Vector2(alto * 0.22, 0), pie + Vector2(alto * 0.05, 0)]), c.lightened(0.25))
			draw_colored_polygon(PackedVector2Array([pie + Vector2(alto * 0.15, 0),
					pie + Vector2(alto * 0.45, -alto * 0.8), pie + Vector2(alto * 0.5, 0)]), c)
		"ceniza":
			if tipo == 0:
				# Brasero: cuenco con una llama.
				draw_rect(Rect2(pie + Vector2(-alto * 0.25, -alto * 0.35), Vector2(alto * 0.5, alto * 0.35)), color)
				draw_circle(pie + Vector2(0, -alto * 0.5), alto * 0.2 * (1.0 + 0.15 * sin(_t * 6.0)),
						Color(Paleta.MAGMA, 0.55 - capa * 0.1))
			else:
				# Columna de basalto rota.
				draw_rect(Rect2(pie + Vector2(-alto * 0.15, -alto), Vector2(alto * 0.3, alto)), color)
				draw_rect(Rect2(pie + Vector2(alto * 0.02, -alto), Vector2(alto * 0.13, alto)), luz.darkened(0.1))
		_:
			if tipo == 0:
				# Ruina: dos columnas y un dintel.
				var piedra := color.lerp(luz, 0.35)
				draw_rect(Rect2(pie + Vector2(-alto * 0.45, -alto), Vector2(alto * 0.18, alto)), piedra)
				draw_rect(Rect2(pie + Vector2(alto * 0.25, -alto * 0.7), Vector2(alto * 0.18, alto * 0.7)), piedra)
				draw_rect(Rect2(pie + Vector2(-alto * 0.5, -alto * 1.08), Vector2(alto * 0.62, alto * 0.14)), piedra)
			else:
				# Pino estilizado: tres pisos de copa.
				draw_line(pie, pie + Vector2(0, -alto * 0.3), color, 1.5 + capa * 0.5)
				for k in 3:
					var y := -alto * (0.25 + k * 0.28)
					var w := alto * (0.38 - k * 0.09)
					draw_colored_polygon(PackedVector2Array([pie + Vector2(-w, y), pie + Vector2(0, y - alto * 0.42),
							pie + Vector2(w, y)]), color)
					draw_colored_polygon(PackedVector2Array([pie + Vector2(0, y - alto * 0.42),
							pie + Vector2(w, y), pie + Vector2(w * 0.2, y)]), color.lerp(luz, 0.4))


## Mar de nubes: hilera de bolas grandes abajo que tapa la base de las islas.
func _dibujar_mar(tam: Vector2, mov: Vector2, capa: int) -> void:
	var y0 := tam.y * (0.88 + capa * 0.06)
	var sombra := cielo_abajo.lerp(color_nube, 0.3 + capa * 0.2).lerp(Color("#7F95A8"), 0.1)
	var luz := cielo_abajo.lerp(color_nube, 0.6 + capa * 0.2)
	var desplaza := fposmod(-mov.x * (0.05 + capa * 0.05) + _t * (3.0 + capa * 2.0), tam.x * 1.2)
	draw_rect(Rect2(Vector2(0, y0), Vector2(tam.x, tam.y - y0)), sombra)
	for b in _mar:
		if b["capa"] != capa:
			continue
		var x: float = fposmod(b["x"] * tam.x + desplaza, tam.x * 1.6) - tam.x * 0.3
		var r: float = b["r"] * tam.x * 0.75
		var c := Vector2(x, y0 + b["dy"] * tam.y)
		draw_circle(c, r, sombra)
		draw_circle(c + Vector2(r * 0.12, -r * 0.16), r * 0.82, Color(luz, 0.9))
	# Veladura de bruma por encima de la capa lejana.
	if capa == 0:
		draw_rect(Rect2(Vector2(0, y0 - 30.0), Vector2(tam.x, tam.y)), Color(cielo_abajo, 0.18))


func _estrella(c: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 2.0), c + Vector2(r * 0.5, 0),
			c + Vector2(0, r * 2.0), c + Vector2(-r * 0.5, 0)]), color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 2.0, 0), c + Vector2(0, r * 0.5),
			c + Vector2(r * 2.0, 0), c + Vector2(0, -r * 0.5)]), color)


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
		var r: float = m["tam"]
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - r), Vector2(x + r * 0.7, y),
				Vector2(x, y + r), Vector2(x - r * 0.7, y)]), color)
