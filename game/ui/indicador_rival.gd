class_name IndicadorRival
extends Control
## Flecha en el borde de la pantalla hacia cada rival que está fuera de vista, con la
## distancia en horizontal para calcular el tiro. Solo mientras se apunta.

## Márgenes para no tapar el HUD (arriba las barras, a los lados los botones).
const MARGEN_LADO := 230.0
const MARGEN_ARRIBA := 130.0
const MARGEN_ABAJO := 150.0
## Píxeles del mundo por cada "metro" que se muestra.
const PIXELES_POR_METRO := 20.0

var juego: Juego
var fuente: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var p := juego.partida
	if p == null or p.fase != Partida.Fase.APUNTAR:
		return
	var activo := p.jugador_activo()
	var vista := get_viewport().get_canvas_transform()
	var zona := Rect2(Vector2(MARGEN_LADO, MARGEN_ARRIBA),
			size - Vector2(MARGEN_LADO * 2.0, MARGEN_ARRIBA + MARGEN_ABAJO))
	for j in p.jugadores:
		if j.id == activo.id or not j.vivo:
			continue
		var punto: Vector2 = vista * (Vector2(j.x, j.centro_y()) / Fijo.ESCALA)
		if Rect2(Vector2.ZERO, size).has_point(punto):
			continue
		var borde := punto.clamp(zona.position, zona.end)
		var dir := (punto - borde).normalized()
		var color := DibujoPersonajes.color_principal(str(j.personaje.get("id", "brasa")))
		draw_circle(borde, 26.0, PixelUI.TINTA)
		draw_circle(borde, 20.0, color)
		var lado := dir.orthogonal()
		var punta := PackedVector2Array([borde + dir * 46.0, borde + dir * 24.0 + lado * 16.0,
				borde + dir * 24.0 - lado * 16.0])
		draw_colored_polygon(punta, PixelUI.TINTA)
		var metros := roundi(absf(j.x - activo.x) / float(Fijo.ESCALA) / PIXELES_POR_METRO)
		PixelUI.texto(self, fuente, borde + Vector2(-50, -36), "%d m" % metros, 28,
				PixelUI.PERGAMINO_CLARO, 100.0, HORIZONTAL_ALIGNMENT_CENTER)
