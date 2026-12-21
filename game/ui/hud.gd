class_name Hud
extends Control
## HUD táctil del combate, según la maqueta (docs/arte/hud-maqueta/hud.html):
## tarjetas de jugador arriba a los lados, turno + temporizador + viento arriba en el
## centro, movimiento y ángulo abajo a la izquierda, barra de potencia abajo en el
## centro y DISPARAR + especial + ulti abajo a la derecha.
##
## El HUD no toca la simulación: solo la lee y emite señales con lo que pulsa el
## jugador. El controlador (`juego.gd`) convierte esas señales en entradas.

signal mover_cambiado(direccion: int)
signal angulo_cambiado(direccion: int)
signal disparo_presionado
signal disparo_soltado
signal especial_alternado(activo: bool)
signal ulti_alternada(activa: bool)
signal revancha_pedida
signal menu_pedido
signal item_pedido(item: String)
signal pausa_cambiada(pausado: bool)

var partida: Partida
var fuente: Font
var fuente_negrita: Font

## Potencia que se está cargando (0..100) o -1 si no se carga.
var potencia_cargando: int = -1
var especial_activo: bool = false
var ulti_activa: bool = false
## Nombre que se muestra de cada jugador ("Jugador 1", "IA"…).
var nombres: Array[String] = []
## Es el turno de la IA: los controles se ven pero no responden.
var bloqueado: bool = false
var ia_pensando: bool = false
## Partida online: sin revancha directa y el aviso dice "turno del rival".
var online: bool = false

var _tarjetas: Array[TarjetaJugador] = []
var _temporizador: Temporizador
var _viento: IndicadorViento
var _potencia: BarraPotencia
var _boton_disparo: BotonHud
var _boton_especial: BotonHud
var _boton_ulti: BotonHud
var _dial: DialAngulo
var _banner: Label
var _panel_fin: PanelContainer
var _texto_fin: Label
var _resumen: ResumenPartida
var _velo_fin: ColorRect
var _tiempo_banner: float = 0.0
var _botones_item: Array[BotonHud] = []
var _botones_control: Array[BotonHud] = []
var _nombre_especial: Label
var _aviso_ia: Label
var _panel_pausa: PanelContainer
var _texto_xp: Label


func configurar(p_partida: Partida, p_fuente: Font, p_negrita: Font) -> void:
	partida = p_partida
	fuente = p_fuente
	fuente_negrita = p_negrita
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in get_children():
		c.queue_free()
	_tarjetas.clear()
	_botones_item.clear()
	_botones_control.clear()
	if nombres.size() != partida.jugadores.size():
		nombres.clear()
		for j in partida.jugadores:
			nombres.append(Textos.t("JUGADOR_N", [j.id + 1]))
	_construir()


func _construir() -> void:
	# Tarjetas de jugador (izquierda: jugador 0, derecha: jugador 1).
	for i in partida.jugadores.size():
		var t := TarjetaJugador.new()
		t.hud = self
		t.jugador = partida.jugadores[i]
		t.size = Vector2(330, 96)
		t.derecha = i == 1
		if i == 0:
			_anclar(t, Control.PRESET_TOP_LEFT, Vector2(18, 14))
		else:
			_anclar(t, Control.PRESET_TOP_RIGHT, Vector2(-348, 14))
		add_child(t)
		_tarjetas.append(t)
	# Centro arriba: temporizador y viento.
	_temporizador = Temporizador.new()
	_temporizador.hud = self
	_temporizador.size = Vector2(150, 96)
	_anclar(_temporizador, Control.PRESET_CENTER_TOP, Vector2(-160, 14))
	add_child(_temporizador)
	_viento = IndicadorViento.new()
	_viento.hud = self
	_viento.size = Vector2(170, 96)
	_anclar(_viento, Control.PRESET_CENTER_TOP, Vector2(-2, 14))
	add_child(_viento)
	# Abajo a la izquierda: mover ◀ ▶ y ángulo ▲ ▼.
	var mover_izq := _boton("◀", Vector2(96, 96), Control.PRESET_BOTTOM_LEFT, Vector2(24, -122))
	_botones_control.append(mover_izq)
	mover_izq.presionado.connect(func() -> void: mover_cambiado.emit(-1))
	mover_izq.soltado.connect(func() -> void: mover_cambiado.emit(0))
	var mover_der := _boton("▶", Vector2(96, 96), Control.PRESET_BOTTOM_LEFT, Vector2(132, -122))
	_botones_control.append(mover_der)
	mover_der.presionado.connect(func() -> void: mover_cambiado.emit(1))
	mover_der.soltado.connect(func() -> void: mover_cambiado.emit(0))
	var subir := _boton("▲", Vector2(80, 62), Control.PRESET_BOTTOM_LEFT, Vector2(256, -214))
	_botones_control.append(subir)
	subir.presionado.connect(func() -> void: angulo_cambiado.emit(1))
	subir.soltado.connect(func() -> void: angulo_cambiado.emit(0))
	var bajar := _boton("▼", Vector2(80, 62), Control.PRESET_BOTTOM_LEFT, Vector2(256, -78))
	_botones_control.append(bajar)
	bajar.presionado.connect(func() -> void: angulo_cambiado.emit(-1))
	bajar.soltado.connect(func() -> void: angulo_cambiado.emit(0))
	# Dial del ángulo (v0.7.1): semicírculo con la aguja y el número.
	_dial = DialAngulo.new()
	_dial.hud = self
	_dial.size = Vector2(112, 72)
	_anclar(_dial, Control.PRESET_BOTTOM_LEFT, Vector2(240, -148))
	add_child(_dial)
	# Centro abajo: barra de potencia.
	_potencia = BarraPotencia.new()
	_potencia.hud = self
	_potencia.size = Vector2(470, 78)
	_anclar(_potencia, Control.PRESET_CENTER_BOTTOM, Vector2(-215, -100))
	add_child(_potencia)
	# Abajo a la derecha: especial y DISPARAR.
	_boton_especial = _boton("", Vector2(104, 104), Control.PRESET_BOTTOM_RIGHT, Vector2(-290, -130))
	_boton_especial.redondo = true
	_boton_especial.dibujo_especial = true
	_boton_especial.presionado.connect(_alternar_especial)
	_nombre_especial = _etiqueta("", 18, Color.WHITE)
	_nombre_especial.size = Vector2(200, 28)
	_nombre_especial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre_especial.add_theme_constant_override("outline_size", 8)
	_nombre_especial.add_theme_color_override("font_outline_color", Paleta.TINTA)
	_anclar(_nombre_especial, Control.PRESET_BOTTOM_RIGHT, Vector2(-338, -164))
	add_child(_nombre_especial)
	_boton_disparo = _boton(Textos.t("DISPARAR"), Vector2(150, 150), Control.PRESET_BOTTOM_RIGHT, Vector2(-172, -170))
	_boton_disparo.redondo = true
	_boton_disparo.color = Paleta.CORAL
	_boton_disparo.color_texto = Color.WHITE
	_boton_disparo.tam_texto = 24
	_boton_disparo.tam_texto = 24 if Textos.idioma() == "es" else 32
	# Encima de DISPARAR: la ulti, con su barra de carga alrededor.
	_boton_ulti = _boton("ULTI", Vector2(96, 96), Control.PRESET_BOTTOM_RIGHT, Vector2(-145, -292))
	_boton_ulti.redondo = true
	_boton_ulti.es_ulti = true
	_boton_ulti.tam_texto = 22
	_boton_ulti.presionado.connect(_alternar_ulti)
	_botones_control.append(_boton_disparo)
	_botones_control.append(_boton_especial)
	_botones_control.append(_boton_ulti)
	_boton_disparo.presionado.connect(func() -> void: disparo_presionado.emit())
	_boton_disparo.soltado.connect(func() -> void: disparo_soltado.emit())
	# Banner de turno y panel de fin de partida.
	_banner = _etiqueta("", 52, Color.WHITE)
	_banner.size = Vector2(900, 80)
	_anclar(_banner, Control.PRESET_CENTER, Vector2(-450, -170))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.add_theme_color_override("font_outline_color", Paleta.TINTA)
	_banner.modulate.a = 0.0
	add_child(_banner)
	# Ítems: columna a la izquierda, a media altura.
	for i in Partida.ITEMS.size():
		var item: String = Partida.ITEMS[i]
		var b := _boton("", Vector2(78, 78), Control.PRESET_CENTER_LEFT, Vector2(22, -150 + i * 90))
		b.redondo = true
		b.icono_item = item
		b.presionado.connect(func() -> void: item_pedido.emit(item))
		_botones_item.append(b)
	# Pausa (arriba, junto al viento).
	var pausa := _boton("Ⅱ", Vector2(64, 64), Control.PRESET_CENTER_TOP, Vector2(186, 30))
	pausa.redondo = true
	pausa.tam_texto = 30
	pausa.presionado.connect(func() -> void: _mostrar_pausa(true))
	# Aviso del turno de la IA.
	_aviso_ia = _etiqueta(Textos.t("TURNO_RIVAL") if online else Textos.t("PENSANDO"), 26, Color.WHITE)
	_aviso_ia.size = Vector2(600, 40)
	_aviso_ia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_ia.add_theme_constant_override("outline_size", 10)
	_aviso_ia.add_theme_color_override("font_outline_color", Paleta.TINTA)
	_anclar(_aviso_ia, Control.PRESET_CENTER_TOP, Vector2(-300, 124))
	add_child(_aviso_ia)
	_construir_panel_fin()
	_construir_panel_pausa()


func _construir_panel_fin() -> void:
	_panel_fin = PanelContainer.new()
	var estilo := _estilo_caja(Paleta.CREMA_SOL, 28)
	estilo.content_margin_left = 40
	estilo.content_margin_right = 40
	estilo.content_margin_top = 28
	estilo.content_margin_bottom = 28
	_panel_fin.add_theme_stylebox_override("panel", estilo)
	_panel_fin.custom_minimum_size = Vector2(520, 0)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 18)
	_texto_fin = _etiqueta("", 46, Estilo.TEXTO)
	_texto_fin.add_theme_constant_override("outline_size", 10)
	_texto_fin.add_theme_color_override("font_outline_color", Color("#0B1020"))
	_texto_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_texto_fin)
	_texto_xp = _etiqueta("", 24, Color("#F2B84B"))
	_texto_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_xp.visible = false
	caja.add_child(_texto_xp)
	_resumen = ResumenPartida.new()
	_resumen.fuente = fuente_negrita
	_resumen.custom_minimum_size = Vector2(640, 250)
	caja.add_child(_resumen)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 20)
	var revancha := _boton_texto(Textos.t("REVANCHA"), Paleta.CORAL, Color.WHITE)
	revancha.pressed.connect(func() -> void: revancha_pedida.emit())
	revancha.visible = not online
	fila.add_child(revancha)
	var menu := _boton_texto(Textos.t("MENU"), Paleta.NUBE, Paleta.TINTA)
	menu.pressed.connect(func() -> void: menu_pedido.emit())
	fila.add_child(menu)
	caja.add_child(fila)
	_panel_fin.add_child(caja)
	_panel_fin.visible = false
	# Velo oscuro detrás del panel: el combate queda de fondo y el resumen se lee mejor.
	_velo_fin = ColorRect.new()
	_velo_fin.color = Color(Paleta.TINTA, 0.45)
	_velo_fin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo_fin.mouse_filter = Control.MOUSE_FILTER_STOP
	_velo_fin.visible = false
	add_child(_velo_fin)
	add_child(_panel_fin)


func _construir_panel_pausa() -> void:
	_panel_pausa = PanelContainer.new()
	var estilo := _estilo_caja(Paleta.CREMA_SOL, 28)
	estilo.content_margin_left = 40
	estilo.content_margin_right = 40
	estilo.content_margin_top = 28
	estilo.content_margin_bottom = 28
	_panel_pausa.add_theme_stylebox_override("panel", estilo)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 18)
	var titulo := _etiqueta(Textos.t("PAUSA"), 46, Estilo.TEXTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var seguir := _boton_texto(Textos.t("SEGUIR"), Paleta.MUSGO, Color.WHITE)
	seguir.custom_minimum_size = Vector2(340, 72)
	seguir.pressed.connect(func() -> void: _mostrar_pausa(false))
	caja.add_child(seguir)
	var salir := _boton_texto(Textos.t("ABANDONAR"), Paleta.NUBE, Paleta.TINTA)
	salir.custom_minimum_size = Vector2(340, 72)
	salir.pressed.connect(func() -> void: menu_pedido.emit())
	caja.add_child(salir)
	_panel_pausa.add_child(caja)
	_panel_pausa.visible = false
	add_child(_panel_pausa)


func _mostrar_pausa(mostrar: bool) -> void:
	if partida.fase == Partida.Fase.FIN:
		return
	_panel_pausa.visible = mostrar
	if mostrar:
		_panel_pausa.reset_size()
		var tam := _panel_pausa.get_combined_minimum_size()
		_panel_pausa.size = tam
		_anclar(_panel_pausa, Control.PRESET_CENTER, -tam / 2.0)
		_panel_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	pausa_cambiada.emit(mostrar)


func mostrar_banner(texto: String) -> void:
	_banner.text = texto
	_tiempo_banner = 1.6


func mostrar_fin(texto: String, estadisticas: Array[Dictionary] = [], ganador: int = -1, turnos: int = 0) -> void:
	_texto_fin.text = texto
	_resumen.visible = not estadisticas.is_empty()
	_resumen.configurar(estadisticas, nombres, ganador, turnos)
	_velo_fin.visible = true
	_panel_fin.visible = true
	# Se centra tras conocer su tamaño real.
	_panel_fin.reset_size()
	var tam := _panel_fin.get_combined_minimum_size()
	_panel_fin.size = tam
	_anclar(_panel_fin, Control.PRESET_CENTER, -tam / 2.0)
	_panel_fin.mouse_filter = Control.MOUSE_FILTER_STOP


## Experiencia del pase ganada en la partida (debajo del título del final).
func mostrar_xp(res: Dictionary) -> void:
	var cad := Textos.t("XP_GANADA", [int(res.get("xp", 0))])
	if int(res.get("nivel_despues", 0)) > int(res.get("nivel_antes", 0)):
		cad += "  ·  " + Textos.t("SUBE_NIVEL", [int(res["nivel_despues"])])
	var liga: Dictionary = res.get("liga", {})
	if not liga.is_empty():
		var d := int(liga["cambio"])
		cad += "\n" + Textos.t("PL_CAMBIO", ["+" if d >= 0 else "", d, str(liga["liga_despues"]), int(liga["despues"])])
		if str(liga["liga_antes"]) != str(liga["liga_despues"]):
			cad += "  ·  " + (Textos.t("SUBES_A") if d > 0 else Textos.t("BAJAS_A")) + " " + str(liga["liga_despues"])
	_texto_xp.text = cad
	_texto_xp.visible = true
	if _panel_fin.visible:
		_panel_fin.reset_size()
		var tam := _panel_fin.get_combined_minimum_size()
		_panel_fin.size = tam
		_anclar(_panel_fin, Control.PRESET_CENTER, -tam / 2.0)
		_panel_fin.mouse_filter = Control.MOUSE_FILTER_STOP


func _alternar_especial() -> void:
	var j := partida.jugador_activo()
	if j.enfriamiento_especial > 0 or bloqueado:
		return
	especial_activo = not especial_activo
	especial_alternado.emit(especial_activo)
	# Especial y ulti se excluyen: elegir uno apaga el otro.
	if especial_activo and ulti_activa:
		ulti_activa = false
		ulti_alternada.emit(false)


func _alternar_ulti() -> void:
	var j := partida.jugador_activo()
	if not partida.ulti_lista(j) or bloqueado:
		return
	ulti_activa = not ulti_activa
	ulti_alternada.emit(ulti_activa)
	if ulti_activa and especial_activo:
		especial_activo = false
		especial_alternado.emit(false)


func _process(delta: float) -> void:
	if partida == null:
		return
	_tiempo_banner = maxf(0.0, _tiempo_banner - delta)
	_banner.modulate.a = clampf(_tiempo_banner / 0.4, 0.0, 1.0)
	var j := partida.jugador_activo()
	var puede := partida.fase == Partida.Fase.APUNTAR and not bloqueado
	for b in _botones_control:
		b.deshabilitado = not puede
		b.ignorar = bloqueado
	_boton_especial.deshabilitado = not puede or j.enfriamiento_especial > 0
	_boton_especial.id_personaje = str(j.personaje.get("id", "brasa"))
	_nombre_especial.text = Textos.nombre_ataque(j.personaje["especial"])
	for b in _botones_item:
		var quedan: int = int(j.items.get(b.icono_item, 0))
		b.cantidad = quedan
		b.deshabilitado = not puede or j.item_usado or quedan <= 0
		b.ignorar = bloqueado
		b.activo = (b.icono_item == "doble" and j.doble_pendiente) or (b.icono_item == "escudo" and j.escudo > 0)
	_aviso_ia.visible = ia_pensando and partida.fase == Partida.Fase.APUNTAR
	_boton_especial.activo = especial_activo
	_boton_ulti.activo = ulti_activa
	_boton_ulti.carga = float(j.carga_ulti) / float(partida.reglas["ulti_carga_max"])
	_boton_ulti.deshabilitado = not puede or not partida.ulti_lista(j)
	_boton_ulti.id_personaje = str(j.personaje.get("id", "brasa"))
	_nombre_especial.text = Textos.nombre_ataque(j.personaje["ulti"]) if ulti_activa \
			else Textos.nombre_ataque(j.personaje["especial"])	# Turnos propios que faltan para el especial (incluido el actual).
	_boton_especial.enfriamiento = mini(j.enfriamiento_especial,
			int(j.personaje["especial"]["enfriamiento_turnos"]))
	for c in get_children():
		if c is Control:
			c.queue_redraw()


# --- Ayudas de construcción -----------------------------------------------------

## Ancla `c` a una esquina o borde de la pantalla y lo desplaza desde ahí.
## Con el estiramiento "expand", así el HUD se adapta a pantallas más anchas.
func _anclar(c: Control, preset: int, desplazamiento: Vector2) -> void:
	var tam := c.size
	c.set_anchors_preset(preset)
	c.offset_left = desplazamiento.x
	c.offset_top = desplazamiento.y
	c.offset_right = desplazamiento.x + tam.x
	c.offset_bottom = desplazamiento.y + tam.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _boton(texto: String, tam: Vector2, preset: int, pos: Vector2) -> BotonHud:
	var b := BotonHud.new()
	b.hud = self
	b.texto = texto
	b.size = tam
	_anclar(b, preset, pos)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(b)
	return b


func _etiqueta(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fuente_negrita)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _boton_texto(texto: String, fondo: Color, color_texto: Color) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(200, 72)
	b.add_theme_font_override("font", fuente_negrita)
	b.add_theme_font_size_override("font_size", 30)
	var claro := fondo.get_luminance() > 0.7
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, Estilo.TEXTO if claro else color_texto)
	b.add_theme_color_override("font_outline_color", Color("#0B1020"))
	b.add_theme_constant_override("outline_size", 6)
	var normal := Estilo.estilo_panel(36, Estilo.FILO if claro else fondo.darkened(0.45),
			Estilo.FONDO_ALTO if claro else fondo, 0.95, 10)
	var encima := normal.duplicate() as StyleBoxFlat
	encima.bg_color = normal.bg_color.lightened(0.08)
	var pulsado := normal.duplicate() as StyleBoxFlat
	pulsado.bg_color = normal.bg_color.darkened(0.15)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("pressed", pulsado)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## Caja de la interfaz: marco pintado de latón y madera si está el arte (v0.6.0),
## o crema redondeada con contorno de tinta si no. Las cajas muy pequeñas (radio
## menor de 20) siguen siendo planas: el marco no cabe.
static func _estilo_caja(color: Color, radio: int) -> StyleBox:
	# v0.7.1: las cajas claras son de cristal oscuro con filo de oro (Estilo).
	if color.get_luminance() > 0.7:
		return Estilo.estilo_panel(radio, Estilo.FILO, Estilo.FONDO, 0.92, 24)
	if radio >= 20 and ArteHud.disponible():
		return ArteHud.estilo(color).duplicate()
	var e := StyleBoxFlat.new()
	e.bg_color = color
	e.set_corner_radius_all(radio)
	e.border_color = Paleta.TINTA
	e.set_border_width_all(3)
	e.shadow_color = Color(Paleta.TINTA, 0.25)
	e.shadow_offset = Vector2(0, 5)
	e.shadow_size = 2
	return e


## Caja redondeada de las piezas del HUD (crema con contorno de tinta).
static func dibujar_caja(c: CanvasItem, rect: Rect2, radio: float, color: Color = Paleta.CREMA_SOL) -> void:
	if color.get_luminance() > 0.7:
		Estilo.panel(c, rect, radio)
		return
	var estilo := _estilo_caja(color, int(radio))
	estilo.draw(c.get_canvas_item(), rect)


# --- Piezas del HUD ---------------------------------------------------------------

## Placa de jugador (v0.7.1): medallón con el retrato del campeón y aro del color del
## equipo, nombre, vida con número y, finas debajo, combustible y carga de la ulti.
## La del jugador 2 va en espejo (retrato a la derecha). La del turno brilla.
class TarjetaJugador extends Control:
	var hud: Hud
	var jugador: JugadorSim
	var derecha := false

	func _draw() -> void:
		var activo := hud.partida.activo == jugador.id and hud.partida.fase != Partida.Fase.FIN
		var equipo := Paleta.equipo(jugador.equipo)
		var t := Time.get_ticks_msec() / 1000.0
		var f := hud.fuente_negrita
		var placa := Rect2(Vector2(44, 10), Vector2(size.x - 48, size.y - 20)) if not derecha \
				else Rect2(Vector2(4, 10), Vector2(size.x - 48, size.y - 20))
		if activo:
			var e := StyleBoxFlat.new()
			e.bg_color = Color(equipo, 0.25 + 0.12 * sin(t * 4.0))
			e.set_corner_radius_all(24)
			e.draw(get_canvas_item(), placa.grow(6))
		Estilo.panel(self, placa, 18, equipo if activo else Estilo.FILO_OSCURO.lightened(0.2), 0.86, 3.0)
		# Medallón del retrato, por fuera del borde de la placa.
		var c := Vector2(48, size.y / 2.0) if not derecha else Vector2(size.x - 48, size.y / 2.0)
		draw_circle(c + Vector2(0, 4), 46, Estilo.SOMBRA)
		draw_circle(c, 46, equipo.darkened(0.5))
		draw_circle(c, 42, equipo)
		draw_circle(c, 37, equipo.darkened(0.55))
		draw_circle(c + Vector2(0, -6), 30, equipo.darkened(0.3))
		var id := str(jugador.personaje.get("id", "brasa"))
		var e2 := DibujoPersonajes.escala_para(id, 64.0)
		DibujoPersonajes.transformar(self, c + Vector2(0, 30), 0.0, Vector2(e2 * (-1.0 if derecha else 1.0), e2))
		DibujoPersonajes.dibujar(self, id, t, 35.0, 0.0)
		draw_set_transform(Vector2.ZERO)
		# Marca de equipo (círculo / rombo) sobre el medallón.
		var m := c + Vector2(30 if not derecha else -30, 30)
		if jugador.equipo == 0:
			draw_circle(m, 11, Color("#0B1020"))
			draw_circle(m, 8, equipo)
		else:
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -13), m + Vector2(13, 0),
					m + Vector2(0, 13), m + Vector2(-13, 0)]), Color("#0B1020"))
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -9), m + Vector2(9, 0),
					m + Vector2(0, 9), m + Vector2(-9, 0)]), equipo)
		# Textos y barras.
		var x0 := placa.position.x + (54.0 if not derecha else 14.0)
		var ancho := placa.size.x - 68.0
		var alin := HORIZONTAL_ALIGNMENT_LEFT if not derecha else HORIZONTAL_ALIGNMENT_RIGHT
		var nombre := "%s · %s" % [hud.nombres[jugador.id], jugador.personaje["nombre"]]
		Estilo.texto(self, f, Vector2(x0, placa.position.y + 27), nombre, 19, Estilo.TEXTO, ancho, alin)
		var k_vida := float(jugador.vida) / float(jugador.vida_max)
		var color_vida := Color("#6FCF5A") if k_vida > 0.5 else (Color("#F2B84B") if k_vida > 0.25 else Color("#F0604A"))
		var barra := Rect2(Vector2(x0, placa.position.y + 36), Vector2(ancho, 16))
		Estilo.barra(self, barra, k_vida, color_vida)
		var cifra := str(jugador.vida)
		Estilo.texto(self, f, barra.position + Vector2(0, 14), cifra, 14, Color.WHITE, ancho - 8,
				HORIZONTAL_ALIGNMENT_RIGHT if not derecha else HORIZONTAL_ALIGNMENT_LEFT)
		var mitad := (ancho - 8.0) / 2.0
		var k_comb := float(jugador.combustible) / float(jugador.combustible_max)
		var y_finas := placa.position.y + 59
		Estilo.barra(self, Rect2(x0, y_finas, mitad, 6), k_comb, Color("#F2B84B"))
		var k_ulti := float(jugador.carga_ulti) / float(hud.partida.reglas["ulti_carga_max"])
		var llena := k_ulti >= 1.0
		var brillo := 0.5 + 0.5 * sin(t * 6.0)
		Estilo.barra(self, Rect2(x0 + mitad + 8, y_finas, mitad, 6), k_ulti,
				BotonHud.COLOR_ULTI.lerp(Color.WHITE, brillo * 0.6) if llena else BotonHud.COLOR_ULTI)
		# Estados activos: escudo y doble disparo, junto al medallón.
		var x := placa.end.x - 22.0 if not derecha else placa.position.x + 22.0
		var paso := -30.0 if not derecha else 30.0
		if jugador.escudo > 0:
			BotonHud.dibujar_icono_item(self, "escudo", Vector2(x, placa.position.y - 2), 0.5)
			x += paso
		if jugador.doble_pendiente:
			BotonHud.dibujar_icono_item(self, "doble", Vector2(x, placa.position.y - 2), 0.5)


## Turno y segundos restantes en un anillo que se vacía.
class Temporizador extends Control:
	var hud: Hud

	func _draw() -> void:
		var p := hud.partida
		var f := hud.fuente_negrita
		var tps: int = int(p.reglas["ticks_por_segundo"])
		var total: float = float(int(p.reglas["segundos_por_turno"]) * tps)
		var k := float(p.ticks_restantes) / total if p.fase == Partida.Fase.APUNTAR else 0.0
		Estilo.panel(self, Rect2(Vector2.ZERO, size), 20)
		Estilo.texto(self, f, Vector2(16, 32), Textos.t("TURNO").to_upper(), 14, Estilo.TEXTO_SUAVE)
		Estilo.texto(self, f, Vector2(16, 76), str(p.turno), 40, Estilo.TEXTO)
		var c := Vector2(size.x - 44, size.y / 2.0)
		var urgente := p.fase == Partida.Fase.APUNTAR and p.segundos_restantes() <= 5
		var color := Color("#F0604A") if urgente else Color("#6FCF5A")
		if urgente:
			draw_circle(c, 36 + 3 * sin(Time.get_ticks_msec() / 90.0), Color(color, 0.25))
		draw_circle(c, 32, Color("#05070F"))
		draw_arc(c, 25, 0, TAU, 48, Estilo.PISTA.lightened(0.12), 8.0, true)
		if k > 0.0:
			draw_arc(c, 25, -PI / 2.0, -PI / 2.0 + TAU * k, 48, color, 8.0, true)
		var seg := str(p.segundos_restantes()) if p.fase == Partida.Fase.APUNTAR else "–"
		Estilo.texto(self, f, c + Vector2(-30, 9), seg, 24, Estilo.TEXTO, 60, HORIZONTAL_ALIGNMENT_CENTER)


## Viento del turno: flecha con estelas que se mueve y la fuerza en grande.
class IndicadorViento extends Control:
	var hud: Hud

	func _draw() -> void:
		var v := hud.partida.viento
		var f := hud.fuente_negrita
		var t := Time.get_ticks_msec() / 1000.0
		Estilo.panel(self, Rect2(Vector2.ZERO, size), 20)
		Estilo.texto(self, f, Vector2(16, 32), Textos.t("VIENTO").to_upper(), 14, Estilo.TEXTO_SUAVE)
		var c := Vector2(62, 62)
		var fuerza := clampf(absf(v) / 10.0, 0.0, 1.0)
		var color := Color("#8FD3F4").lerp(Color("#F2B84B"), fuerza)
		var dir := signf(v)
		if v == 0:
			draw_circle(c, 7, color)
		else:
			# Estelas que corren en el sentido del viento.
			for k in 3:
				var fase := fposmod(t * (0.8 + fuerza) + k / 3.0, 1.0)
				var x := c.x + dir * (fase - 0.5) * 70.0
				var y := c.y - 14.0 + k * 14.0
				draw_line(Vector2(x - dir * 10.0, y), Vector2(x + dir * 10.0, y), Color(color, 0.5 * sin(fase * PI)), 3.0)
			var largo := 16.0 + fuerza * 18.0
			var punta := c + Vector2(dir * largo, 0)
			draw_line(c - Vector2(dir * largo, 0), punta, Color("#05070F"), 12.0)
			draw_line(c - Vector2(dir * largo, 0), punta, color, 7.0)
			draw_colored_polygon(PackedVector2Array([punta + Vector2(dir * 14, 0),
					punta + Vector2(-dir * 4, -13), punta + Vector2(-dir * 4, 13)]), color)
		Estilo.texto(self, f, Vector2(size.x - 62, 78), str(absi(v)), 40, Estilo.TEXTO, 50, HORIZONTAL_ALIGNMENT_CENTER)


## Barra de potencia (v0.7.1): pista con degradado de amarillo a rojo, marcas cada 10,
## el número grande a la derecha y la potencia del tiro anterior como una flecha de oro.
class BarraPotencia extends Control:
	var hud: Hud

	func _draw() -> void:
		var j := hud.partida.jugador_activo()
		var f := hud.fuente_negrita
		Estilo.panel(self, Rect2(Vector2.ZERO, size), 20)
		Estilo.texto(self, f, Vector2(18, 26), Textos.t("POTENCIA").to_upper(), 14, Estilo.TEXTO_SUAVE)
		var interior := Rect2(Vector2(16, 34), Vector2(size.x - 104, size.y - 48))
		var rid := get_canvas_item()
		var e := StyleBoxFlat.new()
		e.set_corner_radius_all(int(interior.size.y / 2.0) + 2)
		e.bg_color = Color("#05070F")
		e.draw(rid, interior.grow(3))
		e.set_corner_radius_all(int(interior.size.y / 2.0))
		e.bg_color = Estilo.PISTA.lightened(0.07)
		e.draw(rid, interior)
		var cargando := hud.potencia_cargando
		if cargando >= 0:
			# Degradado en franjas: amarillo → naranja → rojo.
			var w := interior.size.x * cargando / 100.0
			var tramos := 24
			for i in tramos:
				var x0 := interior.size.x * i / tramos
				if x0 >= w:
					break
				var x1 := minf(interior.size.x * (i + 1) / tramos, w)
				var k := float(i) / tramos
				var col := Color("#FFE066").lerp(Color("#FF8A2A"), minf(k * 1.6, 1.0)).lerp(Color("#F0383A"), maxf(0.0, k - 0.6) * 2.5)
				draw_rect(Rect2(interior.position + Vector2(x0, 2), Vector2(x1 - x0, interior.size.y - 4)), col)
			draw_rect(Rect2(interior.position + Vector2(4, 4), Vector2(maxf(0.0, w - 8.0), interior.size.y * 0.25)),
					Color(1, 1, 1, 0.3))
			draw_rect(Rect2(interior.position + Vector2(w - 3, 0), Vector2(3, interior.size.y)), Color.WHITE)
		# Marcas cada 10 (más largas cada 50).
		for k in range(1, 10):
			var x := interior.position.x + interior.size.x * k / 10.0
			var largo := interior.size.y * (0.5 if k == 5 else 0.28)
			draw_line(Vector2(x, interior.end.y - largo), Vector2(x, interior.end.y), Color(1, 1, 1, 0.28), 2.0)
		# Tiro anterior: flecha de oro encima de la pista.
		if j.ultima_potencia >= 0:
			var x := interior.position.x + interior.size.x * j.ultima_potencia / 100.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, interior.position.y + 2), Vector2(x - 8, interior.position.y - 10),
					Vector2(x + 8, interior.position.y - 10)]), Estilo.FILO)
			draw_line(Vector2(x, interior.position.y), Vector2(x, interior.end.y), Color(Estilo.FILO, 0.8), 2.0)
			var ant := Textos.t("ANT")
			var w_ant := f.get_string_size(ant, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			Estilo.texto(self, f, Vector2(clampf(x + 10, interior.position.x, interior.end.x - w_ant), 26), ant, 13, Estilo.FILO)
		# Número grande a la derecha.
		var valor := str(cargando) if cargando >= 0 else (str(j.ultima_potencia) if j.ultima_potencia >= 0 else "–")
		Estilo.texto(self, f, Vector2(size.x - 84, size.y - 20), valor, 38,
				Estilo.TEXTO if cargando >= 0 else Estilo.TEXTO_SUAVE, 72, HORIZONTAL_ALIGNMENT_CENTER)


## Dial del ángulo: semicírculo graduado con una aguja al ángulo actual.
class DialAngulo extends Control:
	var hud: Hud

	func _draw() -> void:
		var j := hud.partida.jugador_activo()
		var f := hud.fuente_negrita
		Estilo.panel(self, Rect2(Vector2.ZERO, size), 18)
		var c := Vector2(size.x / 2.0, size.y - 14)
		var r := size.x / 2.0 - 14
		draw_arc(c, r, PI, TAU, 24, Color("#05070F"), 7.0, true)
		draw_arc(c, r, PI, TAU, 24, Estilo.PISTA.lightened(0.15), 4.0, true)
		for k in 7:
			var a := PI + PI * k / 6.0
			draw_line(c + Vector2(cos(a), sin(a)) * (r - 6), c + Vector2(cos(a), sin(a)) * (r + 2), Color(1, 1, 1, 0.35), 2.0)
		# Ángulo visto hacia donde mira el jugador (de 0 a 180 en el semicírculo).
		var ang := deg_to_rad(float(j.angulo))
		var dir := Vector2(cos(ang), -sin(ang))
		if j.mirando < 0:
			dir.x = -dir.x
		draw_line(c, c + dir * (r - 2), Color("#05070F"), 6.0, true)
		draw_line(c, c + dir * (r - 2), Estilo.FILO, 3.0, true)
		draw_circle(c, 5, Estilo.FILO)
		Estilo.texto(self, f, Vector2(0, size.y - 8), "%d°" % j.angulo, 20, Estilo.TEXTO, size.x,
				HORIZONTAL_ALIGNMENT_CENTER, 4)


## Botón del HUD dibujado a mano, con señales de pulsar y soltar (para mantener).
class BotonHud extends Control:
	signal presionado
	signal soltado

	## Color de la ulti (violeta eléctrico, distinto del coral del especial).
	const COLOR_ULTI := Color("8a5cf0")
	## Botones de texto que se dibujan con un icono pintado: [icono, volteo].
	const ICONOS_TEXTO := {"◀": ["izquierda", Vector2(1, 1)], "▶": ["izquierda", Vector2(-1, 1)],
			"▲": ["arriba", Vector2(1, 1)], "▼": ["arriba", Vector2(1, -1)], "Ⅱ": ["pausa", Vector2(1, 1)]}
	## Icono pintado del especial de cada campeón.
	const ICONOS_ESPECIAL := {"brasa": "lluvia", "cirro": "rafaga", "raiz": "muro", "lumen": "destello",
			"coral": "racimo"}

	var hud: Hud
	var texto: String = ""
	var color: Color = Paleta.CREMA_SOL
	var color_texto: Color = Paleta.TINTA
	var tam_texto: int = 34
	var redondo: bool = false
	var deshabilitado: bool = false
	var activo: bool = false
	var dibujo_especial: bool = false
	## Botón de ulti: dibuja la carga (0..1) como un anillo alrededor.
	var es_ulti: bool = false
	var carga: float = 0.0
	var enfriamiento: int = 0
	## Personaje del especial (cambia el icono).
	var id_personaje: String = "brasa"
	## Si es un botón de ítem: "curacion", "doble" o "escudo".
	var icono_item: String = ""
	var cantidad: int = 0
	## No responde (turno de la IA).
	var ignorar: bool = false
	var _pulsado: bool = false

	func _gui_input(evento: InputEvent) -> void:
		if ignorar:
			return
		if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
			if evento.pressed and not _pulsado:
				_pulsado = true
				presionado.emit()
			elif not evento.pressed and _pulsado:
				_pulsado = false
				soltado.emit()
			accept_event()

	func _notification(que: int) -> void:
		# Si el dedo sale del botón o se pierde el foco, cuenta como soltar.
		if que == NOTIFICATION_MOUSE_EXIT and _pulsado:
			_pulsado = false
			soltado.emit()

	func _draw() -> void:
		var base := color
		if activo:
			base = Paleta.MAGMA
		if deshabilitado:
			base = base.lerp(Paleta.MUSGO_GRIS, 0.6)
		var hundido := 4.0 if _pulsado else 0.0
		var r := Rect2(Vector2(0, hundido), size - Vector2(0, 4))
		var cristal := color.is_equal_approx(Paleta.CREMA_SOL)
		if cristal and redondo:
			# v0.7.1: botones de cristal oscuro con aro de oro (el activo, de magma).
			var c := size / 2.0 + Vector2(0, hundido)
			Estilo.boton_redondo(self, c, size.x / 2.0 - 2.0, Paleta.MAGMA.darkened(0.2) if activo else Estilo.FONDO,
					Paleta.MAGMA if activo else Estilo.FILO, deshabilitado and not activo)
		elif cristal:
			Estilo.panel(self, r, 20, Paleta.MAGMA if activo else (Estilo.FILO_OSCURO if deshabilitado else Estilo.FILO),
					0.9 if not deshabilitado else 0.6)
		elif redondo and ArteHud.disponible():
			var c := size / 2.0
			draw_circle(c + Vector2(0, 5), size.x / 2.0, Color(Paleta.TINTA, 0.25))
			ArteHud.boton_redondo(self, c + Vector2(0, hundido), size.x / 2.0, base)
		elif redondo:
			var c := size / 2.0
			draw_circle(c + Vector2(0, 5), size.x / 2.0, Color(Paleta.TINTA, 0.3))
			draw_circle(c + Vector2(0, hundido), size.x / 2.0, Paleta.TINTA)
			draw_circle(c + Vector2(0, hundido), size.x / 2.0 - 4.0, base)
			draw_circle(c + Vector2(-size.x * 0.12, -size.y * 0.14 + hundido), size.x * 0.18, Color(Color.WHITE, 0.18))
		else:
			Hud.dibujar_caja(self, r, 24, base)
		if dibujo_especial:
			_dibujar_icono_especial(size / 2.0 + Vector2(0, hundido))
		if es_ulti:
			_dibujar_ulti(hundido)
			return
		if icono_item != "":
			BotonHud.dibujar_icono_item(self, icono_item, size / 2.0 + Vector2(0, hundido - 4), 1.0)
			# Contador en una pastilla abajo a la derecha.
			var c := Vector2(size.x - 14, size.y - 16)
			draw_circle(c, 14, Paleta.TINTA)
			draw_circle(c, 11.5, Paleta.CORAL if cantidad > 0 else Paleta.MUSGO_GRIS)
			var f2 := hud.fuente_negrita
			var cad := str(cantidad)
			var w := f2.get_string_size(cad, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(f2, c + Vector2(-w / 2.0, 7), cad, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		if texto in ICONOS_TEXTO and ArteHud.disponible():
			var datos: Array = ICONOS_TEXTO[texto]
			var tex := ArteHud.icono(datos[0])
			if tex:
				ArteHud.dibujar_icono(self, tex, size / 2.0 + Vector2(0, hundido - 2), minf(size.x, size.y) * 0.56,
						Color(1, 1, 1, 0.5) if deshabilitado else Color.WHITE, datos[1])
				return
		if texto != "":
			var f := hud.fuente_negrita
			var tam := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_texto)
			var pos := Vector2((size.x - tam.x) / 2.0, size.y / 2.0 + tam_texto * 0.36 + hundido)
			var col := Estilo.TEXTO if color_texto.is_equal_approx(Paleta.TINTA) else color_texto
			Estilo.texto(self, f, pos, texto, tam_texto, col, -1, HORIZONTAL_ALIGNMENT_LEFT, 6)

	## Botón de ulti: disco violeta, anillo de carga y, si está llena, un halo que late.
	func _dibujar_ulti(hundido: float) -> void:
		var c := size / 2.0 + Vector2(0, hundido)
		var r := size.x / 2.0
		var llena := carga >= 1.0
		var t := Time.get_ticks_msec() / 1000.0
		if llena and not deshabilitado:
			var pulso := 0.5 + 0.5 * sin(t * 6.0)
			draw_circle(c, r + 10.0 + pulso * 6.0, Color(COLOR_ULTI, 0.18 + 0.15 * pulso))
		var base := COLOR_ULTI if llena else COLOR_ULTI.lerp(Paleta.MUSGO_GRIS, 0.65)
		if activo:
			base = Paleta.ORO_ATARDECER
		# v0.7.1: cristal violeta (llena) u oscuro (cargando), con aro de oro.
		Estilo.boton_redondo(self, c, r - 2.0, base.darkened(0.15) if llena or activo else Estilo.FONDO,
				Estilo.FILO if llena or activo else COLOR_ULTI.lerp(Estilo.TEXTO_SUAVE, 0.4))
		# Anillo de carga (de arriba en sentido horario).
		draw_arc(c, r - 9.0, 0, TAU, 40, Color("#05070F", 0.7), 7.0, true)
		if carga > 0.0:
			draw_arc(c, r - 9.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(carga, 0.0, 1.0), 40,
					Paleta.CREMA_SOL if llena else Paleta.ORO_ATARDECER, 5.0, true)
		# Rayo central y texto.
		var icono_ulti := ArteHud.icono("ulti") if ArteHud.disponible() else null
		if icono_ulti:
			ArteHud.dibujar_icono(self, icono_ulti, c + Vector2(0, -6), r * 0.95,
					Color.WHITE if llena else Color(0.8, 0.8, 0.85, 0.8))
		var rayo := PackedVector2Array([c + Vector2(4, -26), c + Vector2(-10, -2), c + Vector2(0, -2),
				c + Vector2(-5, 16), c + Vector2(11, -8), c + Vector2(1, -8)])
		var sombra := PackedVector2Array()
		for q in rayo:
			sombra.append(q + Vector2(0, 2))
		if icono_ulti == null:
			draw_colored_polygon(sombra, Paleta.TINTA)
			draw_colored_polygon(rayo, Color.WHITE if llena else Paleta.NUBE)
		var f := hud.fuente_negrita
		var cad := "ULTI" if llena else "%d%%" % int(carga * 100.0)
		var w := f.get_string_size(cad, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var pos := c + Vector2(-w / 2.0, 36)
		for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_string(f, pos + d, cad, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Paleta.TINTA)
		draw_string(f, pos, cad, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)

	## Icono del especial de cada personaje: lluvia (Brasa), ráfaga (Cirro), muro (Raíz).
	func _dibujar_icono_especial(c: Vector2) -> void:
		var claro := Paleta.ORO_ATARDECER if not activo else Paleta.CREMA_SOL
		var pintado := ArteHud.icono(str(ICONOS_ESPECIAL.get(id_personaje, "lluvia"))) if ArteHud.disponible() else null
		if pintado:
			ArteHud.dibujar_icono(self, pintado, c + Vector2(0, -10), size.x * 0.52,
					Color(1, 1, 1, 0.55) if deshabilitado else Color.WHITE)
		match "" if pintado else id_personaje:
			"":
				pass
			"cirro":
				draw_arc(c + Vector2(0, -8), 20.0, PI * 0.1, PI * 1.6, 20, Paleta.TINTA, 9.0, true)
				draw_arc(c + Vector2(0, -8), 20.0, PI * 0.1, PI * 1.6, 20, Color.WHITE, 5.0, true)
				draw_arc(c + Vector2(2, -8), 9.0, PI * 0.6, PI * 2.0, 14, Paleta.TINTA, 7.0, true)
				draw_arc(c + Vector2(2, -8), 9.0, PI * 0.6, PI * 2.0, 14, Paleta.CIELO_CLARO, 3.5, true)
			"raiz":
				var muro := Rect2(c + Vector2(-20, -28), Vector2(40, 36))
				draw_rect(muro.grow(3), Paleta.TINTA)
				draw_rect(muro, DibujoPersonajes.COLOR_CORTEZA.lightened(0.15))
				for k in 3:
					draw_line(c + Vector2(-20, -18 + k * 10), c + Vector2(20, -18 + k * 10), Paleta.TINTA, 2.0)
				draw_circle(c + Vector2(-10, -30), 6.0, Paleta.MUSGO)
				draw_circle(c + Vector2(8, -31), 7.0, Paleta.MUSGO)
			"lumen":
				# Destello: estrella con rayos.
				for k in 8:
					var a := TAU * k / 8.0
					draw_line(c + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 12.0,
							c + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 22.0, Paleta.TINTA, 4.0)
				draw_circle(c + Vector2(0, -8), 12.0, Paleta.TINTA)
				draw_circle(c + Vector2(0, -8), 9.0, DibujoPersonajes.COLOR_LUZ_LUMEN)
				draw_circle(c + Vector2(0, -8), 4.0, Color.WHITE)
			"coral":
				# Racimo: una vaina arriba y cinco esporas en abanico.
				draw_circle(c + Vector2(0, -22), 8.0, Paleta.TINTA)
				draw_circle(c + Vector2(0, -22), 6.0, DibujoPersonajes.COLOR_CORAL)
				for k in 5:
					var p := c + Vector2((k - 2) * 10.0, -2.0 + absf(k - 2) * 3.0)
					draw_circle(p, 5.5, Paleta.TINTA)
					draw_circle(p, 3.8, DibujoPersonajes.COLOR_CORAL_CLARO)
			_:
				for k in 3:
					var p := c + Vector2((k - 1) * 20.0, -10.0 + absf(k - 1) * 8.0)
					draw_circle(p, 10.0, Paleta.TINTA)
					draw_circle(p, 7.5, claro)
		var etiqueta: String = ({"brasa": "x3", "coral": "x5"}.get(id_personaje, "★")) if enfriamiento == 0 else "%d" % enfriamiento
		var f := hud.fuente_negrita
		if enfriamiento > 0:
			# Recargando: velo oscuro y el número de turnos en grande.
			draw_circle(c, size.x / 2.0 - 8.0, Color(Estilo.FONDO, 0.55))
			Estilo.texto(self, f, c + Vector2(-30, 14), etiqueta, 38, Estilo.TEXTO, 60, HORIZONTAL_ALIGNMENT_CENTER, 6)
			return
		Estilo.texto(self, f, c + Vector2(-30, 34), etiqueta, 22, Estilo.TEXTO, 60, HORIZONTAL_ALIGNMENT_CENTER, 6)

	## Iconos de los ítems, dibujados a mano. `e` es la escala (1 = botón de 78 px).
	static func dibujar_icono_item(ci: CanvasItem, item: String, c: Vector2, e: float) -> void:
		var pintado := ArteHud.icono(item) if ArteHud.disponible() else null
		if pintado:
			ArteHud.dibujar_icono(ci, pintado, c, 50.0 * e)
			return
		match item:
			"curacion":
				# Cruz con brillo.
				ci.draw_rect(Rect2(c + Vector2(-8, -20) * e, Vector2(16, 40) * e).grow(3 * e), Paleta.TINTA)
				ci.draw_rect(Rect2(c + Vector2(-20, -8) * e, Vector2(40, 16) * e).grow(3 * e), Paleta.TINTA)
				ci.draw_rect(Rect2(c + Vector2(-8, -20) * e, Vector2(16, 40) * e), Paleta.MUSGO)
				ci.draw_rect(Rect2(c + Vector2(-20, -8) * e, Vector2(40, 16) * e), Paleta.MUSGO)
				ci.draw_rect(Rect2(c + Vector2(-5, -17) * e, Vector2(5, 14) * e), Color(Color.WHITE, 0.5))
			"doble":
				# Dos proyectiles uno tras otro.
				for k in 2:
					var p := c + Vector2(-10 + k * 16, 6 - k * 12) * e
					ci.draw_circle(p, 11 * e, Paleta.TINTA)
					ci.draw_circle(p, 8 * e, Paleta.MAGMA)
					ci.draw_circle(p + Vector2(-3, -3) * e, 3 * e, Paleta.ORO_ATARDECER)
			"escudo":
				var forma := PackedVector2Array([c + Vector2(0, -22) * e, c + Vector2(18, -14) * e,
						c + Vector2(15, 6) * e, c + Vector2(0, 22) * e, c + Vector2(-15, 6) * e, c + Vector2(-18, -14) * e])
				var borde := PackedVector2Array()
				for p in forma:
					borde.append(c + (p - c) * 1.22)
				ci.draw_colored_polygon(borde, Paleta.TINTA)
				ci.draw_colored_polygon(forma, Paleta.AZUL_EQUIPO)
				ci.draw_line(c + Vector2(0, -16) * e, c + Vector2(0, 16) * e, Color(Color.WHITE, 0.6), 3 * e)
