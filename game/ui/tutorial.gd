class_name Tutorial
extends Control
## Tutorial de 5 páginas que se muestra la primera vez que se juega (y desde Ajustes).
## Cada página tiene un dibujo sencillo que señala la parte del HUD que explica.

signal cerrado

const PAGINAS := ["TUTO_1", "TUTO_2", "TUTO_3", "TUTO_4", "TUTO_5"]

var fuente: Font
var _pagina: int = 0
var _titulo: Label
var _texto: Label
var _boton: Button
var _dibujo: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Theme.new()
	theme.default_font = fuente
	var velo := ColorRect.new()
	velo.color = Color(Paleta.TINTA, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var panel := PanelContainer.new()
	var estilo := Hud._estilo_caja(Paleta.CREMA_SOL, 30)
	estilo.content_margin_left = 44
	estilo.content_margin_right = 44
	estilo.content_margin_top = 30
	estilo.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", estilo)
	panel.custom_minimum_size = Vector2(820, 470)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -235
	panel.offset_bottom = 235
	add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 16)
	panel.add_child(caja)
	_titulo = _etiqueta(40)
	caja.add_child(_titulo)
	_dibujo = Ilustracion.new()
	_dibujo.custom_minimum_size = Vector2(0, 150)
	caja.add_child(_dibujo)
	_texto = _etiqueta(25)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(730, 110)
	caja.add_child(_texto)
	_boton = Button.new()
	_boton.custom_minimum_size = Vector2(300, 72)
	_boton.add_theme_font_override("font", fuente)
	_boton.add_theme_font_size_override("font_size", 30)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_boton.add_theme_color_override(estado, Color.WHITE)
	_boton.add_theme_stylebox_override("normal", Hud._estilo_caja(Paleta.CORAL, 36))
	_boton.add_theme_stylebox_override("hover", Hud._estilo_caja(Paleta.CORAL.lightened(0.08), 36))
	_boton.add_theme_stylebox_override("pressed", Hud._estilo_caja(Paleta.CORAL.darkened(0.12), 36))
	_boton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_boton.pressed.connect(_siguiente)
	var centro := CenterContainer.new()
	centro.add_child(_boton)
	caja.add_child(centro)
	_mostrar()


func _etiqueta(tam: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Paleta.TINTA)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _mostrar() -> void:
	var clave: String = PAGINAS[_pagina]
	_titulo.text = "%d/%d · %s" % [_pagina + 1, PAGINAS.size(), Textos.t(clave + "_T")]
	_texto.text = Textos.t(clave)
	_boton.text = Textos.t("TUTO_OK") if _pagina == PAGINAS.size() - 1 else Textos.t("SIGUIENTE")
	_dibujo.set("pagina", _pagina)
	_dibujo.queue_redraw()


func _siguiente() -> void:
	_pagina += 1
	if _pagina >= PAGINAS.size():
		cerrado.emit()
		queue_free()
		return
	_mostrar()


## Dibujo de cada página (hecho con las mismas formas que el HUD).
class Ilustracion extends Control:
	var pagina: int = 0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		match pagina:
			0:
				for k in 2:
					_tecla(c + Vector2(-150 + k * 90, 0), "◀" if k == 0 else "▶")
				_tecla(c + Vector2(80, -36), "▲")
				_tecla(c + Vector2(80, 36), "▼")
				DibujoPersonajes.transformar(self, c + Vector2(220, 50), 0.0, Vector2(1.4, 1.4))
				DibujoPersonajes.dibujar(self, "brasa", _t, 45.0 + sin(_t * 2.0) * 25.0, 0.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			1:
				var k := fposmod(_t * 0.6, 1.0)
				var barra := Rect2(c + Vector2(-260, -18), Vector2(380, 36))
				draw_rect(barra.grow(3), Paleta.TINTA)
				draw_rect(barra, Paleta.ROCA_SOMBRA.lerp(Paleta.ROCA, 0.35))
				draw_rect(Rect2(barra.position, Vector2(barra.size.x * k, barra.size.y)),
						Paleta.ORO_ATARDECER.lerp(Paleta.MAGMA, k))
				draw_circle(c + Vector2(220, 0), 62, Paleta.TINTA)
				draw_circle(c + Vector2(220, 0), 58, Paleta.CORAL)
			2:
				var v := sin(_t) * 10.0
				var dir := signf(v) if absf(v) > 0.5 else 1.0
				var largo := 30.0 + absf(v) * 8.0
				draw_line(c - Vector2(dir * largo * 0.6, 0), c + Vector2(dir * largo, 0), Paleta.CIELO_DIA.darkened(0.2), 14.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(dir * (largo + 22), 0),
						c + Vector2(dir * (largo - 6), -22), c + Vector2(dir * (largo - 6), 22)]), Paleta.CIELO_DIA.darkened(0.2))
				# Trayectoria que se curva con el viento.
				var puntos := PackedVector2Array()
				for i in 30:
					var s := i / 29.0
					puntos.append(c + Vector2(-300 + s * 600 + v * s * s * 8.0, 60 - sin(s * PI) * 110.0))
				draw_polyline(puntos, Color(Paleta.MAGMA, 0.7), 4.0, true)
			3:
				for i in 3:
					var p := c + Vector2(-240 + i * 100, 0)
					draw_circle(p, 40, Paleta.TINTA)
					draw_circle(p, 36, Paleta.CREMA_SOL.darkened(0.05))
					Hud.BotonHud.dibujar_icono_item(self, Partida.ITEMS[i], p, 1.0)
				draw_circle(c + Vector2(180, 0), 52, Paleta.TINTA)
				draw_circle(c + Vector2(180, 0), 48, Paleta.MAGMA if fmod(_t, 1.2) < 0.6 else Paleta.CREMA_SOL)
				for k in 3:
					draw_circle(c + Vector2(160 + k * 20, -6 + absf(k - 1) * 8), 9, Paleta.TINTA)
					draw_circle(c + Vector2(160 + k * 20, -6 + absf(k - 1) * 8), 6.5, Paleta.ORO_ATARDECER)
			_:
				# Isla y vacío.
				var isla := PackedVector2Array([c + Vector2(-260, -10), c + Vector2(-40, -20), c + Vector2(-20, 10),
						c + Vector2(-120, 70), c + Vector2(-240, 40)])
				draw_colored_polygon(isla, Paleta.ROCA)
				draw_line(c + Vector2(-260, -10), c + Vector2(-40, -20), Paleta.MUSGO, 10.0)
				var y := fposmod(_t * 90.0, 160.0) - 60.0
				DibujoPersonajes.transformar(self, c + Vector2(60, y), sin(_t * 4.0) * 0.4, Vector2(1.2, 1.2))
				DibujoPersonajes.dibujar(self, "cirro", _t, 45.0, 0.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _tecla(p: Vector2, texto: String) -> void:
		var r := Rect2(p - Vector2(36, 30), Vector2(72, 60))
		Hud.dibujar_caja(self, r, 16)
		var f := get_theme_default_font()
		draw_string(f, p + Vector2(-12, 11), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Paleta.TINTA)
