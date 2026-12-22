class_name Clasificatoria
## Partidas clasificatorias (v0.7.2), primera versión.
##
## - Cada jugador tiene unos **puntos de liga (PL)**. Se empieza con 1000.
## - Tras cada partida clasificatoria se suman o restan con la fórmula de Elo: ganar a
##   alguien con más puntos da más que ganar a alguien con menos.
## - Las primeras `PARTIDAS_COLOCACION` partidas mueven más los puntos (K mayor), para
##   que cada uno llegue antes a su sitio.
## - Los puntos dan una liga (Bronce, Plata, Oro, Platino, Diamante, Maestro) con tres
##   divisiones cada una (III → II → I); Maestro no tiene divisiones.
##
## Por ahora se guarda en el móvil (`user://clasificatoria.cfg`) y cada móvil calcula
## sus propios puntos con los del rival, que llegan en el saludo de la sala. Antes de
## publicar hay que moverlo a Supabase y validar el resultado en el servidor (ver
## docs/clasificatoria.md): en local se puede trucar.

## Apagada hasta que el servidor valide los resultados (hoy se pueden trucar).
const ACTIVA := false
const RUTA := "user://clasificatoria.cfg"
const INICIAL := 1000
const PARTIDAS_COLOCACION := 10
const K_COLOCACION := 48.0
const K_NORMAL := 28.0
## Mínimo que se gana o se pierde (que siempre se note la partida).
const MINIMO := 5

## Ligas: [clave de texto, puntos donde empieza, color].
const LIGAS := [
	["LIGA_BRONCE", 0, Color("#C27A42")],
	["LIGA_PLATA", 1100, Color("#C9D2DE")],
	["LIGA_ORO", 1250, Color("#F2C14E")],
	["LIGA_PLATINO", 1400, Color("#5FD6C8")],
	["LIGA_DIAMANTE", 1550, Color("#7FA8FF")],
	["LIGA_MAESTRO", 1700, Color("#C58CFF")],
]
const DIVISIONES := ["III", "II", "I"]

static var puntos: int = INICIAL
static var partidas: int = 0
static var victorias: int = 0
static var racha: int = 0
static var mejor: int = INICIAL
static var _cargado := false


static func cargar() -> void:
	if _cargado:
		return
	_cargado = true
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		puntos = int(c.get_value("liga", "puntos", INICIAL))
		partidas = int(c.get_value("liga", "partidas", 0))
		victorias = int(c.get_value("liga", "victorias", 0))
		racha = int(c.get_value("liga", "racha", 0))
		mejor = int(c.get_value("liga", "mejor", puntos))


static func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("liga", "puntos", puntos)
	c.set_value("liga", "partidas", partidas)
	c.set_value("liga", "victorias", victorias)
	c.set_value("liga", "racha", racha)
	c.set_value("liga", "mejor", mejor)
	c.save(RUTA)


## Índice de liga (0 = Bronce … 5 = Maestro) para unos puntos.
static func liga(p: int) -> int:
	var i := 0
	for k in LIGAS.size():
		if p >= int(LIGAS[k][1]):
			i = k
	return i


## División dentro de la liga: 0 = III, 1 = II, 2 = I. Bronce empieza en 0 pero sus
## divisiones van de 950 en adelante para no dejar a nadie "sin liga".
static func division(p: int) -> int:
	var i := liga(p)
	if i == LIGAS.size() - 1:
		return 2
	var desde := 950 if i == 0 else int(LIGAS[i][1])
	var hasta := int(LIGAS[i + 1][1])
	return clampi(int(float(p - desde) / float(hasta - desde) * 3.0), 0, 2)


static func color(p: int) -> Color:
	return LIGAS[liga(p)][2]


## "Oro II", "Maestro"…
static func nombre(p: int) -> String:
	var i := liga(p)
	var n := Textos.t(LIGAS[i][0])
	return n if i == LIGAS.size() - 1 else "%s %s" % [n, DIVISIONES[division(p)]]


## Probabilidad de ganar (Elo) contra un rival con `rival` puntos.
static func esperado(mios: int, rival: int) -> float:
	return 1.0 / (1.0 + pow(10.0, float(rival - mios) / 400.0))


## Cambio de puntos: `resultado` 1 gana, 0.5 empate, 0 pierde.
static func cambio(mios: int, rival: int, resultado: float, jugadas: int) -> int:
	var k := K_COLOCACION if jugadas < PARTIDAS_COLOCACION else K_NORMAL
	var d := k * (resultado - esperado(mios, rival))
	var r := int(round(d))
	if resultado == 1.0:
		r = maxi(r, MINIMO)
	elif resultado == 0.0:
		r = mini(r, -MINIMO)
	return r


## Suma una partida y devuelve {cambio, antes, despues, liga_antes, liga_despues}.
static func sumar(resultado: float, rival: int) -> Dictionary:
	cargar()
	var antes := puntos
	var d := cambio(puntos, rival, resultado, partidas)
	puntos = maxi(0, puntos + d)
	partidas += 1
	if resultado == 1.0:
		victorias += 1
		racha = maxi(racha, 0) + 1
	elif resultado == 0.0:
		racha = mini(racha, 0) - 1
	mejor = maxi(mejor, puntos)
	guardar()
	return {"cambio": puntos - antes, "antes": antes, "despues": puntos,
			"liga_antes": nombre(antes), "liga_despues": nombre(puntos)}


static func en_colocacion() -> bool:
	cargar()
	return partidas < PARTIDAS_COLOCACION


## Emblema de la liga en píxel (tools/generar_ui_pixel.py): escudo del metal de la
## liga, con alas a partir de Plata. Encima, estrellas de la división (1 en III, 2 en
## II, 3 en I) o una corona en Maestro. `r` es el radio aproximado en px.
const METALES := ["bronce", "plata", "oro", "platino", "diamante", "maestro"]
const ESTRELLA := ["..#..", ".###.", "#####", ".#.#."]
const CORONA := ["#.#.#", "#####", "#####"]


static func dibujar_emblema(ci: CanvasItem, c: Vector2, r: float, p: int) -> void:
	var i := liga(p)
	var tex := PixelUI.textura("emblema_" + METALES[i])
	if tex == null:
		return
	# Escala entera para no deformar los píxeles (1x mide ~100 px de ancho).
	var escala := maxf(1.0, roundf(r * 2.6 / tex.get_width()))
	var tam := tex.get_size() * escala
	ci.draw_texture_rect(tex, Rect2((c - tam / 2.0).round(), tam), false)
	var celda := PixelUI.P * escala
	var centro := c + Vector2(0, -celda * 0.5)
	if i == LIGAS.size() - 1:
		_matriz(ci, CORONA, centro, celda, Color("#FFE08A"))
	else:
		var n := division(p) + 1
		for k in n:
			_matriz(ci, ESTRELLA, centro + Vector2((k - (n - 1) / 2.0) * celda * 5.0, 0), celda, Color("#FFE08A"))


## Dibuja una matriz de "#" centrada en `c`, con contorno de tinta.
static func _matriz(ci: CanvasItem, filas: Array, c: Vector2, celda: float, color: Color) -> void:
	var origen := (c - Vector2(filas[0].length(), filas.size()) * celda / 2.0).round()
	for pasada in 2:
		for y in filas.size():
			for x in str(filas[y]).length():
				if str(filas[y])[x] != "#":
					continue
				var q := origen + Vector2(x, y) * celda
				if pasada == 0:
					ci.draw_rect(Rect2(q - Vector2(celda, celda) * 0.34, Vector2(celda, celda) * 1.68), PixelUI.TINTA)
				else:
					ci.draw_rect(Rect2(q, Vector2(celda, celda)), color)


## Solo para pruebas.
static func reiniciar() -> void:
	puntos = INICIAL
	partidas = 0
	victorias = 0
	racha = 0
	mejor = INICIAL
	_cargado = true
