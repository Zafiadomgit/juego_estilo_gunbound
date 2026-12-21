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
		destello: float, retroceso: float = 0.0, aspecto: String = "", pose: Dictionary = {}) -> Vector2:
	_cargar()
	var c: Dictionary = _datos[id]
	var escala := float(c["escala"])
	# Estado de la animación que manda quien dibuja (ver PersonajeRender):
	#   paso: fase de la zancada (radianes, avanza con la distancia recorrida);
	#   andar: 0..1, cuánto está caminando (se funde al pararse);
	#   carga: 0..1 mientras se carga la potencia (-1 si no);
	#   disparo: segundos desde el último disparo (-1 si no hay).
	var paso := float(pose.get("paso", 0.0))
	var andar := float(pose.get("andar", 0.0))
	var carga := maxf(0.0, float(pose.get("carga", -1.0)))
	var tiro := float(pose.get("disparo", -1.0))
	var flota: bool = c.get("flota", false)
	var respiro := sin(t * 2.2)
	# Todo esto en px de juego, con los pies como origen.
	var desplazar := Vector2.ZERO
	var giro := -destello * 0.10
	var estirar := Vector2(1.0 - respiro * 0.008, 1.0 + respiro * 0.014)
	if flota:
		desplazar.y = -5.0 + sin(t * 2.6) * 4.0
	if destello > 0.0:
		desplazar.x += sin(t * 70.0) * destello * 2.5
	# Caminar: el cuerpo sube en cada paso (más bajo al apoyar), se balancea y se
	# inclina hacia delante. Los que flotan solo se inclinan y aletean más.
	if andar > 0.0:
		var bote := absf(sin(paso))
		if flota:
			giro += 0.10 * andar
			desplazar.y += -sin(paso * 0.5) * 2.0 * andar
		else:
			desplazar.y -= bote * 2.6 * andar
			giro += (0.05 + sin(paso) * 0.035) * andar
			estirar *= Vector2(1.0 + (1.0 - bote) * 0.03 * andar, 1.0 - (1.0 - bote) * 0.04 * andar)
	# Cargar el tiro: se agacha y se echa atrás; tiembla al acercarse al máximo.
	if carga > 0.0:
		estirar *= Vector2(1.0 + carga * 0.05, 1.0 - carga * 0.08)
		giro -= carga * 0.07
		if carga > 0.7:
			desplazar.x += sin(t * 55.0) * (carga - 0.7) * 3.0
	# Disparo: culatazo con muelle (se va hacia atrás, se estira y vuelve rebotando).
	if tiro >= 0.0 and tiro < 0.9:
		var muelle := exp(-tiro * 5.0) * cos(tiro * 10.0)
		desplazar.x -= muelle * 10.0
		desplazar.y -= maxf(0.0, muelle) * 2.0
		giro -= muelle * 0.16
		estirar *= Vector2(1.0 - muelle * 0.08, 1.0 + muelle * 0.12)
	var cuerpo := Transform2D(giro, estirar * escala, 0.0, desplazar)
	var brillo := 1.0 + destello * 0.6
	var color := Color(brillo, brillo * (1.0 - destello * 0.2), brillo * (1.0 - destello * 0.25))
	var boca := Vector2(0, -40)
	# Caminando y con su aspecto original: fotogramas pintados de la hoja de caminar
	# en lugar de las capas. Al arrancar y al pararse se funden las dos (las capas por
	# debajo, la hoja encima) para que no haya un salto de pose. Las capas se siguen
	# recorriendo siempre para saber dónde queda la boca del arma (la guía de tiro).
	var original := aspecto == "" or aspecto == Aspectos.ORIGINAL
	var hoja := _hoja_caminar(id) if original else null
	var a_hoja := smoothstep(0.05, 0.9, andar) if hoja else 0.0
	# Disparo pintado (v0.7.3): al soltar el tiro se ven los fotogramas 3-6 de la hoja
	# de disparo (culatazo, retroceso, recuperación y vuelta a la guardia). Entra casi
	# de golpe (el culatazo tiene que notarse) y sale fundiéndose con las capas.
	var hoja_tiro := _hoja(id, "disparo") if original and tiro >= 0.0 and tiro < DURACION_TIRO else null
	var cuadro_tiro := 0.0
	if hoja_tiro:
		cuadro_tiro = 2.0 + minf(3.999, tiro / DURACION_TIRO * 4.6)
		var a_tiro := smoothstep(0.0, 0.04, tiro) * (1.0 - smoothstep(DURACION_TIRO - 0.18, DURACION_TIRO, tiro))
		if a_tiro > a_hoja:
			hoja = hoja_tiro
			a_hoja = a_tiro
		else:
			hoja_tiro = null
	var a_capas := 1.0 if a_hoja < 0.5 else (1.0 - a_hoja) * 2.0
	var color_capas := color
	color_capas.a *= a_capas
	for capa: Dictionary in c["capas"]:
		var tex := _textura(Aspectos.textura(str(capa["textura"]), aspecto))
		var pos := Vector2(float(capa["pos"][0]), float(capa["pos"][1]))
		var local := _movimiento(capa, t, angulo, retroceso)
		if str(capa["tipo"]) == "arma" and capa.has("boca"):
			boca = cuerpo * local * Vector2(float(capa["boca"][0]), float(capa["boca"][1]))
		if a_capas < 0.01:
			continue
		ci.draw_set_transform_matrix(base * cuerpo * local)
		var banda := _banda_piernas(id, capa)
		if banda > 0.0 and andar > 0.01:
			_dibujar_con_piernas(ci, tex, pos, color_capas, banda, paso, andar)
		else:
			ci.draw_texture(tex, pos, color_capas)
	if a_hoja > 0.01:
		var color_hoja := color
		color_hoja.a *= minf(1.0, a_hoja * 2.0)
		if hoja_tiro:
			_dibujar_cuadro(ci, base, hoja, id, cuadro_tiro, desplazar, giro, color_hoja)
		else:
			_dibujar_hoja(ci, base, hoja, id, paso, desplazar, giro, color_hoja)
	if c.has("luz") and a_capas > 0.99:
		# Luz del farol: late despacio y se aviva al disparar.
		var l: Array = c["luz"]
		var r := float(l[2]) * (1.0 + 0.08 * sin(t * 3.3) + retroceso * 0.4)
		ci.draw_set_transform_matrix(base * cuerpo)
		ci.draw_texture_rect(_textura_luz(), Rect2(Vector2(float(l[0]), float(l[1])) - Vector2(r, r) * 1.5,
				Vector2(r, r) * 3.0), false, Color(1, 1, 1, 0.55 + 0.15 * sin(t * 3.3)))
	ci.draw_set_transform_matrix(base)
	return boca


## Hojas de caminar pintadas: tira horizontal de FOTOGRAMAS celdas con los pies abajo
## en el centro de cada una (ver tools/procesar_caminar.py).
const FOTOGRAMAS := 6
const MARGEN_HOJA := 6.0
## Ajuste de tamaño de cada hoja para que case con el campeón por capas (la IA pinta
## el cañón y el cuerpo con otras proporciones).
const AJUSTE_HOJA := {"brasa": 0.85}
static var _hojas: Dictionary = {}


## Segundos que dura la hoja de disparo tras soltar el tiro.
const DURACION_TIRO := 0.62
## Igual que AJUSTE_HOJA, para las hojas de disparo.
const AJUSTE_TIRO := {"brasa": 1.0, "cirro": 1.0, "raiz": 1.22, "coral": 1.18}


static func _hoja_caminar(id: String) -> Texture2D:
	return _hoja(id, "caminar")


## Hoja pintada `tipo` (caminar, disparo) del campeón, o null si no tiene.
static func _hoja(id: String, tipo: String) -> Texture2D:
	var clave := id + "/" + tipo
	if not _hojas.has(clave):
		var ruta := "res://assets/campeones/%s/%s.png" % [id, tipo]
		_hojas[clave] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _hojas[clave]


## Un fotograma suelto de una hoja (cuadro con decimales: mezcla con el siguiente),
## sin el bote de la zancada. Para la hoja de disparo.
static func _dibujar_cuadro(ci: CanvasItem, base: Transform2D, hoja: Texture2D, id: String,
		cuadro: float, desplazar: Vector2, giro: float, color: Color) -> void:
	var celda := Vector2(hoja.get_width() / float(FOTOGRAMAS), hoja.get_height())
	var escala := alto(id) * float(AJUSTE_TIRO.get(id, 1.0)) / (celda.y - 2.0 * MARGEN_HOJA)
	ci.draw_set_transform_matrix(base * Transform2D(giro * 0.4, Vector2(escala, escala), 0.0,
			Vector2(desplazar.x, minf(0.0, desplazar.y))))
	var rect := Rect2(-celda.x * 0.5, -celda.y + MARGEN_HOJA, celda.x, celda.y)
	var i := int(cuadro)
	ci.draw_texture_rect_region(hoja, rect, Rect2(i * celda.x, 0.0, celda.x, celda.y), color)
	var mezcla := smoothstep(0.55, 1.0, cuadro - floorf(cuadro))
	if mezcla > 0.01 and i + 1 < FOTOGRAMAS:
		var c2 := color
		c2.a *= mezcla
		ci.draw_texture_rect_region(hoja, rect, Rect2((i + 1) * celda.x, 0.0, celda.x, celda.y), c2)


## Un fotograma de la hoja, elegido por la fase de la zancada (un ciclo de la hoja =
## una zancada, así los pies no patinan) y escalado a la altura del campeón por capas.
static func _dibujar_hoja(ci: CanvasItem, base: Transform2D, hoja: Texture2D, id: String,
		paso: float, desplazar: Vector2, giro: float, color: Color) -> void:
	var fase := fposmod(paso, TAU) / TAU * FOTOGRAMAS
	var cuadro := int(fase) % FOTOGRAMAS
	var siguiente := (cuadro + 1) % FOTOGRAMAS
	var celda := Vector2(hoja.get_width() / float(FOTOGRAMAS), hoja.get_height())
	var escala := alto(id) * float(AJUSTE_HOJA.get(id, 1.0)) / (celda.y - 2.0 * MARGEN_HOJA)
	# Las hojas vienen con el cuerpo clavado (tools/procesar_caminar.py); el bote se pone
	# aquí: el cuerpo sube en los fotogramas 3 y 6 (pie en el aire) y baja en los apoyos.
	var bote := (cos(2.0 * (fposmod(paso, TAU) - 2.5 / FOTOGRAMAS * TAU)) * 0.5 + 0.5)
	var sube := bote * celda.y * 0.035
	var aplasta := 1.0 + (0.5 - bote) * 0.04
	ci.draw_set_transform_matrix(base * Transform2D(giro * 0.4, Vector2(escala / aplasta, escala * aplasta),
			0.0, Vector2(desplazar.x, -sube * escala)))
	var rect := Rect2(-celda.x * 0.5, -celda.y + MARGEN_HOJA, celda.x, celda.y)
	ci.draw_texture_rect_region(hoja, rect, Rect2(cuadro * celda.x, 0.0, celda.x, celda.y), color)
	# Fundido corto al siguiente fotograma: la IA repinta cada uno un poco distinto y el
	# salto seco "hierve"; mezclando el final de cada fotograma se ve continuo.
	var mezcla := smoothstep(0.6, 1.0, fase - floorf(fase))
	if mezcla > 0.01:
		var c2 := color
		c2.a *= mezcla
		ci.draw_texture_rect_region(hoja, rect, Rect2(siguiente * celda.x, 0.0, celda.x, celda.y), c2)


## Qué fracción (desde abajo) de la capa son piernas que se mueven al andar; 0 = nada.
const PIERNAS := {"brasa": 0.42, "cirro": 0.30, "raiz": 0.36}
## Altura del paso y vaivén del pie, en px de textura.
const ALZA := 16.0
const VAIVEN := 12.0


static func _banda_piernas(id: String, capa: Dictionary) -> float:
	var tipo := str(capa["tipo"])
	if tipo == "cuerpo":
		return float(PIERNAS.get(id, 0.0))
	if str(capa["textura"]).ends_with("patas.png") and id == "coral":
		return 1.0
	return 0.0


## Dibuja la capa como una malla y mueve sus pies: la mitad trasera y la delantera
## levantan el pie por turnos (fase `paso`) y lo adelantan/atrasan. Lo de encima de la
## banda de piernas no se toca, y el centro se estira suave para que no haya cortes.
static func _dibujar_con_piernas(ci: CanvasItem, tex: Texture2D, pos: Vector2, color: Color,
		banda: float, paso: float, andar: float) -> void:
	var tam := tex.get_size()
	const COLS := 8
	const FILAS := 5
	# Filas: una para el tronco (sin deformar) y el resto repartidas en la banda.
	var vs: Array[float] = [0.0]
	for i in FILAS:
		vs.append(1.0 - banda + banda * float(i) / float(FILAS - 1))
	var alza_t := maxf(0.0, sin(paso))
	var alza_d := maxf(0.0, -sin(paso))
	var colores := PackedColorArray([color, color, color, color])
	var malla: Array = []
	for fila in vs.size():
		var v: float = vs[fila]
		var peso := clampf((v - (1.0 - banda)) / banda, 0.0, 1.0)
		peso = peso * peso * (3.0 - 2.0 * peso) * andar
		var linea := PackedVector2Array()
		for col in COLS + 1:
			var u := float(col) / COLS
			# 0 = pie trasero, 1 = delantero, con transición suave en el centro.
			var lado := clampf((u - 0.5) / 0.16, -1.0, 1.0) * 0.5 + 0.5
			var alza := lerpf(alza_t, alza_d, lado)
			var vaiven := lerpf(cos(paso), -cos(paso), lado)
			linea.append(pos + Vector2(u, v) * tam + Vector2(vaiven * VAIVEN, -alza * ALZA) * peso)
		malla.append(linea)
	for fila in vs.size() - 1:
		var a: PackedVector2Array = malla[fila]
		var b: PackedVector2Array = malla[fila + 1]
		for col in COLS:
			var u0 := float(col) / COLS
			var u1 := float(col + 1) / COLS
			ci.draw_primitive(PackedVector2Array([a[col], a[col + 1], b[col + 1], b[col]]), colores,
					PackedVector2Array([Vector2(u0, vs[fila]), Vector2(u1, vs[fila]),
					Vector2(u1, vs[fila + 1]), Vector2(u0, vs[fila + 1])]), tex)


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
			# Retroceso: hacia atrás a lo largo del cañón, y la boca salta hacia arriba.
			mover = Vector2(-cos(giro), -sin(giro)) * retroceso * 30.0
			giro -= retroceso * 0.3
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
