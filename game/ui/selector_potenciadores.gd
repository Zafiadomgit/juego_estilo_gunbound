class_name SelectorPotenciadores
extends Control
## Selector de potenciadores (v0.7.3), en la pantalla de elegir campeón: tres ranuras
## con los elegidos. Al tocarlas se abre una ventana con los siete para escoger tres.
## Todo en píxel (PixelUI).

signal cambiado(lista: Array[String])

var fuente: Font
var elegidos: Array[String] = []
## Nodo donde se abre la ventana (normalmente la capa del menú).
var anfitrion: Node
var _abajo := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(420, 80)
	elegidos = Partida.potenciadores_validos(elegidos)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_abajo = e.pressed
		queue_redraw()
		if not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
			abrir()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	PixelUI.placa(self, r, "crema", _abajo)
	var dy := 3.0 if _abajo else -1.0
	PixelUI.texto(self, fuente, Vector2(24, 34 + dy), Textos.t("POTENCIADORES").to_upper(), 16, PixelUI.TINTA)
	PixelUI.texto(self, fuente, Vector2(24, 56 + dy), Textos.t("TOCA_CAMBIAR"), 13, Estilo.TEXTO_SUAVE)
	for i in elegidos.size():
		var c := Vector2(size.x - 186 + i * 60, size.y / 2.0 + dy)
		PixelUI.redondo(self, c, 63)
		PixelUI.icono(self, elegidos[i], c)


func abrir() -> void:
	var v := VentanaPotenciadores.new()
	v.fuente = fuente
	v.elegidos = elegidos.duplicate()
	v.listo.connect(func(lista: Array[String]) -> void:
		elegidos = lista
		queue_redraw()
		cambiado.emit(lista))
	(anfitrion if anfitrion else get_tree().root).add_child(v)


## Ventana con los siete potenciadores: se tocan para marcar o desmarcar (máximo 3;
## si ya hay 3, el nuevo sustituye al primero que se eligió).
class VentanaPotenciadores extends Control:
	signal listo(lista: Array[String])

	const ANCHO_TARJETA := 210
	const ALTO_TARJETA := 180

	var fuente: Font
	var elegidos: Array[String] = []
	var _tarjetas: Array[Rect2] = []
	var _boton := Rect2()
	var _panel := Rect2()

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT or e.pressed:
			accept_event()
			return
		accept_event()
		var p: Vector2 = e.position
		if _boton.has_point(p):
			listo.emit(Partida.potenciadores_validos(elegidos))
			queue_free()
			return
		for i in _tarjetas.size():
			if _tarjetas[i].has_point(p):
				var nombre: String = Partida.ITEMS[i]
				if nombre in elegidos:
					elegidos.erase(nombre)
				else:
					if elegidos.size() >= Partida.POTENCIADORES_A_ELEGIR:
						elegidos.remove_at(0)
					elegidos.append(nombre)
				queue_redraw()
				return

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(PixelUI.TINTA, 0.6))
		_panel = Rect2((size / 2.0 - Vector2(492, 318)).round(), Vector2(984, 636))
		Estilo.panel(self, _panel)
		PixelUI.texto(self, fuente, _panel.position + Vector2(40, 66), Textos.t("POTENCIADORES").to_upper(), 34, PixelUI.TINTA)
		PixelUI.texto(self, fuente, _panel.position + Vector2(40, 96),
				Textos.t("ELIGE_POTENCIADORES", [elegidos.size(), Partida.POTENCIADORES_A_ELEGIR]), 18, Estilo.TEXTO_SUAVE)
		_tarjetas.clear()
		for i in Partida.ITEMS.size():
			var fila := i / 4
			var col := i % 4
			var en_fila := 4 if fila == 0 else Partida.ITEMS.size() - 4
			var x0 := _panel.get_center().x - (en_fila * (ANCHO_TARJETA + 12) - 12) / 2.0
			var r := Rect2(Vector2(x0 + col * (ANCHO_TARJETA + 12), _panel.position.y + 116 + fila * (ALTO_TARJETA + 12)).round(),
					Vector2(ANCHO_TARJETA, ALTO_TARJETA))
			_tarjetas.append(r)
			_tarjeta(r, Partida.ITEMS[i])
		_boton = Rect2(Vector2(_panel.end.x - 300, _panel.end.y - 96), Vector2(260, 72))
		PixelUI.placa(self, _boton, "rojo")
		PixelUI.texto(self, fuente, _boton.position + Vector2(0, 46), Textos.t("LISTO").to_upper(), 28,
				PixelUI.PERGAMINO_CLARO, _boton.size.x, HORIZONTAL_ALIGNMENT_CENTER, 6)

	func _tarjeta(r: Rect2, nombre: String) -> void:
		var marcado := nombre in elegidos
		if marcado:
			PixelUI.dibujar(self, "ranura", r)
		else:
			PixelUI.dibujar(self, "pergamino", r)
		var c := Vector2(r.get_center().x, r.position.y + 48)
		PixelUI.icono(self, nombre, c, 2)
		PixelUI.texto(self, fuente, Vector2(r.position.x, r.position.y + 106), Textos.t("ITEM_" + nombre), 19,
				PixelUI.TINTA, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var lineas := _partir(Textos.t("ITEMD_" + nombre), 13, r.size.x - 24)
		for k in mini(lineas.size(), 3):
			PixelUI.texto(self, fuente, Vector2(r.position.x + 12, r.position.y + 128 + k * 16), lineas[k], 13,
					Estilo.TEXTO_SUAVE, r.size.x - 24, HORIZONTAL_ALIGNMENT_CENTER)
		if marcado:
			var orden := elegidos.find(nombre) + 1
			PixelUI.redondo(self, r.position + Vector2(r.size.x - 22, 22), 42, "rojo")
			PixelUI.texto(self, fuente, r.position + Vector2(r.size.x - 42, 29), str(orden), 17,
					PixelUI.PERGAMINO_CLARO, 40, HORIZONTAL_ALIGNMENT_CENTER, 4)

	func _partir(texto: String, tam: int, ancho: float) -> PackedStringArray:
		var lineas := PackedStringArray()
		var actual := ""
		for palabra in texto.split(" "):
			var prueba := palabra if actual == "" else actual + " " + palabra
			if fuente.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho and actual != "":
				lineas.append(actual)
				actual = palabra
			else:
				actual = prueba
		if actual != "":
			lineas.append(actual)
		return lineas
