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
##   Lumen: farol de latón con núcleo de luz, alas de insecto y antenas (docs/hito3.md).
##   Coral: cangrejo rosado con pinzas grandes y un mortero de caracola a la espalda.

const COLOR_VELA := Color("#F3E4CB")
const COLOR_VELA_RAYA := Color("#3D8BFF")
const COLOR_MADERA := Color("#C8945E")
const COLOR_MADERA_CLARA := Color("#E2B884")
const COLOR_CAPARAZON := Color("#5E7A44")
const COLOR_PIEL_TORTUGA := Color("#9DA77A")
const COLOR_CORTEZA := Color("#6B4A33")
const COLOR_METAL := Color("#5C6670")
const COLOR_LATON := Color("#C9A35A")
const COLOR_LUZ_LUMEN := Color("#FFE27A")
const COLOR_ALA := Color("#CFE8F2")
const COLOR_CORAL := Color("#E8775E")
const COLOR_CORAL_CLARO := Color("#F7B08C")
const COLOR_CARACOLA := Color("#F1DCC0")


## Usar los campeones pintados por capas (`RigCampeon`) cuando existan. Si se apaga,
## o falta el rig de un campeón, se dibuja la versión vectorial de este archivo.
static var pintados: bool = true
## Transformación que ha puesto quien llama (ver `transformar`). El rig pintado la
## necesita para componer la de cada capa encima.
static var base: Transform2D = Transform2D.IDENTITY


## Igual que `draw_set_transform`, pero recordando la transformación para el rig.
static func transformar(ci: CanvasItem, pos: Vector2, giro: float = 0.0, escala: Vector2 = Vector2.ONE) -> void:
	base = Transform2D(giro, escala, 0.0, pos)
	ci.draw_set_transform_matrix(base)


## Escala para que el campeón quepa en un cuadrado de `lado` px (retratos). Los
## pintados son más anchos que los vectoriales; los vectoriales caben en unos 80 px.
static func escala_para(id: String, lado: float) -> float:
	if pintados and RigCampeon.tiene(id):
		var t := RigCampeon.tamano(id)
		return lado / maxf(t.x, t.y)
	return lado / 80.0


## `retroceso` (0..1): empujón del arma al disparar (solo en la versión pintada).
## `aspecto`: skin del campeón (solo en la versión pintada; "" = la elegida en Config).
static func dibujar(ci: CanvasItem, id: String, t: float, angulo: float, destello: float,
		espejo: float = 1.0, retroceso: float = 0.0, aspecto: String = "", pose: Dictionary = {}) -> Vector2:
	LUZ = Vector2(0.7 * espejo, -0.7)
	if pintados and RigCampeon.tiene(id):
		if aspecto == "":
			aspecto = Config.aspecto(id)
		return RigCampeon.dibujar(ci, base, id, t, angulo, destello, retroceso, aspecto, pose)
	match id:
		"cirro":
			return _cirro(ci, t, angulo, destello)
		"raiz":
			return _raiz(ci, t, angulo, destello)
		"lumen":
			return _lumen(ci, t, angulo, destello)
		"coral":
			return _coral(ci, t, angulo, destello)
		_:
			return _brasa(ci, t, angulo, destello)


## Color principal de cada personaje (bordes de tarjetas, iconos).
static func color_principal(id: String) -> Color:
	match id:
		"cirro":
			return COLOR_VELA_RAYA
		"raiz":
			return COLOR_CAPARAZON
		"lumen":
			return COLOR_LATON
		"coral":
			return COLOR_CORAL
		_:
			return Paleta.MAGMA


## Ids con dibujo propio (para comprobar en las pruebas que nadie queda sin dibujo).
const CON_DIBUJO: Array[String] = ["brasa", "cirro", "raiz", "lumen", "coral"]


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
	# Dos masas de roca con sombreado de dos tonos (primero todos los contornos).
	var masas := [[cuerpo, 19.5], [cuerpo + Vector2(-5, -9), 13.5]]
	bolas(ci, masas, roca, tinta)
	ci.draw_circle(cuerpo + Vector2(-3, -15), 4.5, roca_clara)
	# Lascas: pequeñas caras planas de la roca.
	ci.draw_colored_polygon(PackedVector2Array([cuerpo + Vector2(8, 4), cuerpo + Vector2(15, 0),
			cuerpo + Vector2(13, 9)]), roca_clara)
	# Grieta de magma en el pecho, con brillo.
	var brillo := 0.55 + 0.25 * sin(t * 3.1)
	var grieta := PackedVector2Array([cuerpo + Vector2(-4, -12), cuerpo + Vector2(1, -5),
			cuerpo + Vector2(-3, 1), cuerpo + Vector2(3, 8), cuerpo + Vector2(0, 14)])
	ci.draw_polyline(grieta, Color(Paleta.MAGMA, 0.35 * brillo), 7.0, true)
	ci.draw_polyline(grieta, Paleta.MAGMA, 2.6, true)
	ci.draw_polyline(PackedVector2Array([cuerpo + Vector2(1, -5), cuerpo + Vector2(9, -8)]), Paleta.MAGMA, 2.0, true)
	# Cabeza y ojos.
	var cabeza := cuerpo + Vector2(1, -21)
	bolas(ci, [[cabeza, 9.5]], roca, tinta)
	# Ceja de roca: da carácter y dirección a la mirada.
	ci.draw_line(cabeza + Vector2(-3, -4), cabeza + Vector2(8, -2), tinta, 3.0)
	var ojo := Paleta.ORO_ATARDECER.lerp(Paleta.MAGMA, 0.3)
	ci.draw_circle(cabeza + Vector2(4, 0), 3.4, Color(Paleta.MAGMA, 0.35))
	ci.draw_circle(cabeza + Vector2(4, 0), 2.0, ojo)
	ci.draw_circle(cabeza + Vector2(-1, 0), 1.7, ojo)
	# Cañón-brazo orientado al ángulo de tiro.
	var direccion := _direccion(angulo)
	var hombro := cuerpo + Vector2(11, 2)
	var boca := hombro + direccion * 24.0
	capsula(ci, hombro, boca, 7.0, COLOR_METAL, tinta)
	# Aros de metal del cañón.
	ci.draw_line(hombro.lerp(boca, 0.55) + direccion.orthogonal() * 7.0, hombro.lerp(boca, 0.55)
			- direccion.orthogonal() * 7.0, Paleta.ROCA.lightened(0.15), 3.0)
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
	_elipse(ci, casco, Vector2(21.5, 11.5), tinta)
	_elipse(ci, casco, Vector2(19, 9), madera.darkened(0.25))
	_elipse(ci, casco + Vector2(1.5, -1.5), Vector2(17, 7.5), madera)
	_elipse(ci, casco + Vector2(2, -5), Vector2(11, 2.5), madera_clara)
	for k in 3:
		ci.draw_line(casco + Vector2(-12 + k * 9, -6), casco + Vector2(-10 + k * 9, 7), Color(tinta, 0.35), 1.2)
	# Ojo-ventanilla con gafas.
	var ojo := casco + Vector2(12, 1)
	ci.draw_circle(ojo, 7.0, tinta)
	ci.draw_circle(ojo, 5.5, Paleta.CIELO_CLARO)
	ci.draw_circle(ojo + Vector2(1.5, 0), 2.4, tinta)
	ci.draw_circle(ojo + Vector2(-1.5, -2), 1.4, Color.WHITE)
	# Lanzadardos: tubo fino apoyado en la proa.
	var direccion := _direccion(angulo)
	var hombro := casco + Vector2(3, -8)
	var boca := hombro + direccion * 24.0
	capsula(ci, hombro, boca, 3.4, COLOR_LATON, tinta)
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
	bolas(ci, [[cabeza, 8.0]], piel, tinta)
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
	ci.draw_colored_polygon(_inflar(cupula, 2.5), tinta)
	ci.draw_colored_polygon(cupula, caparazon.darkened(0.25))
	# Lado iluminado del caparazón (hacia el sol, arriba a la derecha).
	var luz := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		luz.append(centro + Vector2(3, -2) + Vector2(cos(a) * 21.0, sin(a) * 19.0))
	luz.append(centro + Vector2(24, 2))
	luz.append(centro + Vector2(-18, 2))
	ci.draw_colored_polygon(luz, caparazon)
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


# --- Lumen ---------------------------------------------------------------------------

static func _lumen(ci: CanvasItem, t: float, angulo: float, destello: float) -> Vector2:
	var tinta := Paleta.TINTA
	var flota := sin(t * 3.0) * 2.0
	var laton := COLOR_LATON.lerp(Color.WHITE, destello * 0.6)
	var metal := COLOR_METAL.lerp(Color.WHITE, destello * 0.5)
	var pulso := 0.75 + 0.25 * sin(t * 4.0)
	# Patas de insecto (finas, en zigzag).
	for x in [-9.0, 0.0, 9.0]:
		var cadera := Vector2(x * 0.6, -16 + flota)
		var rodilla := Vector2(x * 1.4, -9 + flota * 0.5)
		ci.draw_polyline(PackedVector2Array([cadera, rodilla, Vector2(x * 1.5, -1)]), tinta, 3.2)
		ci.draw_polyline(PackedVector2Array([cadera, rodilla, Vector2(x * 1.5, -1)]), metal, 1.4)
	# Alas traslúcidas detrás, aleteando.
	var aleteo := sin(t * 18.0) * 0.18
	for k in 2:
		var giro := -0.5 - k * 0.45 + aleteo
		var base := Vector2(-6, -36 + flota)
		var d := Vector2(-1, -0.4).rotated(giro)
		var ala := PackedVector2Array()
		for i in 12:
			var a := TAU * i / 12.0
			ala.append(base + d * 14.0 + Vector2(cos(a) * 15.0, sin(a) * 6.5).rotated(d.angle()))
		ci.draw_colored_polygon(_inflar(ala, 1.5), Color(tinta, 0.55))
		ci.draw_colored_polygon(ala, Color(COLOR_ALA, 0.75))
		ci.draw_line(base, base + d * 26.0, Color(tinta, 0.35), 1.0)
	# Halo de luz del núcleo.
	var centro := Vector2(0, -28 + flota)
	ci.draw_circle(centro, 22.0 + pulso * 3.0, Color(COLOR_LUZ_LUMEN, 0.12 * pulso))
	# Jaula del farol: hexágono redondeado de latón con cristal y núcleo.
	var jaula := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		jaula.append(centro + Vector2(cos(a) * 15.0, sin(a) * 17.0))
	ci.draw_colored_polygon(_inflar(jaula, 3.0), tinta)
	ci.draw_colored_polygon(jaula, laton.darkened(0.3))
	var cristal := PackedVector2Array()
	for p in jaula:
		cristal.append(centro + (p - centro) * 0.74)
	ci.draw_colored_polygon(cristal, COLOR_LUZ_LUMEN.lerp(Color.WHITE, 0.25 + destello * 0.5))
	ci.draw_circle(centro + Vector2(0, 2), 6.5 * pulso + 2.0, Color.WHITE.lerp(COLOR_LUZ_LUMEN, 0.3))
	# Barrotes de la jaula y lado iluminado.
	for k in [-1, 1]:
		ci.draw_line(centro + Vector2(5 * k, -12), centro + Vector2(5 * k, 12), Color(laton, 0.9), 2.2)
	ci.draw_polyline(PackedVector2Array([jaula[5], jaula[0], jaula[1]]), laton.lightened(0.25), 2.0)
	# Tapa y asa.
	var tapa := centro + Vector2(0, -18)
	capsula(ci, tapa + Vector2(-11, 0), tapa + Vector2(11, 0), 3.5, metal, tinta)
	ci.draw_arc(tapa + Vector2(0, -6), 5.5, PI, TAU, 10, tinta, 4.0)
	ci.draw_arc(tapa + Vector2(0, -6), 5.5, PI, TAU, 10, laton, 2.0)
	# Base del farol.
	capsula(ci, centro + Vector2(-9, 17), centro + Vector2(9, 17), 3.0, metal, tinta)
	# Antenas con puntas que brillan.
	for k in [-1.0, 1.0]:
		var raiz_antena := tapa + Vector2(4.0 * k, -2)
		var punta := raiz_antena + Vector2(6.0 * k + 4.0 + sin(t * 2.0 + k) * 1.5, -14)
		ci.draw_line(raiz_antena, punta, tinta, 2.2)
		ci.draw_circle(punta, 3.4, tinta)
		ci.draw_circle(punta, 2.2, COLOR_LUZ_LUMEN)
	# Ojos: dos puntos oscuros dentro del cristal, mirando a la derecha.
	ci.draw_circle(centro + Vector2(3, -4), 2.6, tinta)
	ci.draw_circle(centro + Vector2(9, -4), 2.3, tinta)
	ci.draw_circle(centro + Vector2(3.8, -4.8), 0.9, Color.WHITE)
	# Lanzador: boquilla corta de latón a un lado de la jaula.
	var direccion := _direccion(angulo)
	var hombro := centro + Vector2(12, 4)
	var boca := hombro + direccion * 20.0
	capsula(ci, hombro, boca, 4.5, laton, tinta)
	ci.draw_circle(boca, 5.4, tinta)
	ci.draw_circle(boca, 3.6, COLOR_LUZ_LUMEN)
	# Motas de luz que se escapan.
	for k in 3:
		var fase := fmod(t * 0.6 + k * 0.33, 1.0)
		var p := centro + Vector2(-14 + k * 12 + sin(t * 3.0 + k) * 3.0, -10 - fase * 30.0)
		ci.draw_circle(p, 1.6 * (1.0 - fase) + 0.4, Color(COLOR_LUZ_LUMEN, 1.0 - fase))
	return boca


# --- Coral ---------------------------------------------------------------------------

static func _coral(ci: CanvasItem, t: float, angulo: float, destello: float) -> Vector2:
	var tinta := Paleta.TINTA
	var respiro := sin(t * 2.2) * 0.8
	var concha := COLOR_CORAL.lerp(Color.WHITE, destello * 0.6)
	var clara := COLOR_CORAL_CLARO.lerp(Color.WHITE, destello * 0.6)
	var caracola := COLOR_CARACOLA.lerp(Color.WHITE, destello * 0.5)
	# Patas: tres a cada lado, quebradas.
	for k in 3:
		var y := -12.0 + k * 2.0
		for lado in [-1.0, 1.0]:
			var cadera := Vector2(lado * (8.0 + k * 3.0), y + respiro)
			var codo := cadera + Vector2(lado * 8.0, -5.0)
			var pie := Vector2(lado * (20.0 + k * 3.0), -1)
			ci.draw_polyline(PackedVector2Array([cadera, codo, pie]), tinta, 5.0)
			ci.draw_polyline(PackedVector2Array([cadera, codo, pie]), concha.darkened(0.3), 2.6)
	# Mortero de caracola a la espalda (detrás del cuerpo), apunta al ángulo.
	var direccion := _direccion(angulo)
	var hombro := Vector2(-6, -26 + respiro)
	var boca := hombro + direccion * 26.0
	capsula(ci, hombro, boca, 8.0, caracola, tinta)
	# Espiral de la caracola en la base.
	ci.draw_circle(hombro, 10.0, tinta)
	ci.draw_circle(hombro, 8.0, caracola.darkened(0.15))
	var espiral := PackedVector2Array()
	for i in 18:
		var a := i * 0.6
		espiral.append(hombro + Vector2(cos(a), sin(a)) * (7.0 - i * 0.36))
	ci.draw_polyline(espiral, Color(tinta, 0.6), 1.4)
	ci.draw_circle(boca, 8.0, tinta)
	ci.draw_circle(boca, 6.2, COLOR_CORAL_CLARO)
	ci.draw_circle(boca, 3.4, concha.darkened(0.45))
	# Cuerpo: caparazón ancho y bajo, sombreado en dos tonos.
	var cuerpo := Vector2(2, -17 + respiro)
	var forma := PackedVector2Array()
	for i in 20:
		var a := PI + PI * i / 19.0
		forma.append(cuerpo + Vector2(cos(a) * 21.0, sin(a) * 13.0))
	forma.append(cuerpo + Vector2(18, 5))
	forma.append(cuerpo + Vector2(-18, 5))
	ci.draw_colored_polygon(_inflar(forma, 2.5), tinta)
	ci.draw_colored_polygon(forma, concha.darkened(0.25))
	var luz := PackedVector2Array()
	for p in forma:
		luz.append(cuerpo + Vector2(2, -1) + (p - cuerpo) * 0.82)
	ci.draw_colored_polygon(luz, concha)
	# Manchas claras del caparazón.
	for m in [Vector2(-8, -6), Vector2(4, -9), Vector2(12, -3)]:
		_elipse(ci, cuerpo + m, Vector2(3.2, 2.2), clara)
	# Ojos en pedúnculos.
	for k in [0.0, 1.0]:
		var base_ojo := cuerpo + Vector2(5 + k * 8, -10)
		var ojo := base_ojo + Vector2(1 + k * 2, -9 + sin(t * 2.5 + k) * 1.2)
		ci.draw_line(base_ojo, ojo, tinta, 3.6)
		ci.draw_line(base_ojo, ojo, concha.darkened(0.2), 1.8)
		ci.draw_circle(ojo, 4.2, tinta)
		ci.draw_circle(ojo, 3.0, Color.WHITE)
		ci.draw_circle(ojo + Vector2(1.0, 0.3), 1.6, tinta)
	# Pinzas: una grande delante, una más pequeña detrás.
	_pinza(ci, cuerpo + Vector2(17, 0), 1.0, sin(t * 1.5) * 0.15, concha, tinta)
	_pinza(ci, cuerpo + Vector2(-17, 1), -0.7, sin(t * 1.5 + 1.0) * 0.15, concha, tinta)
	return boca


## Pinza de cangrejo. `escala` negativa la dibuja hacia la izquierda.
static func _pinza(ci: CanvasItem, hombro: Vector2, escala: float, abre: float, color: Color, tinta: Color) -> void:
	var s := absf(escala)
	var lado := signf(escala)
	var codo := hombro + Vector2(lado * 6.0, -4.0) * s
	capsula(ci, hombro, codo, 3.0 * s, color.darkened(0.15), tinta)
	var palma := codo + Vector2(lado * 6.0, -6.0) * s
	bolas(ci, [[palma, 7.0 * s]], color, tinta)
	var dedo := PackedVector2Array([palma + Vector2(lado * 4.0, -5.0) * s,
			palma + Vector2(lado * 13.0, -10.0 - abre * 20.0) * s, palma + Vector2(lado * 6.0, -1.0) * s])
	ci.draw_colored_polygon(_inflar(dedo, 1.5), tinta)
	ci.draw_colored_polygon(dedo, COLOR_CORAL_CLARO)
	var dedo2 := PackedVector2Array([palma + Vector2(lado * 5.0, 1.0) * s,
			palma + Vector2(lado * 13.0, -3.0 + abre * 10.0) * s, palma + Vector2(lado * 4.0, 4.0) * s])
	ci.draw_colored_polygon(_inflar(dedo2, 1.5), tinta)
	ci.draw_colored_polygon(dedo2, color)


# --- Utilidades de dibujo --------------------------------------------------------------

static func _direccion(angulo: float) -> Vector2:
	var rad := deg_to_rad(angulo)
	return Vector2(cos(rad), -sin(rad))


## Dirección de la luz del sol en coordenadas del dibujo. El sol está siempre arriba a
## la derecha; si el personaje está volteado, la luz se voltea con él para seguir
## viniendo del mismo lado de la pantalla.
static var LUZ := Vector2(0.7, -0.7)


## Cápsula con contorno y una franja de luz en el lado que mira al sol.
static func capsula(ci: CanvasItem, a: Vector2, b: Vector2, r: float, relleno: Color, contorno: Color) -> void:
	ci.draw_line(a, b, contorno, r * 2.0 + 3.5)
	ci.draw_circle(a, r + 1.75, contorno)
	ci.draw_circle(b, r + 1.75, contorno)
	ci.draw_line(a, b, relleno.darkened(0.22), r * 2.0)
	ci.draw_circle(a, r, relleno.darkened(0.22))
	ci.draw_circle(b, r, relleno.darkened(0.22))
	# Parte iluminada desplazada hacia la luz.
	var n := (b - a).orthogonal().normalized()
	if n.dot(LUZ) < 0.0:
		n = -n
	var d := n * r * 0.3
	ci.draw_line(a + d, b + d, relleno, r * 1.3)
	ci.draw_circle(a + d, r * 0.65, relleno)
	ci.draw_circle(b + d, r * 0.65, relleno)


## Bolas sombreadas en dos tonos: contorno de todas, luego la sombra y luego la parte
## iluminada desplazada hacia el sol. `masas` = [[centro, radio], ...].
static func bolas(ci: CanvasItem, masas: Array, base: Color, contorno: Color) -> void:
	for m in masas:
		ci.draw_circle(m[0], m[1] + 2.25, contorno)
	for m in masas:
		ci.draw_circle(m[0], m[1], base.darkened(0.28))
	for m in masas:
		var r: float = m[1]
		ci.draw_circle(m[0] + LUZ * r * 0.17, r * 0.8, base)
	for m in masas:
		var r: float = m[1]
		# Brillo de borde (luz del sol) en el cuadrante superior derecho.
		var a0 := -PI * 0.42 if LUZ.x > 0.0 else -PI * 0.92
		ci.draw_arc(m[0], r - 1.6, a0, a0 + PI * 0.34, 8, Color(Paleta.CREMA_SOL, 0.55), 1.8, true)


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
