class_name Escaparate
extends Control
## Isla flotante con los campeones encima (pantalla de inicio y ficha de personaje).
## La roca es la textura pintada de la pradera con la luz del combate encima (sol
## arriba a la derecha, panza fría y oscura), con hierba, raíces y piezas pintadas
## del decorado (árbol, ruina, pino, flores...). Si falta el arte, roca lisa.

## Personajes que se muestran, de izquierda a derecha.
var ids: Array[String] = []
## Escala de los personajes (1 = tamaño de combate).
var escala: float = 1.6
## Ancho de la isla en proporción al control (0..1).
var ancho_isla: float = 0.86
## Personaje destacado (más grande y delante). -1 = ninguno.
var destacado: int = -1

var _t: float = 0.0
var _forma_arriba: PackedVector2Array
var _forma_abajo: PackedVector2Array
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# La roca pintada se repite a lo largo de la isla.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	resized.connect(_construir)
	_construir()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Silueta de la isla: borde de arriba casi plano con bultos suaves y panza irregular
## que termina en punta. Se calcula una vez (semilla fija: siempre la misma isla).
func _construir() -> void:
	_rng.seed = 41
	var w := size.x * ancho_isla
	var x0 := (size.x - w) / 2.0
	var y_sup := size.y * 0.62
	_forma_arriba = PackedVector2Array()
	var n := 24
	for i in n + 1:
		var k := float(i) / n
		var bulto := sin(k * PI * 3.0 + 0.6) * 5.0 + _rng.randf_range(-1.5, 1.5)
		# Bordes redondeados: baja un poco en los extremos.
		var caida := pow(absf(k - 0.5) * 2.0, 5.0) * 34.0
		_forma_arriba.append(Vector2(x0 + w * k, y_sup + bulto + caida))
	_forma_abajo = PackedVector2Array()
	var fondo := size.y * 0.98
	for i in range(n, -1, -1):
		var k := float(i) / n
		# Panza: parábola hacia la punta, con dientes irregulares.
		var hondo := (1.0 - pow(absf(k - 0.47) * 2.1, 1.6)) * (fondo - y_sup)
		var diente := _rng.randf_range(-8.0, 8.0) if i % 2 == 0 else _rng.randf_range(4.0, 14.0)
		# Siempre por debajo del borde de arriba en esa misma x (si no, el polígono
		# se cruza y no se puede rellenar).
		var arriba := _forma_arriba[i].y
		var y := y_sup + 12.0 + maxf(hondo, 0.0) + diente * maxf(hondo, 0.0) / (fondo - y_sup)
		_forma_abajo.append(Vector2(x0 + w * k, maxf(y, arriba + 6.0)))


func _superficie(x: float) -> float:
	for i in _forma_arriba.size() - 1:
		var a := _forma_arriba[i]
		var b := _forma_arriba[i + 1]
		if x >= a.x and x <= b.x:
			return lerpf(a.y, b.y, (x - a.x) / maxf(b.x - a.x, 0.001))
	return _forma_arriba[0].y


func _draw() -> void:
	if _forma_arriba.is_empty():
		return
	var flota := sin(_t * 1.1) * 4.0
	draw_set_transform(Vector2(0, flota))
	_dibujar_isla()
	_dibujar_personajes()
	_dibujar_decorado(true)
	draw_set_transform(Vector2.ZERO)


## Piezas pintadas de la pradera (v0.6.0) que adornan la isla: [archivo, x (0..1 del
## ancho de la isla), alto en px a escala 1, delante de los campeones].
const DECORADO := [
	["01-arbol", -0.04, 125.0, false], ["09-ruina", 0.9, 80.0, false],
	["04-arbusto", 0.2, 46.0, false], ["03-pino", 1.03, 110.0, false],
	["07-roca_musgo", 0.71, 40.0, false], ["06-flores", 0.36, 30.0, false],
	["11-setas", 0.6, 26.0, false],
	["05-hierba", 0.0, 34.0, true], ["06-flores", 0.98, 30.0, true], ["08-rocas", 0.52, 18.0, true],
]
const ROCA := "res://assets/mapas/pradera/roca.png"

var _texturas: Dictionary = {}


func _tex(ruta: String) -> Texture2D:
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[ruta]


func _dibujar_isla() -> void:
	var tinta := Paleta.TINTA
	var cuerpo := PackedVector2Array(_forma_arriba)
	cuerpo.append_array(_forma_abajo)
	var y_sup := size.y * 0.62
	var fondo := size.y * 0.98
	# Sombra proyectada en el aire (lejos, debajo), muy suave.
	var sombra := PackedVector2Array()
	for p in cuerpo:
		sombra.append(p + Vector2(12, 18))
	draw_colored_polygon(sombra, Color(tinta, 0.08))
	var roca := _tex(ROCA)
	if roca == null:
		draw_colored_polygon(cuerpo, Paleta.ROCA)
	else:
		# Roca pintada (la misma textura que el terreno de la pradera), repetida.
		var uvs := PackedVector2Array()
		for p in cuerpo:
			uvs.append(p / 260.0)
		draw_polygon(cuerpo, PackedColorArray([Color.WHITE]), uvs, roca)
	# Luz pintada encima: la roca se oscurece y se enfría hacia la panza (luz de cielo
	# rebotada), y el lado del sol (derecha) queda algo más cálido.
	var luz := PackedColorArray()
	for p in cuerpo:
		var hondo := clampf((p.y - y_sup) / (fondo - y_sup), 0.0, 1.0)
		var lado := clampf((p.x - size.x * 0.5) / (size.x * ancho_isla * 0.5), -1.0, 1.0)
		var c := Color("#2A2F4A").lerp(Color("#1C1E33"), hondo)
		c.a = 0.05 + pow(hondo, 0.8) * 0.72 - maxf(lado, 0.0) * 0.08
		luz.append(c)
	draw_polygon(cuerpo, luz)
	# Filo cálido justo bajo la hierba (la roca recibe el sol de lado).
	var filo := PackedVector2Array()
	for p in _forma_arriba:
		filo.append(p + Vector2(0, 14))
	for i in range(_forma_arriba.size() - 1, -1, -1):
		filo.append(_forma_arriba[i] + Vector2(0, 30))
	var tonos := PackedColorArray()
	for k in filo.size():
		tonos.append(Color(Paleta.ORO_ATARDECER, 0.16 if k < _forma_arriba.size() else 0.0))
	draw_polygon(filo, tonos)
	# Raíces colgando de la panza: trazos que se afinan, en dos tonos de corteza.
	for i in range(2, _forma_abajo.size() - 2, 3):
		var p := _forma_abajo[i] + Vector2(0, -4)
		var largo := 18.0 + (i * 7 % 5) * 7.0
		var vaiven := sin(_t * 1.6 + i) * 2.5
		var a := p + Vector2(-3 + vaiven * 0.5, largo * 0.45)
		var b := p + Vector2(2 + vaiven, largo)
		draw_line(p, a, Color("#3B2A20"), 4.0)
		draw_line(a, b, Color("#3B2A20"), 2.5)
		draw_line(p + Vector2(1, 0), a + Vector2(1, 0), Color("#6B4B34"), 1.5)
	# Hierba: franja de musgo con el borde de abajo deshilachado y briznas de dos verdes.
	var hierba := PackedVector2Array()
	for p in _forma_arriba:
		hierba.append(p + Vector2(0, -3))
	for i in range(_forma_arriba.size() - 1, -1, -1):
		var p := _forma_arriba[i]
		hierba.append(p + Vector2(0, 10.0 + (i % 3) * 4.0))
	var verdes := PackedColorArray()
	for k in hierba.size():
		verdes.append(Paleta.MUSGO.lightened(0.08) if k < _forma_arriba.size() else Paleta.MUSGO.darkened(0.25))
	draw_polygon(hierba, verdes)
	var brillo := PackedVector2Array()
	for p in _forma_arriba:
		brillo.append(p + Vector2(0, -2))
	draw_polyline(brillo, Color(Paleta.MUSGO.lightened(0.4), 0.8), 2.5)
	draw_polyline(brillo.slice(brillo.size() / 2), Color(Paleta.ORO_ATARDECER, 0.35), 2.0)
	_dibujar_decorado(false)


## Piezas pintadas de la pradera sobre la isla, con su sombra de contacto. Las de
## atrás van antes que los campeones y las de delante después.
func _dibujar_decorado(delante: bool) -> void:
	var w := size.x * ancho_isla
	var x0 := (size.x - w) / 2.0
	var e := escala / 1.45
	for d in DECORADO:
		if bool(d[3]) != delante:
			continue
		var tex := _tex("res://assets/decorado/pradera/%s.png" % d[0])
		if tex == null:
			continue
		var alto := float(d[2]) * e
		var tam := tex.get_size() * (alto / tex.get_height())
		var x := x0 + w * float(d[1])
		x = clampf(x, x0 + tam.x * 0.15, x0 + w - tam.x * 0.15)
		var y := _superficie(x) + 4.0
		DibujoPersonajes.elipse(self, Vector2(x, y - 1.0), Vector2(tam.x * 0.4, 4.0), Color(Paleta.TINTA, 0.18))
		var vaiven := sin(_t * 1.3 + float(d[1]) * 9.0) * 0.015 if alto > 60.0 else 0.0
		draw_set_transform(Vector2(x, y + sin(_t * 1.1) * 4.0), vaiven, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-tam.x * 0.5, -tam.y, tam.x, tam.y), false)
		draw_set_transform(Vector2(0, sin(_t * 1.1) * 4.0))


func _dibujar_personajes() -> void:
	if ids.is_empty():
		return
	var n := ids.size()
	var orden: Array[int] = []
	for i in n:
		if i != destacado:
			orden.append(i)
	if destacado >= 0:
		orden.append(destacado)  # El destacado se dibuja el último (delante).
	var x0 := size.x * (0.5 - ancho_isla * 0.36)
	var x1 := size.x * (0.5 + ancho_isla * 0.36)
	for i in orden:
		var x := lerpf(x0, x1, float(i) / maxf(n - 1, 1)) if n > 1 else size.x / 2.0
		var e := escala * (1.25 if i == destacado else 1.0)
		# Salto suave e independiente para cada uno (no todos a la vez).
		var salto := -absf(sin(_t * 2.2 + i * 1.7)) * 4.0
		var pie := Vector2(x, _superficie(x) + 1.0 + salto)
		# Mitad izquierda mira a la derecha y mitad derecha a la izquierda (hacia el centro).
		var espejo := 1.0 if x <= size.x / 2.0 + 1.0 else -1.0
		DibujoPersonajes.elipse(self, Vector2(x, _superficie(x) + 2.0), Vector2(26, 5) * e / 1.6,
				Color(Paleta.TINTA, 0.25))
		DibujoPersonajes.transformar(self, pie + Vector2(0, sin(_t * 1.1) * 4.0), 0.0, Vector2(e * espejo, e))
		DibujoPersonajes.dibujar(self, ids[i], _t + i * 0.7, 35.0 + sin(_t * 0.8 + i) * 12.0, 0.0, espejo)
		draw_set_transform(Vector2(0, sin(_t * 1.1) * 4.0))
