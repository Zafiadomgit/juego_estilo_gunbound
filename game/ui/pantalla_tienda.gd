class_name PantallaTienda
extends Control
## Tienda de chispas (v0.7.5): las chispas del pase se gastan en cosméticos que se
## ven en partida. Pestañas por categoría y una cuadrícula de cartas en píxel.
## Tocar una carta: si es tuya, se equipa; si se vende, la primera vez pide
## confirmación ("¿Comprar? 250") y la segunda la compra.

signal comprado

const CARTA := Vector2(266, 196)
const COLUMNAS := 4
const SEPARACION := Vector2(24, 22)

var fuente: Font
var categoria: String = "rastro"
## Carta pendiente de confirmar la compra ("" = ninguna).
var _a_confirmar: String = ""
var _aviso: String = ""
var _aviso_t: float = 0.0
var _t: float = 0.0
var _pestanas: Pestanas
var _scroll: ScrollContainer
var _rejilla: Rejilla
var _aviso_capa: Aviso


func _ready() -> void:
	Cosmeticos.cargar()
	PaseBatalla.cargar()
	_pestanas = Pestanas.new()
	_pestanas.tienda = self
	_pestanas.position = Vector2(40, 0)
	_pestanas.size = Vector2(1200, 70)
	add_child(_pestanas)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 84)
	_scroll.size = Vector2(1280, size.y - 84)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_rejilla = Rejilla.new()
	_rejilla.tienda = self
	_scroll.add_child(_rejilla)
	_aviso_capa = Aviso.new()
	_aviso_capa.tienda = self
	_aviso_capa.position = Vector2(0, size.y - 70)
	_aviso_capa.size = Vector2(1280, 60)
	_aviso_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aviso_capa)
	_rehacer()


func cambiar_categoria(cat: String) -> void:
	categoria = cat
	_a_confirmar = ""
	_scroll.scroll_vertical = 0
	_rehacer()


func _rehacer() -> void:
	var n := Cosmeticos.catalogo(categoria).size()
	var filas := int(ceil(n / float(COLUMNAS)))
	_rejilla.custom_minimum_size = Vector2(1280, filas * (CARTA.y + SEPARACION.y) + 20)


func _process(delta: float) -> void:
	_t += delta
	_aviso_t = maxf(0.0, _aviso_t - delta)
	_pestanas.queue_redraw()
	_rejilla.queue_redraw()
	_aviso_capa.queue_redraw()


func carta(i: int) -> Rect2:
	var ancho := COLUMNAS * CARTA.x + (COLUMNAS - 1) * SEPARACION.x
	var x0 := (1280.0 - ancho) / 2.0
	return Rect2(Vector2(x0 + (i % COLUMNAS) * (CARTA.x + SEPARACION.x), 10 + (i / COLUMNAS) * (CARTA.y + SEPARACION.y)), CARTA)


func tocar(i: int) -> void:
	var o: Dictionary = Cosmeticos.catalogo(categoria)[i]
	var id := str(o["id"])
	var clave := categoria + ":" + id
	if Cosmeticos.tiene(categoria, id):
		Cosmeticos.equipar(categoria, id)
		_a_confirmar = ""
		comprado.emit()
		return
	if Cosmeticos.del_pase(categoria, id):
		_avisar(Textos.t("DEL_PASE", [Cosmeticos.nivel_pase(categoria, id)]))
		return
	var precio := Cosmeticos.precio(categoria, id)
	if PaseBatalla.chispas < precio:
		_avisar(Textos.t("FALTAN_CHISPAS", [precio - PaseBatalla.chispas]))
		_a_confirmar = ""
		return
	if _a_confirmar != clave:
		_a_confirmar = clave
		return
	if Cosmeticos.comprar(categoria, id):
		_a_confirmar = ""
		_avisar(Textos.t("COMPRADO"))
		comprado.emit()


func _avisar(texto: String) -> void:
	_aviso = texto
	_aviso_t = 2.0


## Pestañas de categoría y el saldo de chispas.
class Pestanas extends Control:
	var tienda: PantallaTienda

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _rect(i: int) -> Rect2:
		return Rect2(Vector2(i * 172, 6), Vector2(162, 58))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			for i in Cosmeticos.CATEGORIAS.size():
				if _rect(i).has_point(e.position):
					tienda.cambiar_categoria(Cosmeticos.CATEGORIAS[i])

	func _draw() -> void:
		var f := tienda.fuente
		for i in Cosmeticos.CATEGORIAS.size():
			var cat := Cosmeticos.CATEGORIAS[i]
			var activa := cat == tienda.categoria
			var r := _rect(i)
			PixelUI.placa(self, r, "rojo" if activa else "crema", activa)
			PixelUI.texto(self, f, Vector2(r.position.x, r.position.y + 37 + (3 if activa else 0)), Textos.t("CAT_" + cat), 19,
					PixelUI.PERGAMINO_CLARO if activa else PixelUI.TINTA, r.size.x, HORIZONTAL_ALIGNMENT_CENTER,
					4 if activa else 0)
		# Saldo.
		var saldo := Rect2(Vector2(size.x - 300, 0), Vector2(300, 70))
		Estilo.panel(self, saldo)
		PixelUI.icono(self, "chispa", saldo.position + Vector2(42, 35))
		PixelUI.texto(self, f, saldo.position + Vector2(70, 46), Textos.t("CHISPAS_N", [PaseBatalla.chispas]), 26,
				PixelUI.TINTA)


## Cuadrícula de cartas de la categoría elegida.
class Rejilla extends Control:
	var tienda: PantallaTienda

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			for i in Cosmeticos.catalogo(tienda.categoria).size():
				if tienda.carta(i).has_point(e.position):
					tienda.tocar(i)

	func _draw() -> void:
		var f := tienda.fuente
		var cat := tienda.categoria
		var lista := Cosmeticos.catalogo(cat)
		var puesto := Cosmeticos.equipado(cat)
		for i in lista.size():
			var o: Dictionary = lista[i]
			var id := str(o["id"])
			var r := tienda.carta(i)
			var tiene := Cosmeticos.tiene(cat, id)
			var equipado := tiene and id == puesto
			Estilo.panel(self, r, 0, Color("#6EAA40") if equipado else PixelUI.LATON)
			var dentro := r.grow(-12)
			var c := Vector2(dentro.get_center().x, dentro.position.y + 48)
			# Fondo de la muestra: más oscuro para que luzcan rastros y explosiones.
			if cat == "rastro" or cat == "explosion":
				PixelUI.dibujar(self, "ranura", Rect2(dentro.position, Vector2(dentro.size.x, 96)))
				draw_rect(Rect2(dentro.position + Vector2(9, 9), Vector2(dentro.size.x - 18, 78)), Color("#2B3A52"))
			if cat == "titulo":
				Cosmeticos.dibujar_muestra(self, cat, id, c, dentro.size.x * 0.8, tienda._t)
				PixelUI.texto(self, f, Vector2(dentro.position.x, c.y + 7), Cosmeticos.nombre(cat, id), 16, PixelUI.TINTA,
						dentro.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			elif cat == "rastro":
				Cosmeticos.dibujar_muestra(self, cat, id, c, dentro.size.x * 0.8, tienda._t)
			else:
				Cosmeticos.dibujar_muestra(self, cat, id, c, 80.0, tienda._t)
			PixelUI.texto(self, f, Vector2(dentro.position.x, dentro.position.y + 118), Cosmeticos.nombre(cat, id), 19,
					PixelUI.TINTA, dentro.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			# Placa de abajo: estado o precio.
			var placa := Rect2(Vector2(dentro.position.x + 10, dentro.end.y - 48), Vector2(dentro.size.x - 20, 48))
			var cara := "crema"
			var txt := ""
			var chispa := false
			if equipado:
				cara = "verde"
				txt = Textos.t("EQUIPADO")
			elif tiene:
				txt = Textos.t("EQUIPAR")
			elif Cosmeticos.del_pase(cat, id):
				cara = "apagado"
				txt = Textos.t("DEL_PASE", [Cosmeticos.nivel_pase(cat, id)])
			elif tienda._a_confirmar == cat + ":" + id:
				cara = "rojo"
				txt = Textos.t("COMPRAR_N", [Cosmeticos.precio(cat, id)])
			else:
				cara = "oro" if PaseBatalla.chispas >= Cosmeticos.precio(cat, id) else "apagado"
				txt = str(Cosmeticos.precio(cat, id))
				chispa = true
			PixelUI.placa(self, placa, cara)
			var claro := cara in ["verde", "rojo", "oro", "apagado"]
			var col := PixelUI.PERGAMINO_CLARO if claro else PixelUI.TINTA
			if chispa:
				PixelUI.icono(self, "chispa", placa.position + Vector2(placa.size.x / 2.0 - 30, 25))
				PixelUI.texto(self, f, Vector2(placa.position.x + placa.size.x / 2.0 - 10, placa.position.y + 33), txt, 20, col,
						-1, HORIZONTAL_ALIGNMENT_LEFT, 4)
			else:
				PixelUI.texto(self, f, Vector2(placa.position.x, placa.position.y + 32), txt, 17, col,
						placa.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4 if claro else 0)
			if not tiene and Cosmeticos.del_pase(cat, id):
				PixelUI.icono(self, "candado", Vector2(r.end.x - 26, r.position.y + 26))


## Aviso flotante abajo ("te faltan 40 chispas"…), encima de todo.
class Aviso extends Control:
	var tienda: PantallaTienda

	func _draw() -> void:
		if tienda._aviso_t <= 0.0:
			return
		var caja := Rect2(Vector2(390, 0), Vector2(500, 56))
		PixelUI.placa(self, caja, "oscuro")
		PixelUI.texto(self, tienda.fuente, Vector2(caja.position.x, caja.position.y + 36), tienda._aviso, 20,
				PixelUI.PERGAMINO_CLARO, caja.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
