class_name RastroTiro
extends Node2D
## Trayectoria del último disparo de cada jugador (v0.8). Al volverle a tocar, la ve
## en puntos, con el ángulo y la potencia que usó: así fallar enseña a corregir.
## Es solo dibujo: no influye en la partida.

const TICKS_POR_PUNTO := 4

## Jugador cuyo rastro se enseña ahora (-1 = ninguno).
var mostrar: int = -1
var fuente: Font

## id de jugador → {"puntos", "fin", "angulo", "potencia"}
var _tiros: Dictionary = {}
var _grabando: int = -1
var _ticks: int = 0


func empezar(jugador: int, angulo: int, potencia: int, origen: Vector2) -> void:
	_grabando = jugador
	_ticks = 0
	_tiros[jugador] = {"puntos": PackedVector2Array([origen]), "fin": Vector2.INF,
			"angulo": angulo, "potencia": potencia}


## Llamar tras cada tick: sigue al primer proyectil que quede en vuelo.
func registrar(partida: Partida) -> void:
	if _grabando < 0:
		return
	for p in partida.proyectiles:
		if p.activo:
			_ticks += 1
			if _ticks % TICKS_POR_PUNTO == 0:
				# Los PackedArray se copian al leerlos: hay que volver a guardarlo.
				var puntos: PackedVector2Array = _tiros[_grabando]["puntos"]
				puntos.append(Vector2(p.x, p.y) / Fijo.ESCALA)
				_tiros[_grabando]["puntos"] = puntos
			return


## El primer impacto cierra el rastro.
func impacto(punto: Vector2) -> void:
	if _grabando < 0:
		return
	_tiros[_grabando]["fin"] = punto
	_grabando = -1


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not _tiros.has(mostrar):
		return
	var tiro: Dictionary = _tiros[mostrar]
	var puntos: PackedVector2Array = tiro["puntos"]
	for i in range(1, puntos.size()):
		draw_circle(puntos[i], 4.5, Color(PixelUI.TINTA, 0.55))
		draw_circle(puntos[i], 3.0, Color(PixelUI.PERGAMINO_CLARO, 0.85))
	var fin: Vector2 = tiro["fin"]
	if fin == Vector2.INF:
		return  # salió del mapa: no hay punto de impacto
	for d: Vector2 in [Vector2(9, 9), Vector2(9, -9)]:
		draw_line(fin - d, fin + d, PixelUI.TINTA, 8.0)
		draw_line(fin - d, fin + d, PixelUI.PERGAMINO_CLARO, 4.0)
	if fuente:
		PixelUI.texto(self, fuente, fin + Vector2(-80, -20), "%d° · %d" % [tiro["angulo"], tiro["potencia"]],
				24, PixelUI.PERGAMINO_CLARO, 160.0, HORIZONTAL_ALIGNMENT_CENTER)
