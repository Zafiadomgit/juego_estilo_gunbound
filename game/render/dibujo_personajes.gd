class_name DibujoPersonajes
## Dibujo vectorial de los personajes, por código (sin imágenes). Lo usan el combate
## (`PersonajeRender`) y los retratos de la pantalla de selección.
##
## Todo se dibuja con el origen en los pies y mirando a la derecha; quien llama
## voltea con `draw_set_transform`. `t` es el tiempo en segundos (solo animación de
## decorado), `angulo` el ángulo de tiro en grados y `destello` (0..1) el flash al
## recibir daño. Devuelve la posición de la boca del cañón (para la guía de tiro).
##
## Siluetas (docs/hito2.md):
##   Brasa: gólem de roca con grietas de magma y cañón-brazo.
##   Cirro: planeador de madera clara con vela triangular y lanzadardos fino.
##   Raíz:  tortuga con caparazón de musgo y raíces, y un tronco hueco de mortero.

const COLOR_VELA := Color("#F3E4CB")
const COLOR_VELA_RAYA := Color("#3D8BFF")
const COLOR_MADERA := Color("#C8945E")
const COLOR_MADERA_CLARA := Color("#E2B884")
const COLOR_CAPARAZON := Color("#5E7A44")
const COLOR_PIEL_TORTUGA := Color("#9DA77A")
const COLOR_CORTEZA := Color("#6B4A33")


static func dibujar(ci: CanvasItem, id: String, t: float, angulo: float, destello: float) -> Vector2:
	match id:
		"cirro":
			return _cirro(ci, t, angulo, destello)
		"raiz":
			return _raiz(ci, t, angulo, destello)
		_:
			return _brasa(ci, t, angulo, destello)


## Color principal de cada personaje (bordes de tarjetas, iconos).
static func color_principal(id: String) -> Color:
	match id:
		"cirro":
			return COLOR_VELA_RAYA
		"raiz":
			return COLOR_CAPARAZON
		_:
			return Paleta.MAGMA


# --- Brasa ---------------------------------------------------------------------------

static func _brasa(ci: CanvasItem, t: float, angulo: float, destello: float) -> Vector2:
	var respiro := sin(t * 2.4) * 1.2
	var roca := Paleta.ROCA.lerp(Color.WHITE, destello * 0.6)
	var roca_clara := Paleta.ROCA.lerp(Paleta.CREMA_SOL, 0.22).lerp(Color.WHITE, destello * 0.6)
	var oscura := Paleta.ROCA_SOMBRA
	var tinta := Paleta.TINTA
	# Piernas y brazo trasero.
	capsula(ci, Vector2(-10, -12), Vector2(-10, -2), 6.5, oscura, tinta)
	capsula(ci, Vector2(9, -12), Vector2(9, -2), 6.5, oscura, tinta)
	capsula(ci, Vector2(-16, -30 + respiro), Vector2(-22, -16 + respiro), 6.0, oscura, tinta)
	# Cuerpo: dos bolas de roca con contorno.
	var cuerpo := Vector2(0, -26 + respiro)
	ci.draw_circle(cuerpo, 21.5, tinta)
	ci.draw_circle(cuerpo + Vector2(-5, -9), 15.5, tinta)
	ci.draw_circle(cuerpo, 19.5, roca)
	ci.draw_circle(cuerpo + Vector2(-5, -9), 13.5, roca)
	ci.draw_circle(cuerpo + Vector2(-8, -12), 7.0, roca_clara)
	# Grieta de magma en el pecho, con brillo.
	var brillo := 0.55 + 0.25 * sin(t * 3.1)
	var grieta := PackedVector2Array([cuerpo + Vector2(-4, -12), cuerpo + Vector2(1, -5),
			cuerpo + Vector2(-3, 1), cuerpo + Vector2(3, 8), cuerpo + Vector2(0, 14)])
	ci.draw_polyline(grieta, Color(Paleta.MAGMA, 0.35 * brillo), 7.0, true)
	ci.draw_polyline(grieta, Paleta.MAGMA, 2.6, true)
	ci.draw_polyline(PackedVector2Array([cuerpo + Vector2(1, -5), cuerpo + Vector2(9, -8)]), Paleta.MAGMA, 2.0, true)
	# Cabeza y ojos.
	var cabeza := cuerpo + Vector2(8, -19)
	ci.draw_circle(cabeza, 11.5, tinta)
	ci.draw_circle(cabeza, 9.5, roca)
	ci.draw_circle(cabeza + Vector2(-3, -3), 4.0, roca_clara)
	var ojo := Paleta.ORO_ATARDECER.lerp(Paleta.MAGMA, 0.3)
	ci.draw_circle(cabeza + Vector2(4, 0), 3.4, Color(Paleta.MAGMA, 0.35))
	ci.draw_circle(cabeza + Vector2(4, 0), 2.0, ojo)
	ci.draw_circle(cabeza + Vector2(-1, 0), 1.7, ojo)
	# Cañón-brazo orientado al ángulo de tiro.
	var direccion := _direccion(angulo)
	var hombro := cuerpo + Vector2(6, 2)
	var boca := hombro + direccion * 26.0
	capsula(ci, hombro, boca, 7.5, oscura, tinta)
	ci.draw_circle(boca, 6.5, tinta)
	ci.draw_circle(boca, 5.0, Color(Paleta.MAGMA, 0.4 + 0.2 * brillo))
	ci.draw_circle(boca, 3.0, Paleta.ORO_ATARDECER)
	# Brasas que suben de la cabeza.
	for k in 3:
		var fase := fmod(t * 0.7 + k * 0.33, 1.0)
		var p := cabeza + Vector2(-4 + k * 4 + sin(t * 2.0 + k) * 2.0, -8 - fase * 22.0)
		ci.draw_circle(p, 1.8 * (1.0 - fase), Color(Paleta.MAGMA, 1.0 - fase))
	return boca


# --- Cirro ---------------------------------------------------------------------------

static func _cirro(ci: CanvasItem, t: float, angulo: float, destello: float) -> Vector2:
	var tinta := Paleta.TINTA
	var flota := sin(t * 2.0) * 1.5
	var madera := COLOR_MADERA.lerp(Color.WHITE, destello * 0.6)
	var madera_clara := COLOR_MADERA_CLARA.lerp(Color.WHITE, destello * 0.6)
	var vela := COLOR_VELA.lerp(Color.WHITE, destello * 0.5)
	# Patín de aterrizaje.
	ci.draw_line(Vector2(-18, -3), Vector2(16, -3), tinta, 5.0)
	ci.draw_line(Vector2(-18, -3), Vector2(16, -3), Paleta.ROCA_SOMBRA, 2.5)
	ci.draw_line(Vector2(-8, -3), Vector2(-6, -12 + flota), tinta, 3.0)
	ci.draw_line(Vector2(8, -3), Vector2(6, -12 + flota), tinta, 3.0)
	# Mástil y vela triangular que ondea un poco.
	var base_mastil := Vector2(-4, -22 + flota)
	var punta := Vector2(-6, -66 + flota)
	ci.draw_line(base_mastil, punta, tinta, 4.5)
	ci.draw_line(base_mastil, punta, COLOR_CORTEZA, 2.5)
	var ondeo := sin(t * 3.0) * 3.0
	var tela := PackedVector2Array([punta + Vector2(2, 2), Vector2(-30 + ondeo, -28 + flota),
			Vector2(-4, -26 + flota)])
	ci.draw_colored_polygon(_inflar(tela, 2.0), tinta)
	ci.draw_colored_polygon(tela, vela)
	# Raya de color en la vela.
	var raya := PackedVector2Array([punta.lerp(tela[1], 0.45) + Vector2(1, 0), punta.lerp(tela[1], 0.62),
			Vector2(-4, -26 + flota).lerp(punta, 0.38), Vector2(-4, -26 + flota).lerp(punta, 0.55)])
	ci.draw_colored_polygon(PackedVector2Array([raya[0], raya[1], raya[2], raya[3]]), COLOR_VELA_RAYA)
	# Banderín en la punta.
	ci.draw_colored_polygon(PackedVector2Array([punta, punta + Vector2(-12 + ondeo, 3), punta + Vector2(0, 6)]),
			Paleta.CORAL)
	# Casco: óvalo de madera con contorno.
	var casco := Vector2(2, -20 + flota)
	_elipse(ci, casco, Vector2(21, 11), tinta)
	_elipse(ci, casco, Vector2(19, 9), madera)
	_elipse(ci, casco + Vector2(-3, -4), Vector2(12, 3.5), madera_clara)
	for k in 3:
		ci.draw_line(casco + Vector2(-12 + k * 9, -6), casco + Vector2(-10 + k * 9, 7), Color(tinta, 0.35), 1.2)
	# Ojo-ventanilla con gafas.
	var ojo := casco + Vector2(11, -3)
	ci.draw_circle(ojo, 7.0, tinta)
	ci.draw_circle(ojo, 5.5, Paleta.CIELO_CLARO)
	ci.draw_circle(ojo + Vector2(1.5, 0), 2.4, tinta)
	ci.draw_circle(ojo + Vector2(-1.5, -2), 1.4, Color.WHITE)
	# Lanzadardos: tubo fino apoyado en la proa.
	var direccion := _direccion(angulo)
	var hombro := casco + Vector2(6, 4)
	var boca := hombro + direccion * 28.0
	capsula(ci, hombro, boca, 3.6, Paleta.ROCA_SOMBRA, tinta)
	ci.draw_circle(boca, 4.6, tinta)
	ci.draw_circle(boca, 3.0, COLOR_VELA_RAYA.lerp(Color.WHITE, 0.3))
	# Hilos de viento alrededor.
	for k in 2:
		var fase := fmod(t * 0.8 + k * 0.5, 1.0)
		var y := -40.0 - k * 14.0 + flota
		var x0 := -34.0 + fase * 40.0
		ci.draw_line(Vector2(x0, y), Vector2(x0 + 14, y), Color(Color.WHITE, 0.6 * (1.0 - fase)), 2.0)
	return boca


# --- Raíz ----------------------------------------------------------------------------

static func _raiz(ci: CanvasItem, t: float, angulo: float, destello: float) -> Vector2:
	var tinta := Paleta.TINTA
	var respiro := sin(t * 1.6) * 0.8
	var piel := COLOR_PIEL_TORTUGA.lerp(Color.WHITE, destello * 0.6)
	var caparazon := COLOR_CAPARAZON.lerp(Color.WHITE, destello * 0.5)
	var musgo := Paleta.MUSGO.lerp(Color.WHITE, destello * 0.5)
	# Patas cortas.
	for x in [-17.0, -5.0, 9.0]:
		capsula(ci, Vector2(x, -10), Vector2(x, -2), 5.5, piel.darkened(0.25), tinta)
	# Cabeza (delante, a la derecha) con brote de hojas.
	var cabeza := Vector2(22, -18 + respiro)
	capsula(ci, Vector2(10, -16), cabeza, 7.5, piel, tinta)
	ci.draw_circle(cabeza, 9.5, tinta)
	ci.draw_circle(cabeza, 8.0, piel)
	ci.draw_circle(cabeza + Vector2(3, -2), 2.0, tinta)
	ci.draw_circle(cabeza + Vector2(3.6, -2.6), 0.7, Color.WHITE)
	var brote := cabeza + Vector2(-2, -8)
	ci.draw_line(brote, brote + Vector2(-1, -7), tinta, 2.5)
	_hoja(ci, brote + Vector2(-1, -7), -0.6 + sin(t * 2.0) * 0.1, musgo, tinta)
	_hoja(ci, brote + Vector2(-1, -7), 0.7 + sin(t * 2.0 + 1.0) * 0.1, musgo, tinta)
	# Caparazón: cúpula con placas y musgo encima.
	var centro := Vector2(-4, -16 + respiro)
	var cupula := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		cupula.append(centro + Vector2(cos(a) * 25.0, sin(a) * 22.0))
	cupula.append(centro + Vector2(25, 4))
	cupula.append(centro + Vector2(-25, 4))
	ci.draw_colored_polygon(_inflar(cupula, 2.0), tinta)
	ci.draw_colored_polygon(cupula, caparazon)
	# Placas hexagonales sugeridas con líneas.
	for p in [Vector2(-10, -8), Vector2(4, -12), Vector2(14, -4), Vector2(-18, 0), Vector2(0, 0)]:
		ci.draw_arc(centro + p, 6.0, 0.0, TAU, 6, Color(tinta, 0.4), 1.4)
	# Musgo encima.
	for k in 5:
		ci.draw_circle(centro + Vector2(-16 + k * 8, -18 + absf(k - 2) * 2.5), 5.0, musgo)
	# Borde inferior del caparazón.
	ci.draw_line(centro + Vector2(-26, 4), centro + Vector2(26, 4), tinta, 5.0)
	ci.draw_line(centro + Vector2(-25, 4), centro + Vector2(25, 4), COLOR_CORTEZA, 3.0)
	# Raíces que cuelgan del borde.
	for x in [-20.0, -8.0, 14.0]:
		var p0 := centro + Vector2(x, 5)
		ci.draw_polyline(PackedVector2Array([p0, p0 + Vector2(-2, 5), p0 + Vector2(1, 9)]), COLOR_CORTEZA, 2.0)
	# Mortero: tronco hueco sobre el caparazón, orientado al ángulo.
	var direccion := _direccion(angulo)
	var hombro := centro + Vector2(2, -16)
	var boca := hombro + direccion * 24.0
	capsula(ci, hombro, boca, 7.0, COLOR_CORTEZA, tinta)
	ci.draw_circle(boca, 7.5, tinta)
	ci.draw_circle(boca, 6.0, COLOR_CORTEZA.lightened(0.25))
	ci.draw_circle(boca, 3.2, COLOR_CORTEZA.darkened(0.5))
	return boca


# --- Utilidades de dibujo --------------------------------------------------------------

static func _direccion(angulo: float) -> Vector2:
	var rad := deg_to_rad(angulo)
	return Vector2(cos(rad), -sin(rad))


static func capsula(ci: CanvasItem, a: Vector2, b: Vector2, r: float, relleno: Color, contorno: Color) -> void:
	ci.draw_line(a, b, contorno, r * 2.0 + 3.0)
	ci.draw_circle(a, r + 1.5, contorno)
	ci.draw_circle(b, r + 1.5, contorno)
	ci.draw_line(a, b, relleno, r * 2.0)
	ci.draw_circle(a, r, relleno)
	ci.draw_circle(b, r, relleno)


static func _elipse(ci: CanvasItem, c: Vector2, radios: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		puntos.append(c + Vector2(cos(a) * radios.x, sin(a) * radios.y))
	ci.draw_colored_polygon(puntos, color)


static func elipse(ci: CanvasItem, c: Vector2, radios: Vector2, color: Color) -> void:
	_elipse(ci, c, radios, color)


static func _hoja(ci: CanvasItem, base: Vector2, giro: float, relleno: Color, contorno: Color) -> void:
	var d := Vector2(0, -1).rotated(giro)
	var n := Vector2(d.y, -d.x)
	var forma := PackedVector2Array([base, base + d * 5.0 + n * 3.5, base + d * 10.0, base + d * 5.0 - n * 3.5])
	ci.draw_colored_polygon(_inflar(forma, 1.2), contorno)
	ci.draw_colored_polygon(forma, relleno)


## Agranda un polígono convexo desde su centro (para el contorno de tinta).
static func _inflar(puntos: PackedVector2Array, px: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in puntos:
		c += p
	c /= puntos.size()
	var salida := PackedVector2Array()
	for p in puntos:
		salida.append(p + (p - c).normalized() * px)
	return salida
