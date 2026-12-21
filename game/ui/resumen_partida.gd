class_name ResumenPartida
extends Control
## Resumen al terminar la partida: retrato de cada jugador (el ganador con corona y
## saltando), daño hecho, aciertos sobre disparos y el mayor golpe. Las barras de
## daño se llenan con una pequeña animación.

var fuente: Font
var _estadisticas: Array[Dictionary] = []
var _nombres: Array[String] = []
var _ganador: int = -1
var _turnos: int = 0
var _t: float = 0.0


func configurar(estadisticas: Array[Dictionary], nombres: Array[String], ganador: int, turnos: int) -> void:
	_estadisticas = estadisticas
	_nombres = nombres
	_ganador = ganador
	_turnos = turnos
	_t = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _estadisticas.is_empty():
		return
	var n := _estadisticas.size()
	var ancho := size.x / n
	var dano_max := 1
	for e in _estadisticas:
		dano_max = maxi(dano_max, int(e["dano"]))
	var llenado := clampf(_t / 0.9, 0.0, 1.0)
	llenado = 1.0 - pow(1.0 - llenado, 3.0)
	for i in n:
		var e: Dictionary = _estadisticas[i]
		var x0 := ancho * i
		var columna := Rect2(Vector2(x0 + 8, 0), Vector2(ancho - 16, size.y - 26))
		var gana := i == _ganador
		_caja(columna, 20, Color(Paleta.CORAL.darkened(0.45), 0.8) if gana else Color(Estilo.FONDO_ALTO, 0.85))
		# Retrato.
		var c := Vector2(columna.position.x + 64, 78)
		var color := DibujoPersonajes.color_principal(str(e["id"]))
		draw_circle(c, 50, Estilo.FILO_OSCURO)
		draw_circle(c, 46, color.lerp(Paleta.CIELO_CLARO, 0.55))
		var salto := -absf(sin(_t * 5.0)) * 6.0 if gana else 0.0
		DibujoPersonajes.transformar(self, c + Vector2(-2, 34 + salto), 0.0, Vector2(1.25, 1.25))
		DibujoPersonajes.dibujar(self, str(e["id"]), _t, 40.0, 0.0)
		draw_set_transform(Vector2.ZERO)
		if gana:
			_corona(c + Vector2(0, -56 + salto))
		# Nombre y cifras.
		var x := columna.position.x + 128
		var nombre := _nombres[i] if i < _nombres.size() else ""
		draw_string(fuente, Vector2(x, 44), nombre, HORIZONTAL_ALIGNMENT_LEFT, columna.end.x - x - 10, 24, Estilo.TEXTO)
		draw_string(fuente, Vector2(x, 78), Textos.t("DANO_HECHO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.TEXTO_SUAVE)
		var barra := Rect2(Vector2(x, 86), Vector2(columna.end.x - x - 16, 18))
		_caja(barra.grow(2.5), 9, Color("#05070F"))
		_caja(barra, 7, Estilo.PISTA.lightened(0.06))
		var k := float(e["dano"]) / dano_max * llenado
		if k > 0.02:
			_caja(Rect2(barra.position, Vector2(barra.size.x * k, barra.size.y)), 7, Paleta.MAGMA)
		draw_string(fuente, Vector2(x, 132), str(int(float(e["dano"]) * llenado)), HORIZONTAL_ALIGNMENT_LEFT,
				-1, 26, Estilo.TEXTO)
		var disparos := int(e["disparos"])
		var aciertos := int(e["aciertos"])
		var y := 172.0
		_fila(columna.position.x + 20, y, columna.size.x - 40, Textos.t("ACIERTOS"),
				"%d / %d" % [aciertos, disparos])
		_fila(columna.position.x + 20, y + 30, columna.size.x - 40, Textos.t("MAYOR_GOLPE"), str(int(e["mayor"])))
	var pie := Textos.t("TURNOS_N", [_turnos])
	var w := fuente.get_string_size(pie, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(fuente, Vector2((size.x - w) / 2.0, size.y - 2), pie, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.TEXTO_SUAVE)


func _fila(x: float, y: float, ancho: float, nombre: String, valor: String) -> void:
	draw_string(fuente, Vector2(x, y), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Estilo.TEXTO_SUAVE)
	draw_string(fuente, Vector2(x, y), valor, HORIZONTAL_ALIGNMENT_RIGHT, ancho, 21, Estilo.TEXTO)
	draw_line(Vector2(x, y + 8), Vector2(x + ancho, y + 8), Color(1, 1, 1, 0.1), 1.5)


func _corona(c: Vector2) -> void:
	var puntos := PackedVector2Array([c + Vector2(-16, 8), c + Vector2(-18, -8), c + Vector2(-8, 0),
			c + Vector2(0, -12), c + Vector2(8, 0), c + Vector2(18, -8), c + Vector2(16, 8)])
	var borde := PackedVector2Array()
	for p in puntos:
		borde.append(c + (p - c) * 1.25 + Vector2(0, 1))
	draw_colored_polygon(borde, Paleta.TINTA)
	draw_colored_polygon(puntos, Paleta.ORO_ATARDECER)
	draw_circle(c + Vector2(0, 3), 2.5, Paleta.CORAL)


func _caja(r: Rect2, radio: int, color: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(radio)
	estilo.draw(get_canvas_item(), r)
