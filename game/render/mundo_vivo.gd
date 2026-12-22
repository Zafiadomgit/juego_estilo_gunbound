class_name MundoVivo
extends Node2D
## Dibujo de las mecánicas de cada mundo (v0.9.0), a escalones de 3 px como el resto
## del arte píxel. Solo lee `partida`: la lógica está en la simulación.
##   cristal  cristales flotantes que se agrietan, se rompen y vuelven a crecer
##   pradera  franja de la ráfaga del turno con rayas de viento que la cruzan
##   ceniza   mar de lava con oleaje, burbujas y brillo de calor

const P := 3.0
const CRISTAL_CLARO := Color("#E9DDFF")
const CRISTAL := Color("#C9A6FF")
const CRISTAL_MEDIO := Color("#9B7BE0")
const CRISTAL_OSCURO := Color("#5E4AA8")
const TINTA := Color("#2A1A1F")
const LAVA_CLARA := Color("#FFE08A")
const LAVA := Color("#FF9A2E")
const LAVA_MEDIA := Color("#E2572B")
const LAVA_OSCURA := Color("#A8341E")
const LAVA_COSTRA := Color("#4A1A14")

var partida: Partida
var fuente: Font
var _t: float = 0.0
## Altura de lava que se ve (sube suave hasta la de la simulación).
var _lava_vista: float = -1.0
## Destellos de golpe en cada cristal (segundos que quedan).
var _destello: Dictionary = {}


func _process(delta: float) -> void:
	_t += delta
	for k in _destello.keys():
		_destello[k] = float(_destello[k]) - delta
		if float(_destello[k]) <= 0.0:
			_destello.erase(k)
	if partida and partida.mundo == "ceniza":
		var objetivo := float(partida.lava_y)
		_lava_vista = objetivo if _lava_vista < 0.0 else move_toward(_lava_vista, objetivo, 40.0 * delta)
	queue_redraw()


## Un tiro tocó el cristal `indice` (lo llama la escena al recibir el evento).
func golpe_cristal(indice: int) -> void:
	_destello[indice] = 0.35


func _draw() -> void:
	if partida == null:
		return
	match partida.mundo:
		"cristal":
			for i in partida.cristales.size():
				_dibujar_cristal(i, partida.cristales[i])
		"pradera":
			_dibujar_rafaga()
		"ceniza":
			_dibujar_lava()


# --- Cristal ---------------------------------------------------------------------

func _dibujar_cristal(indice: int, c: Array) -> void:
	var golpes_max: int = int(partida.mundo_datos["golpes"])
	var golpes: int = int(c[3])
	var r := float(c[2])
	# Flota un poco (solo el dibujo; el choque es fijo).
	var centro := Vector2(float(c[0]), float(c[1]) + roundf(sin(_t * 1.6 + indice) * 1.0) * P)
	if golpes <= 0:
		# Roto: esquirlas en la base y un brote que crece según los turnos que faltan.
		var regreso: int = int(partida.mundo_datos["turnos_regreso"])
		var k := 1.0 - float(c[4]) / float(regreso)
		_gema(centro + Vector2(0, r * 0.7), r * (0.25 + 0.35 * k), 0.5)
		for s in [-1, 1]:
			_gema(centro + Vector2(s * r * 0.5, r * 0.9), r * 0.18, 0.6)
		return
	# Brillo que late detrás.
	var brillo := 0.18 + 0.06 * sin(_t * 3.0 + indice)
	if _destello.has(indice):
		brillo += float(_destello[indice]) * 1.6
	draw_circle(centro, r * 1.55, Color(CRISTAL_CLARO, brillo * 0.5))
	draw_circle(centro, r * 1.15, Color(CRISTAL_CLARO, brillo))
	_gema(centro, r, 1.0)
	# Grietas: una por golpe recibido.
	var grietas := golpes_max - golpes
	for g in grietas:
		var lado := -1.0 if g % 2 == 0 else 1.0
		var a := centro + Vector2(lado * r * 0.15, -r * 0.6 + g * r * 0.35)
		var puntos := PackedVector2Array([a, a + Vector2(lado * r * 0.25, r * 0.2),
				a + Vector2(lado * r * 0.1, r * 0.4), a + Vector2(lado * r * 0.4, r * 0.65)])
		for k in puntos.size() - 1:
			draw_line(puntos[k].snapped(Vector2(P, P)), puntos[k + 1].snapped(Vector2(P, P)), TINTA, P)
	if _destello.has(indice):
		draw_circle(centro, r * (1.0 + (0.35 - float(_destello[indice])) * 2.0),
				Color(1, 1, 1, float(_destello[indice]) * 1.5))


## Gema alargada de seis caras con contorno de tinta y facetas planas.
func _gema(c: Vector2, r: float, alfa: float) -> void:
	var arriba := (c + Vector2(0, -r * 1.3)).snapped(Vector2(P, P))
	var abajo := (c + Vector2(0, r * 1.15)).snapped(Vector2(P, P))
	var izq_a := (c + Vector2(-r * 0.75, -r * 0.35)).snapped(Vector2(P, P))
	var der_a := (c + Vector2(r * 0.75, -r * 0.35)).snapped(Vector2(P, P))
	var izq_b := (c + Vector2(-r * 0.75, r * 0.5)).snapped(Vector2(P, P))
	var der_b := (c + Vector2(r * 0.75, r * 0.5)).snapped(Vector2(P, P))
	var medio := (c + Vector2(r * 0.1, 0)).snapped(Vector2(P, P))
	var borde := PackedVector2Array([arriba, der_a, der_b, abajo, izq_b, izq_a])
	var grueso := PackedVector2Array()
	for q in borde:
		grueso.append(c + (q - c) * 1.0 + (q - c).normalized() * P)
	draw_colored_polygon(grueso, Color(TINTA, alfa))
	draw_colored_polygon(PackedVector2Array([arriba, medio, izq_b, izq_a]), Color(CRISTAL_CLARO, alfa))
	draw_colored_polygon(PackedVector2Array([arriba, der_a, der_b, medio]), Color(CRISTAL, alfa))
	draw_colored_polygon(PackedVector2Array([medio, der_b, abajo]), Color(CRISTAL_OSCURO, alfa))
	draw_colored_polygon(PackedVector2Array([izq_b, medio, abajo]), Color(CRISTAL_MEDIO, alfa))
	# Destello de luz en la cara clara.
	draw_rect(Rect2((c + Vector2(-r * 0.35, -r * 0.6)).snapped(Vector2(P, P)), Vector2(P * 2, P * 3)),
			Color(1, 1, 1, 0.8 * alfa))


# --- Pradera ---------------------------------------------------------------------

func _dibujar_rafaga() -> void:
	if partida.rafaga_fuerza == 0:
		return
	var y0 := float(partida.rafaga_y0)
	var y1 := float(partida.rafaga_y1)
	var ancho := float(partida.terreno.ancho)
	var dir := signf(partida.rafaga_fuerza)
	var fuerza := absf(partida.rafaga_fuerza)
	# Franja muy suave con bordes a rayas.
	draw_rect(Rect2(0, y0, ancho, y1 - y0), Color(1, 1, 1, 0.12))
	for x in range(0, int(ancho), 24):
		draw_rect(Rect2(x, y0, 12, P * 2), Color(1, 1, 1, 0.45))
		draw_rect(Rect2(x + 12, y1 - P * 2, 12, P * 2), Color(1, 1, 1, 0.45))
	# Rayas de viento: carriles a distinta altura que corren hacia el lado de la ráfaga.
	var carriles := 10
	var velocidad := 60.0 + fuerza * 22.0
	for k in carriles:
		var y := snappedf(y0 + (k + 0.5) * (y1 - y0) / carriles, P)
		var largo := 36.0 + float((k * 37) % 4) * 15.0
		var hueco := 200.0 + float((k * 53) % 5) * 50.0
		var desfase := fposmod(_t * velocidad * dir + k * 97.0, hueco)
		var x := desfase - hueco
		while x < ancho:
			draw_rect(Rect2(snappedf(x, P), y, largo, P * 2), Color(1, 1, 1, 0.8))
			draw_rect(Rect2(snappedf(x + largo * (0.0 if dir > 0 else -0.5), P), y - P, largo * 0.5, P),
					Color(1, 1, 1, 0.25))
			x += hueco
	# Rótulos cada 700 px: «RÁFAGA »» 12».
	if fuente:
		var texto := "%s %s %d" % [Textos.t("RAFAGA"), "»»" if dir > 0 else "««", int(fuerza)]
		for x in range(180, int(ancho), 700):
			var pos := Vector2(x, y0 - 8)
			draw_string_outline(fuente, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, TINTA)
			draw_string(fuente, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#E8F6FF"))


# --- Ceniza ----------------------------------------------------------------------

func _dibujar_lava() -> void:
	if _lava_vista < 0.0:
		return
	var nivel := snappedf(_lava_vista, P)
	var ancho := float(partida.terreno.ancho)
	var fondo := float(partida.terreno.alto) + 600.0
	# Calor sobre la superficie.
	for k in 4:
		draw_rect(Rect2(-200, nivel - 60 + k * 15, ancho + 400, 15), Color(LAVA, 0.04 + k * 0.03))
	# Cuerpo de la lava a franjas (de clara arriba a oscura abajo).
	draw_rect(Rect2(-200, nivel + 15, ancho + 400, fondo - nivel), LAVA_OSCURA)
	draw_rect(Rect2(-200, nivel + 15, ancho + 400, 90), Color("#B83A20"))
	draw_rect(Rect2(-200, nivel + 15, ancho + 400, 42), LAVA_MEDIA)
	# Vetas brillantes que se mueven despacio dentro de la lava.
	for k in 22:
		var vx := fposmod(k * 233.0 + _t * (6.0 + k % 4 * 3.0) * (1.0 if k % 2 == 0 else -1.0), ancho + 300.0) - 150.0
		var vy := nivel + 30.0 + float((k * 41) % 7) * 15.0
		var largo := 30.0 + float(k % 5) * 18.0
		draw_rect(Rect2(snappedf(vx, P), snappedf(vy, P), largo, P), Color(LAVA, 0.85))
		draw_rect(Rect2(snappedf(vx + largo * 0.3, P), snappedf(vy + P, P), largo * 0.5, P), Color(LAVA_CLARA, 0.6))
	# Superficie con oleaje a escalones de 12 px.
	for x in range(-198, int(ancho) + 200, 12):
		var ola := roundf(sin(_t * 2.2 + x * 0.035) * 1.5 + sin(_t * 1.3 + x * 0.011) * 1.0) * P
		var y := nivel + ola
		draw_rect(Rect2(x, y, 12, nivel + 15 - y + P), LAVA)
		draw_rect(Rect2(x, y, 12, P), LAVA_CLARA)
	# Costras oscuras que flotan despacio.
	for k in 14:
		var cx := fposmod(k * 271.0 + _t * (8.0 + k % 3 * 4.0), ancho + 200.0) - 100.0
		var cy := nivel + 21.0 + float(k % 3) * 9.0
		draw_rect(Rect2(snappedf(cx, P), snappedf(cy, P), 18 + (k % 4) * 6, P * 2), LAVA_COSTRA)
	# Burbujas que suben y revientan.
	for k in 10:
		var ciclo := fposmod(_t * 0.7 + k * 0.37, 1.0)
		var bx := snappedf(fposmod(k * 389.0, ancho), P)
		var by := snappedf(nivel + 20.0 - ciclo * 18.0, P)
		var lado := P * (2.0 if ciclo < 0.8 else 3.0)
		draw_rect(Rect2(bx, by, lado, lado), LAVA_CLARA if ciclo < 0.8 else Color(LAVA_CLARA, 0.5))
