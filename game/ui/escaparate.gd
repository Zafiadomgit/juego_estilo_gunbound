class_name Escaparate
extends Control
## Isla flotante con los campeones encima (pantalla de inicio y ficha de personaje).
## Todo dibujado por código con la misma luz que el combate: sol arriba a la derecha,
## sombreado en dos tonos, contorno de tinta más grueso abajo, hierba y raíces.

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
		var caida := pow(absf(k - 0.5) * 2.0, 6.0) * 18.0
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
	draw_set_transform(Vector2.ZERO)


func _dibujar_isla() -> void:
	var tinta := Paleta.TINTA
	var cuerpo := PackedVector2Array(_forma_arriba)
	cuerpo.append_array(_forma_abajo)
	# Sombra proyectada en el aire (lejos, debajo).
	var sombra := PackedVector2Array()
	for p in cuerpo:
		sombra.append(p + Vector2(10, 14))
	draw_colored_polygon(sombra, Color(tinta, 0.12))
	# Contorno oscuro suave (estilo pintado: sin línea de tinta dura).
	for contorno in Geometry2D.offset_polygon(cuerpo, 3.0):
		draw_colored_polygon(contorno, Color(tinta, 0.6))
	# Roca facetada como las islas del fondo: tiras de triángulos entre el borde de
	# arriba y la panza, cada uno con su tono según mire hacia el sol (arriba a la
	# derecha) o hacia la sombra.
	draw_colored_polygon(cuerpo, Paleta.ROCA_SOMBRA)
	var n := _forma_arriba.size()
	var sol := Vector2(0.6, -0.8)
	for i in n - 1:
		var a := _forma_arriba[i] + Vector2(0, 8)
		var b := _forma_arriba[i + 1] + Vector2(0, 8)
		var c1 := _forma_abajo[n - 1 - i]
		var d := _forma_abajo[n - 2 - i]
		var medio_a := a.lerp(c1, 0.45 + 0.1 * sin(i * 2.1))
		var medio_b := b.lerp(d, 0.45 + 0.1 * sin(i * 2.1 + 1.0))
		for tri in [[a, b, medio_a], [b, medio_b, medio_a], [medio_a, medio_b, c1], [medio_b, d, c1]]:
			var p0: Vector2 = tri[0]
			var p1: Vector2 = tri[1]
			var p2: Vector2 = tri[2]
			var normal := (p1 - p0).cross(p2 - p0)
			var lado := (p1 + p2 - p0 * 2.0).normalized()
			var luz := clampf(0.5 + 0.5 * Vector2(lado.y, -lado.x).dot(sol) * signf(normal) + sin(i * 3.7) * 0.15, 0.0, 1.0)
			var hondo := clampf((p0.y + p1.y + p2.y) / 3.0 / size.y - 0.62, 0.0, 0.4) * 1.4
			var tono := Paleta.ROCA_SOMBRA.lerp(Paleta.ROCA, luz).lerp(Paleta.ROCA.lightened(0.15), maxf(luz - 0.7, 0.0) * 2.0)
			draw_colored_polygon(PackedVector2Array(tri), tono.darkened(hondo))
	# Panza más oscura y un filo de luz cálida en el lado del sol.
	var panza := PackedVector2Array()
	for i in range(_forma_abajo.size()):
		panza.append(_forma_abajo[i])
	for i in range(_forma_abajo.size() - 1, -1, -1):
		panza.append(_forma_abajo[i] + Vector2(0, -10))
	draw_colored_polygon(panza, Color(tinta, 0.25))
	for i in range(n / 2, n - 1):
		var k := float(i - n / 2) / float(n / 2)
		draw_line(_forma_arriba[i] + Vector2(0, 10), _forma_arriba[i + 1] + Vector2(0, 10),
				Color(Paleta.ORO_ATARDECER, 0.25 * k), 3.0)
	# Gemas incrustadas (color de magma, como las vetas del terreno).
	for g in [Vector2(0.3, 0.8), Vector2(0.62, 0.76), Vector2(0.48, 0.88)]:
		var p := Vector2(size.x * g.x, size.y * g.y)
		var gema := PackedVector2Array([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)])
		draw_colored_polygon(gema, Paleta.MAGMA)
		draw_line(p + Vector2(-1, -3), p + Vector2(2, 0), Paleta.ORO_ATARDECER, 1.5)
	# Raíces colgando de la panza.
	for i in range(2, _forma_abajo.size() - 2, 4):
		var p := _forma_abajo[i]
		var largo := 14.0 + (i * 7 % 5) * 5.0
		var vaiven := sin(_t * 1.6 + i) * 2.0
		draw_polyline(PackedVector2Array([p, p + Vector2(-2 + vaiven, largo * 0.5), p + Vector2(1 + vaiven * 1.5, largo)]),
				Color("#4A3426"), 2.0)
	# Hierba: franja de musgo con borde dentado y briznas.
	var hierba := PackedVector2Array()
	for p in _forma_arriba:
		hierba.append(p + Vector2(0, -3))
	for i in range(_forma_arriba.size() - 1, -1, -1):
		var p := _forma_arriba[i]
		hierba.append(p + Vector2(0, 12.0 + (i % 2) * 6.0))
	var borde_hierba := PackedVector2Array()
	for p in hierba:
		borde_hierba.append(p + Vector2(0, 2.5))
	draw_colored_polygon(borde_hierba, Color(tinta, 0.35))
	draw_colored_polygon(hierba, Paleta.MUSGO)
	var brillo := PackedVector2Array()
	for p in _forma_arriba:
		brillo.append(p + Vector2(0, -2))
	draw_polyline(brillo, Paleta.MUSGO.lightened(0.35), 3.0)
	# Brillo dorado del sol en la mitad derecha del césped.
	draw_polyline(brillo.slice(brillo.size() / 2), Color(Paleta.ORO_ATARDECER, 0.45), 2.0)
	for i in range(0, _forma_arriba.size() - 1):
		var a := _forma_arriba[i]
		for k in 2:
			var x := a.x + 8.0 + k * 11.0
			var y := _superficie(x) - 2.0
			var alto := 6.0 + ((i + k) % 3) * 3.0
			var vaiven := sin(_t * 2.0 + x * 0.05) * 2.0
			draw_line(Vector2(x, y), Vector2(x + vaiven, y - alto), Paleta.MUSGO.darkened(0.15), 2.0)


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
