class_name PantallaRetos
extends Control
## Retos del pase (v0.7.5): diarios a la izquierda y semanales a la derecha, cada
## uno con su barra de progreso y la XP que da. Se completan solos al jugar.

var fuente: Font
var _t: float = 0.0


func _ready() -> void:
	Retos.cargar()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var activos := Retos.activos()
	var diarios := activos.filter(func(r: Dictionary) -> bool: return r["tipo"] == "diario")
	var semanales := activos.filter(func(r: Dictionary) -> bool: return r["tipo"] == "semanal")
	_columna(Rect2(Vector2(40, 0), Vector2(580, 540)), Textos.t("DIARIOS"),
			Textos.t("CAMBIAN_HORAS", [Retos.horas_hasta_manana()]), diarios, 132.0)
	_columna(Rect2(Vector2(660, 0), Vector2(580, 540)), Textos.t("SEMANALES"),
			Textos.t("CAMBIAN_DIAS", [Retos.dias_hasta_lunes()]), semanales, 92.0)


func _columna(r: Rect2, titulo: String, cambio: String, retos: Array, alto: float) -> void:
	Estilo.panel(self, r)
	PixelUI.texto(self, fuente, r.position + Vector2(28, 50), titulo.to_upper(), 28, PixelUI.TINTA)
	PixelUI.texto(self, fuente, r.position + Vector2(28, 50), cambio, 17, Estilo.TEXTO_SUAVE, r.size.x - 56,
			HORIZONTAL_ALIGNMENT_RIGHT)
	var y := r.position.y + 72
	for reto: Dictionary in retos:
		_fila(Rect2(Vector2(r.position.x + 22, y), Vector2(r.size.x - 44, alto - 10)), reto)
		y += alto


func _fila(r: Rect2, reto: Dictionary) -> void:
	var hecho := Retos.completado(reto)
	var meta := int(reto["meta"])
	var v := mini(Retos.valor(reto), meta)
	PixelUI.dibujar(self, "pergamino", r)
	# Medallón: check verde si está hecho, pergamino de retos si no.
	var c := Vector2(r.position.x + 40, r.get_center().y)
	PixelUI.redondo(self, c, 63, "verde" if hecho else "crema")
	PixelUI.icono(self, "check" if hecho else "retos", c)
	var x := r.position.x + 82
	var ancho := r.size.x - 82 - 118
	var alto_texto := 18 if r.size.y > 100 else 17
	PixelUI.texto(self, fuente, Vector2(x, r.position.y + (40 if r.size.y > 100 else 30)), Retos.texto(reto), alto_texto,
			Estilo.TEXTO_SUAVE if hecho else PixelUI.TINTA, ancho)
	var barra := Rect2(Vector2(x, r.end.y - (44 if r.size.y > 100 else 34)), Vector2(snappedf(ancho, 3), 18))
	PixelUI.barra(self, barra, float(v) / float(meta), Color("#6EAA40") if hecho else Color("#E8B24C"))
	PixelUI.texto(self, fuente, barra.position + Vector2(6, 15), "%d / %d" % [v, meta], 14, PixelUI.PERGAMINO_CLARO,
			barra.size.x - 12, HORIZONTAL_ALIGNMENT_RIGHT, 4)
	# XP que da.
	var placa := Rect2(Vector2(r.end.x - 108, r.get_center().y - 22), Vector2(96, 44))
	PixelUI.placa(self, placa, "apagado" if hecho else "violeta")
	PixelUI.texto(self, fuente, Vector2(placa.position.x, placa.position.y + 29), "+%d XP" % int(reto["xp"]), 16,
			PixelUI.PERGAMINO_CLARO, placa.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
