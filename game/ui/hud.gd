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
## Cosméticos de cada jugador (v0.7.5): marco, emblema y título en su tarjeta.
var cosmeticos: Array = [{}, {}]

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
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.add_theme_color_override("font_outline_color", Paleta.TINTA)
	_banner.modulate.a = 0.0
	add_child(_banner)
	# Ítems: columna a la izquierda, a media altura.
	# Una ranura por potenciador elegido; el icono depende del jugador del turno.
	for i in Partida.POTENCIADORES_A_ELEGIR:
		var b := _boton("", Vector2(78, 78), Control.PRESET_CENTER_LEFT, Vector2(22, -150 + i * 90))
		b.redondo = true
		b.icono_item = Partida.ITEMS_POR_DEFECTO[i]
		b.presionado.connect(func() -> void: item_pedido.emit(b.icono_item))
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
	_texto_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_texto_fin)
	_texto_xp = _etiqueta("", 22, PixelUI.LACRE)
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
	_velo_fin.color = Color(PixelUI.TINTA, 0.55)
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
	for h: Dictionary in res.get("retos", []):
		cad += "\n" + Textos.t("RETO_HECHO", [str(h["texto"]), int(h["xp"])])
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
	for i in _botones_item.size():
		var b := _botones_item[i]
		b.visible = i < j.potenciadores.size()
		if b.visible:
			b.icono_item = j.potenciadores[i]
		var quedan: int = int(j.items.get(b.icono_item, 0))
		b.cantidad = quedan
		b.deshabilitado = not puede or j.item_usado or quedan <= 0
		b.ignorar = bloqueado
		b.activo = (b.icono_item == "doble" and j.doble_pendiente) or (b.icono_item == "escudo" and j.escudo > 0) \
				or (b.icono_item == "salto" and j.salto_pendiente) or (b.icono_item == "espejo" and j.espejo) \
				or (b.icono_item == "vampiro" and j.vampiro_pendiente)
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
	# v0.7.3: placa de madera con la cara del color del botón.
	var cara := Estilo.cara_de(fondo)
	var claro := cara in ["crema", "oro"]
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, PixelUI.TINTA if claro else PixelUI.PERGAMINO_CLARO)
	if not claro:
		b.add_theme_color_override("font_outline_color", PixelUI.TINTA)
		b.add_theme_constant_override("outline_size", 6)
	b.add_theme_stylebox_override("normal", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("hover", PixelUI.caja_placa(cara))
	b.add_theme_stylebox_override("pressed", PixelUI.caja_placa(cara, true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## Caja de la interfaz: marco pintado de latón y madera si está el arte (v0.6.0),
## o crema redondeada con contorno de tinta si no. Las cajas muy pequeñas (radio
## menor de 20) siguen siendo planas: el marco no cabe.
static func _estilo_caja(color: Color, radio: int) -> StyleBox:
	# v0.7.3: todo es píxel. Las cajas claras son pergamino con marco de madera; las
	# de color, una placa de la cara más parecida (ver Estilo.cara_de).
	if color.get_luminance() > 0.7:
		return Estilo.estilo_panel(radio, Estilo.FILO, Estilo.FONDO, 0.92, 24)
	return PixelUI.caja_placa(Estilo.cara_de(color), false, 14)


## Caja redondeada de las piezas del HUD (crema con contorno de tinta).
static func dibujar_caja(c: CanvasItem, rect: Rect2, radio: float, color: Color = Paleta.CREMA_SOL) -> void:
	if color.get_luminance() > 0.7:
		Estilo.panel(c, rect, radio)
		return
	var estilo := _estilo_caja(color, int(radio))
	estilo.draw(c.get_canvas_item(), rect)


# --- Piezas del HUD ---------------------------------------------------------------
# v0.7.3: todo en píxel-art de pergamino (PixelUI). Nada de degradados ni brillos
# suaves: marcos de madera, papel, tinta y medallones con tachas de latón.

## Placa de jugador: medallón con el campeón (cara del color del equipo), nombre, vida
## con número y, finas debajo, combustible y carga de la ulti. La del jugador 2 va en
## espejo. La del turno tiene las cantoneras del color del equipo y una flecha encima.
class TarjetaJugador extends Control:
	var hud: Hud
	var jugador: JugadorSim
	var derecha := false

	func _draw() -> void:
		var activo := hud.partida.activo == jugador.id and hud.partida.fase != Partida.Fase.FIN
		var equipo := Paleta.equipo(jugador.equipo)
		var t := Time.get_ticks_msec() / 1000.0
		var f := hud.fuente_negrita
		var placa := Rect2(Vector2(57, 6), Vector2(size.x - 60, size.y - 12)) if not derecha \
				else Rect2(Vector2(3, 6), Vector2(size.x - 60, size.y - 12))
		Estilo.panel(self, placa, 0, equipo if activo else PixelUI.LATON)
		# Medallón del retrato, montado sobre el borde de la placa.
		var c := Vector2(51, size.y / 2.0) if not derecha else Vector2(size.x - 51, size.y / 2.0)
		var cos: Dictionary = hud.cosmeticos[jugador.id] if jugador.id < hud.cosmeticos.size() else {}
		# Marco cosmético: anillo de píxeles del metal alrededor del medallón.
		var marco := Cosmeticos.colores("marco", str(cos.get("marco", "")))
		if not marco.is_empty():
			PixelUI.aro(self, c, 54, 45, 1.0, marco[0], marco[0])
		PixelUI.redondo(self, c, 96, "azul" if jugador.equipo == 0 else "rojo")
		var id := str(jugador.personaje.get("id", "brasa"))
		var e2 := DibujoPersonajes.escala_para(id, 58.0)
		DibujoPersonajes.transformar(self, c + Vector2(0, 26), 0.0, Vector2(e2 * (-1.0 if derecha else 1.0), e2))
		DibujoPersonajes.dibujar(self, id, t, 35.0, 0.0)
		draw_set_transform(Vector2.ZERO)
		# Emblema cosmético: insignia pequeña en la esquina de arriba del medallón.
		var emblema := str(cos.get("emblema", ""))
		if emblema != "":
			var q := c + Vector2(-36 if not derecha else 36, -34)
			PixelUI.redondo(self, q, 42, str(Cosmeticos.objeto("emblema", emblema).get("cara", "crema")))
			PixelUI.icono(self, "sello", q)
		# Título cosmético: debajo de la placa, en latón con contorno de tinta.
		var titulo := str(cos.get("titulo", ""))
		if titulo != "":
			PixelUI.texto(self, hud.fuente, Vector2(placa.position.x + 40, placa.end.y + 20), Cosmeticos.nombre("titulo", titulo),
					15, PixelUI.LATON_CLARO, placa.size.x - 60,
					HORIZONTAL_ALIGNMENT_LEFT if not derecha else HORIZONTAL_ALIGNMENT_RIGHT, 4)
		# Flecha de turno que bota encima del medallón.
		if activo:
			var y := -4.0 + roundf(absf(sin(t * 4.0)) * 2.0) * PixelUI.P
			PixelUI.icono_girado(self, "izquierda", c + Vector2(0, y + 62), PI / 2.0)
		# Textos y barras.
		var x0 := placa.position.x + (48.0 if not derecha else 18.0)
		var ancho := placa.size.x - 69.0
		var alin := HORIZONTAL_ALIGNMENT_LEFT if not derecha else HORIZONTAL_ALIGNMENT_RIGHT
		var nombre := "%s · %s" % [hud.nombres[jugador.id], jugador.personaje["nombre"]]
		PixelUI.texto(self, f, Vector2(x0, placa.position.y + 34), nombre, 18, PixelUI.TINTA, ancho, alin)
		var k_vida := float(jugador.vida) / float(jugador.vida_max)
		var color_vida := Color("#6EAA40") if k_vida > 0.5 else (Color("#E8B24C") if k_vida > 0.25 else Color("#C8343A"))
		var barra := Rect2(Vector2(x0, placa.position.y + 41), Vector2(snappedf(ancho, 3), 18))
		PixelUI.barra(self, barra, k_vida, color_vida)
		PixelUI.texto(self, f, barra.position + Vector2(6, 15), str(jugador.vida), 15, PixelUI.PERGAMINO_CLARO,
				barra.size.x - 12, HORIZONTAL_ALIGNMENT_RIGHT if not derecha else HORIZONTAL_ALIGNMENT_LEFT, 4)
		var mitad := snappedf((ancho - 6.0) / 2.0, 3)
		var k_comb := float(jugador.combustible) / float(jugador.combustible_max)
		var y_finas := placa.position.y + 62
		PixelUI.barra(self, Rect2(x0, y_finas, mitad, 9), k_comb, Color("#E8B24C"))
		var k_ulti := float(jugador.carga_ulti) / float(hud.partida.reglas["ulti_carga_max"])
		var llena := k_ulti >= 1.0
		var parpadeo := int(t * 4.0) % 2 == 0
		PixelUI.barra(self, Rect2(x0 + mitad + 6, y_finas, mitad, 9), k_ulti,
				BotonHud.COLOR_ULTI.lightened(0.35) if llena and parpadeo else BotonHud.COLOR_ULTI)
		# Estados activos: escudo y doble disparo, en la esquina de la placa.
		var x := placa.end.x - 24.0 if not derecha else placa.position.x + 24.0
		var paso := -36.0 if not derecha else 36.0
		if jugador.escudo > 0:
			PixelUI.icono(self, "escudo", Vector2(x, placa.position.y + 2))
			x += paso
		for estado in [["doble", jugador.doble_pendiente], ["espejo", jugador.espejo],
				["salto", jugador.salto_pendiente], ["vampiro", jugador.vampiro_pendiente]]:
			if estado[1]:
				PixelUI.icono(self, estado[0], Vector2(x, placa.position.y + 2))
				x += paso


## Turno y segundos restantes en un aro de píxeles que se vacía.
class Temporizador extends Control:
	var hud: Hud

	func _draw() -> void:
		var p := hud.partida
		var f := hud.fuente_negrita
		var tps: int = int(p.reglas["ticks_por_segundo"])
		var total: float = float(int(p.reglas["segundos_por_turno"]) * tps)
		var k := float(p.ticks_restantes) / total if p.fase == Partida.Fase.APUNTAR else 0.0
		Estilo.panel(self, Rect2(Vector2.ZERO, size))
		PixelUI.texto(self, hud.fuente, Vector2(18, 32), Textos.t("TURNO").to_upper(), 14, Estilo.TEXTO_SUAVE)
		PixelUI.texto(self, f, Vector2(18, 75), str(p.turno), 36, PixelUI.TINTA)
		var c := Vector2(size.x - 46, size.y / 2.0)
		var urgente := p.fase == Partida.Fase.APUNTAR and p.segundos_restantes() <= 5
		var color := Color("#C8343A") if urgente else Color("#6EAA40")
		if urgente and int(Time.get_ticks_msec() / 250) % 2 == 0:
			color = Color("#E8B24C")
		PixelUI.aro(self, c, 30, 20, k, color, PixelUI.PERGAMINO_SOMBRA)
		var seg := str(p.segundos_restantes()) if p.fase == Partida.Fase.APUNTAR else "-"
		PixelUI.texto(self, f, c + Vector2(-30, 8), seg, 20, PixelUI.TINTA, 60, HORIZONTAL_ALIGNMENT_CENTER)


## Viento: flecha de píxel que apunta hacia donde sopla (más larga y roja cuanto más
## fuerte) y la fuerza en grande.
class IndicadorViento extends Control:
	var hud: Hud

	func _draw() -> void:
		var v := hud.partida.viento
		var f := hud.fuente_negrita
		var t := Time.get_ticks_msec() / 1000.0
		Estilo.panel(self, Rect2(Vector2.ZERO, size))
		PixelUI.texto(self, hud.fuente, Vector2(18, 32), Textos.t("VIENTO").to_upper(), 14, Estilo.TEXTO_SUAVE)
		var c := Vector2(66, 60)
		var fuerza := clampf(absf(v) / 10.0, 0.0, 1.0)
		if v == 0:
			PixelUI.texto(self, f, c + Vector2(-30, 10), "-", 30, Estilo.TEXTO_SUAVE, 60, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			# La flecha se mece un píxel en el sentido del viento.
			var vaiven := roundf(sin(t * (3.0 + fuerza * 5.0))) * PixelUI.P * signf(v)
			var tinte := Color("#FFFFFF").lerp(Color("#FFB08A"), fuerza)
			PixelUI.icono(self, "izquierda", c + Vector2(vaiven, 0), 1, tinte, Vector2(-signf(v), 1))
			# Rayitas de viento detrás de la flecha.
			for k in mini(3, 1 + int(fuerza * 3.0)):
				var x := c.x - signf(v) * (30.0 + k * 9.0)
				draw_rect(Rect2(Vector2(x, c.y - 9 + k * 9).round(), Vector2(6, 3)), Estilo.TEXTO_SUAVE)
		PixelUI.texto(self, f, Vector2(size.x - 64, 76), str(absi(v)), 36, PixelUI.TINTA, 50, HORIZONTAL_ALIGNMENT_CENTER)


## Barra de potencia: pista de madera, relleno en columnas de píxel de amarillo a
## rojo, marcas cada 10, el tiro anterior como una flecha de lacre y el número.
class BarraPotencia extends Control:
	var hud: Hud

	func _draw() -> void:
		var j := hud.partida.jugador_activo()
		var f := hud.fuente_negrita
		Estilo.panel(self, Rect2(Vector2.ZERO, size))
		var pista := Rect2(Vector2(18, 30), Vector2(snappedf(size.x - 114, 3), 33))
		PixelUI.dibujar(self, "barra_gruesa", pista)
		var dentro := pista.grow(-9)
		var cargando := hud.potencia_cargando
		if cargando >= 0:
			var columnas := int(dentro.size.x / PixelUI.P)
			var llenas := int(round(columnas * cargando / 100.0))
			for i in llenas:
				var k := float(i) / columnas
				var col := Color("#F6D35B").lerp(Color("#E8862E"), minf(k * 1.6, 1.0)).lerp(Color("#C8343A"), maxf(0.0, k - 0.6) * 2.5)
				var x := dentro.position.x + i * PixelUI.P
				draw_rect(Rect2(Vector2(x, dentro.position.y), Vector2(PixelUI.P, dentro.size.y)), col)
				draw_rect(Rect2(Vector2(x, dentro.position.y), Vector2(PixelUI.P, PixelUI.P)), col.lightened(0.35))
				draw_rect(Rect2(Vector2(x, dentro.end.y - PixelUI.P), Vector2(PixelUI.P, PixelUI.P)), col.darkened(0.3))
		# Marcas cada 10 (más largas en el 50).
		for k in range(1, 10):
			var x := snappedf(dentro.position.x + dentro.size.x * k / 10.0, 3)
			var largo := 9.0 if k == 5 else 6.0
			draw_rect(Rect2(Vector2(x, dentro.end.y - largo), Vector2(3, largo)), Color(PixelUI.TINTA, 0.55))
		PixelUI.texto(self, hud.fuente, Vector2(20, 26), Textos.t("POTENCIA").to_upper(), 14, Estilo.TEXTO_SUAVE)
		# Tiro anterior: flecha de lacre encima de la pista.
		if j.ultima_potencia >= 0:
			var x := snappedf(dentro.position.x + dentro.size.x * j.ultima_potencia / 100.0, 3)
			for fila in 3:
				draw_rect(Rect2(Vector2(x - fila * 3 - 1, pista.position.y - 3 - fila * 3), Vector2(3 + fila * 6, 3)), PixelUI.LACRE)
			draw_rect(Rect2(Vector2(x - 1, dentro.position.y), Vector2(3, dentro.size.y)), Color(PixelUI.LACRE, 0.85))
			var ant := Textos.t("ANT")
			var w_ant := hud.fuente.get_string_size(ant, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			PixelUI.texto(self, hud.fuente, Vector2(clampf(x + 12, dentro.position.x + 90, pista.end.x - w_ant), 26), ant, 14, PixelUI.LACRE)
		# Número grande a la derecha.
		var valor := str(cargando) if cargando >= 0 else (str(j.ultima_potencia) if j.ultima_potencia >= 0 else "-")
		PixelUI.texto(self, f, Vector2(size.x - 94, size.y - 22), valor, 34,
				PixelUI.TINTA if cargando >= 0 else Estilo.TEXTO_SUAVE, 80, HORIZONTAL_ALIGNMENT_CENTER)


## Dial del ángulo: medio reloj de pergamino con la aguja de píxel y el número.
class DialAngulo extends Control:
	var hud: Hud

	func _draw() -> void:
		var j := hud.partida.jugador_activo()
		var f := hud.fuente_negrita
		var tex := PixelUI.textura("dial")
		if tex:
			draw_texture(tex, ((size - tex.get_size()) / 2.0).round())
		var base := Vector2(size.x / 2.0, (size.y + (tex.get_size().y if tex else 0.0)) / 2.0 - 9)
		var r := 36.0
		var ang := deg_to_rad(float(j.angulo))
		var dir := Vector2(cos(ang), -sin(ang))
		if j.mirando < 0:
			dir.x = -dir.x
		PixelUI.linea(self, base, base + dir * r, PixelUI.LACRE)
		draw_rect(Rect2((base - Vector2(4.5, 4.5)).round(), Vector2(9, 9)), PixelUI.TINTA)
		PixelUI.texto(self, f, Vector2(0, base.y - 12), "%d°" % j.angulo, 17, PixelUI.TINTA, size.x,
				HORIZONTAL_ALIGNMENT_CENTER)


## Botón del HUD dibujado con piezas de píxel, con señales de pulsar y soltar (para
## mantener pulsado).
class BotonHud extends Control:
	signal presionado
	signal soltado

	## Color de la ulti (violeta eléctrico, distinto del rojo del especial).
	const COLOR_ULTI := Color("8a5cf0")
	## Botones de texto que se dibujan con un icono: [icono, giro].
	const ICONOS_TEXTO := {"◀": ["izquierda", 0.0], "▶": ["izquierda", PI],
			"▲": ["izquierda", PI / 2.0], "▼": ["izquierda", -PI / 2.0], "Ⅱ": ["pausa", 0.0]}
	## Icono del especial de cada campeón.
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
	## Botón de ulti: dibuja la carga (0..1) como un aro alrededor.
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

	## Cara del botón según su estado.
	func _cara() -> String:
		if activo:
			return "oro"
		if deshabilitado:
			return "apagado"
		if es_ulti:
			return "violeta" if carga >= 1.0 else "crema"
		return Estilo.cara_de(color)

	func _draw() -> void:
		var hundido := 3.0 if _pulsado else 0.0
		var c := size / 2.0 + Vector2(0, hundido)
		var gris := Color(1, 1, 1, 0.45) if deshabilitado and not activo else Color.WHITE
		if redondo:
			if es_ulti and carga >= 1.0 and not deshabilitado:
				# Ulti llena: aro de lacre que parpadea por fuera.
				if int(Time.get_ticks_msec() / 300) % 2 == 0:
					PixelUI.aro(self, size / 2.0, size.x / 2.0 + 9, size.x / 2.0 + 3, 1.0, COLOR_ULTI.lightened(0.3), COLOR_ULTI)
			PixelUI.redondo(self, c, size.x, _cara())
		else:
			PixelUI.placa(self, Rect2(Vector2.ZERO, size), _cara(), _pulsado)
			c = size / 2.0 + Vector2(0, 3 if _pulsado else -1)
		if dibujo_especial:
			_dibujar_icono_especial(c, gris)
		if es_ulti:
			_dibujar_ulti(c)
			return
		if icono_item != "":
			PixelUI.icono(self, icono_item, c + Vector2(0, -2), 1, gris)
			# Contador en un medallón pequeño abajo a la derecha.
			var cc := Vector2(size.x - 12, size.y - 12)
			PixelUI.redondo(self, cc, 42, "rojo" if cantidad > 0 else "apagado")
			PixelUI.texto(self, hud.fuente_negrita, cc + Vector2(-20, 7), str(cantidad), 17,
					PixelUI.PERGAMINO_CLARO, 40, HORIZONTAL_ALIGNMENT_CENTER, 4)
			return
		if texto in ICONOS_TEXTO:
			var datos: Array = ICONOS_TEXTO[texto]
			PixelUI.icono_girado(self, datos[0], c, datos[1], 1, gris)
			return
		if texto != "":
			var f := hud.fuente_negrita
			var claro := Estilo.cara_de(color) not in ["crema", "apagado", "oro"] or activo
			PixelUI.texto(self, f, c + Vector2(-size.x / 2.0, tam_texto * 0.36), texto, tam_texto,
					PixelUI.PERGAMINO_CLARO if claro else PixelUI.TINTA, size.x, HORIZONTAL_ALIGNMENT_CENTER, 6 if claro else 0)

	## Botón de ulti: aro de carga de píxeles, rayo y porcentaje (o "ULTI" si está llena).
	func _dibujar_ulti(c: Vector2) -> void:
		var llena := carga >= 1.0
		var r := size.x / 2.0 - 15.0
		if not llena:
			PixelUI.aro(self, c, r, r - 6, clampf(carga, 0.0, 1.0), COLOR_ULTI, PixelUI.PERGAMINO_SOMBRA)
		PixelUI.icono(self, "ulti", c + Vector2(0, -6), 1, Color.WHITE if llena else Color(1, 1, 1, 0.6))
		var cad := "ULTI" if llena else "%d%%" % int(carga * 100.0)
		PixelUI.texto(self, hud.fuente_negrita, c + Vector2(-40, 26), cad, 15,
				PixelUI.PERGAMINO_CLARO if llena else PixelUI.TINTA, 80, HORIZONTAL_ALIGNMENT_CENTER, 4 if llena else 0)

	## Icono del especial de cada campeón y, debajo, cuántos proyectiles o los turnos
	## que faltan para poder usarlo.
	func _dibujar_icono_especial(c: Vector2, modular: Color) -> void:
		PixelUI.icono(self, str(ICONOS_ESPECIAL.get(id_personaje, "lluvia")), c + Vector2(0, -8), 1, modular)
		var etiqueta: String = ({"brasa": "x3", "coral": "x5"}.get(id_personaje, "")) if enfriamiento == 0 else "%d" % enfriamiento
		var f := hud.fuente_negrita
		if enfriamiento > 0:
			# Recargando: el número de turnos en grande encima.
			PixelUI.texto(self, f, c + Vector2(-30, 14), etiqueta, 36, PixelUI.PERGAMINO_CLARO, 60, HORIZONTAL_ALIGNMENT_CENTER, 6)
			return
		if etiqueta != "":
			PixelUI.texto(self, f, c + Vector2(-30, 30), etiqueta, 17, PixelUI.TINTA, 60, HORIZONTAL_ALIGNMENT_CENTER)

	## Iconos de los ítems (para el tutorial y otras pantallas). `e` es la escala: se
	## redondea a 1 o 2 para no deformar el píxel.
	static func dibujar_icono_item(ci: CanvasItem, item: String, c: Vector2, e: float) -> void:
		PixelUI.icono(ci, item, c, 2 if e >= 1.5 else 1)
