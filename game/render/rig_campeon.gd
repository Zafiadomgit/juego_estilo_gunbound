class_name RigCampeon
## Campeones pintados a mano, montados por capas (cuerpo, cabeza, arma y piezas
## móviles) y animados por código: nada se dibuja fotograma a fotograma.
##
## Las capas salen de las poses de reposo del rediseño (docs/arte/rediseno/poses/) con
## `tools/recortar_campeones.py`, que también escribe `data/rig_campeones.json` con la
## posición de cada capa, su pivote y cómo se mueve. Aquí solo se lee y se anima:
##   - respiración: el cuerpo entero se estira un poco en vertical (Lumen además flota);
##   - arma: gira hacia el ángulo de tiro (con un factor y un rango para que no se
##     desarme el dibujo) y retrocede al disparar;
##   - cabeza: cabecea suave y da un respingo al disparar;
##   - piezas y alas: oscilan cada una a su ritmo;
##   - golpe: el personaje tiembla, se echa hacia atrás y destella.
## Los efectos de disparo (fogonazo, humo, chispas) no están en las capas: los dibuja
## `render/efectos.gd`, por eso no se usan las poses 3-disparo y 4-golpe.
##
## Todo se dibuja con el origen en los pies y mirando a la derecha, igual que
## `DibujoPersonajes`; quien llama pasa su transformación en `base`.

const RUTA := "res://data/rig_campeones.json"

static var _datos: Dictionary = {}
static var _texturas: Dictionary = {}
static var _luz: Texture2D


static func _cargar() -> void:
	if not _datos.is_empty():
		return
	var texto := FileAccess.get_file_as_string(RUTA)
	var json: Variant = JSON.parse_string(texto)
	if json is Dictionary and (json as Dictionary).has("campeones"):
		_datos = (json as Dictionary)["campeones"]
	else:
		_datos = {"_vacio": true}


## ¿Hay versión pintada de este campeón?
static func tiene(id: String) -> bool:
	_cargar()
	return _datos.has(id)


## Alto aproximado en px de juego (para colocar el marcador encima).
static func alto(id: String) -> float:
	_cargar()
	if not _datos.has(id):
		return 78.0
	var minimo := 0.0
	var c: Dictionary = _datos[id]
	var escala := float(c["escala"])
	for capa: Dictionary in c["capas"]:
		minimo = minf(minimo, float(capa["pos"][1]) * escala)
	return -minimo


## Ancho y alto del campeón en reposo, en px de juego (para encajarlo en retratos).
static func tamano(id: String) -> Vector2:
	_cargar()
	if not _datos.has(id):
		return Vector2(50, 78)
	var c: Dictionary = _datos[id]
	var escala := float(c["escala"])
	var caja := Rect2()
	var primera := true
	for capa: Dictionary in c["capas"]:
		var tex := _textura(str(capa["textura"]))
		var r := Rect2(Vector2(float(capa["pos"][0]), float(capa["pos"][1])), tex.get_size())
		caja = r if primera else caja.merge(r)
		primera = false
	return caja.size * escala


static func _textura(ruta: String) -> Texture2D:
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta)
	return _texturas[ruta]


## Textura de luz suave (degradado radial) para el farol de Lumen.
static func _textura_luz() -> Texture2D:
	if _luz == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.86, 0.45, 0.85))
		g.set_color(1, Color(1.0, 0.75, 0.3, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_luz = t
	return _luz


## Dibuja al campeón y devuelve la boca del arma en coordenadas locales (pies = 0,0,
## mirando a la derecha). `retroceso` (0..1) es el empujón del disparo y `destello`
## (0..1) el del golpe recibido. `aspecto` es la skin (ver `Aspectos`).
static func dibujar(ci: CanvasItem, base: Transform2D, id: String, t: float, angulo: float,
		destello: float, retroceso: float = 0.0, aspecto: String = "") -> Vector2:
	_cargar()
	var c: Dictionary = _datos[id]
	var escala := float(c["escala"])
	# Transformación del cuerpo entero (pies como origen), en px de textura.
	var respiro := sin(t * 2.2)
	var cuerpo := Transform2D.IDENTITY
	var desplazar := Vector2.ZERO
	if c.get("flota", false):
		desplazar.y = (-5.0 + sin(t * 2.6) * 4.0) / escala
	if destello > 0.0:
		desplazar.x += sin(t * 70.0) * destello * 2.5 / escala
	cuerpo = Transform2D(-destello * 0.10, Vector2(escala * (1.0 - respiro * 0.008),
			escala * (1.0 + respiro * 0.014)), 0.0, desplazar * escala)
	var brillo := 1.0 + destello * 0.6
	var color := Color(brillo, brillo * (1.0 - destello * 0.2), brillo * (1.0 - destello * 0.25))
	var boca := Vector2(0, -40)
	for capa: Dictionary in c["capas"]:
		var tex := _textura(Aspectos.textura(str(capa["textura"]), aspecto))
		var pos := Vector2(float(capa["pos"][0]), float(capa["pos"][1]))
		var local := _movimiento(capa, t, angulo, retroceso)
		ci.draw_set_transform_matrix(base * cuerpo * local)
		ci.draw_texture(tex, pos, color)
		if str(capa["tipo"]) == "arma" and capa.has("boca"):
			var b := Vector2(float(capa["boca"][0]), float(capa["boca"][1]))
			boca = cuerpo * local * b
	if c.has("luz"):
		# Luz del farol: late despacio y se aviva al disparar.
		var l: Array = c["luz"]
		var r := float(l[2]) * (1.0 + 0.08 * sin(t * 3.3) + retroceso * 0.4)
		ci.draw_set_transform_matrix(base * cuerpo)
		ci.draw_texture_rect(_textura_luz(), Rect2(Vector2(float(l[0]), float(l[1])) - Vector2(r, r) * 1.5,
				Vector2(r, r) * 3.0), false, Color(1, 1, 1, 0.55 + 0.15 * sin(t * 3.3)))
	ci.draw_set_transform_matrix(base)
	return boca


## Transformación propia de una capa (giro alrededor de su pivote), en px de textura.
static func _movimiento(capa: Dictionary, t: float, angulo: float, retroceso: float) -> Transform2D:
	if not capa.has("pivote"):
		return Transform2D.IDENTITY
	var pivote := Vector2(float(capa["pivote"][0]), float(capa["pivote"][1]))
	var giro := 0.0
	var mover := Vector2.ZERO
	var escala := Vector2.ONE
	match str(capa["tipo"]):
		"arma":
			# El arma sigue al ángulo de tiro, amortiguado y limitado para no desarmar
			# el dibujo. Ángulo hacia arriba = giro negativo en pantalla.
			var rango: Array = capa.get("rango", [-30.0, 30.0])
			var grados := (angulo - float(capa.get("angulo", 0.0))) * float(capa.get("factor", 1.0))
			grados = clampf(grados, float(rango[0]), float(rango[1]))
			giro = -deg_to_rad(grados)
			# Retroceso: hacia atrás a lo largo del cañón.
			mover = Vector2(-cos(giro), -sin(giro)) * retroceso * 16.0
		"cabeza":
			giro = sin(t * 1.9) * 0.03 - retroceso * 0.12
			mover = Vector2(0, sin(t * 2.2 + 0.6) * 1.5)
		"ala":
			var aleteo := sin(t * float(capa.get("ritmo", 9.0)))
			giro = deg_to_rad(aleteo * float(capa.get("oscila", 4.0)))
			escala = Vector2(1.0 - absf(aleteo) * 0.08, 1.0)
		_:
			var fase := float(capa["pivote"][0]) * 0.01
			giro = deg_to_rad(sin(t * float(capa.get("ritmo", 1.5)) + fase) * float(capa.get("oscila", 3.0)))
			giro -= retroceso * 0.08
	return Transform2D(0.0, mover + pivote) * Transform2D(giro, escala, 0.0, Vector2.ZERO) \
			* Transform2D(0.0, -pivote)
