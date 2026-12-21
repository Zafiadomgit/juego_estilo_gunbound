class_name ArteHud
## Piezas pintadas de la interfaz (v0.6.0): marcos de latón y madera, botones redondos
## e iconos, sacados del kit de `docs/arte/v0.6.0/originales/` con
## `tools/procesar_arte_ia.py`.
##
## Los marcos y botones vienen en crema; para otros colores (coral, gris de
## deshabilitado, magma de activo…) se tiñe solo la parte crema y se conserva el latón
## y el trazo del pincel. Los teñidos se guardan en caché.
## Si faltan los archivos (o `activo` es falso) el HUD se dibuja como antes, por código.

const RUTA_HUD := "res://assets/ui/hud/"
const RUTA_ICONOS := "res://assets/ui/iconos/"
## Margen del marco en el panel de 9 partes (px de la textura).
const MARGEN := 20

static var activo: bool = true
static var _texturas: Dictionary = {}
static var _tenidas: Dictionary = {}
static var _estilos: Dictionary = {}


static func disponible() -> bool:
	return activo and ResourceLoader.exists(RUTA_HUD + "panel_9.png")


static func textura(ruta: String) -> Texture2D:
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[ruta]


## Icono pintado por nombre ("curacion", "ulti", "rafaga"…), o null.
static func icono(nombre: String) -> Texture2D:
	return textura(RUTA_ICONOS + nombre + ".png") if activo else null


## Textura del HUD con la parte crema teñida de `color`.
static func tenida(nombre: String, color: Color) -> Texture2D:
	var clave := nombre + color.to_html()
	if _tenidas.has(clave):
		return _tenidas[clave]
	var original := textura(RUTA_HUD + nombre + ".png")
	if original == null:
		return null
	if color.is_equal_approx(Paleta.CREMA_SOL):
		_tenidas[clave] = original
		return original
	var img := original.get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var crema := Paleta.CREMA_SOL
	var luz_crema := crema.get_luminance()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			# Cuánto se parece a la crema (tono claro y poco saturado).
			var d := Vector3(c.r - crema.r, c.g - crema.g, c.b - crema.b).length()
			var peso := 1.0 - smoothstep(0.12, 0.3, d)
			if peso <= 0.0:
				continue
			var k := c.get_luminance() / luz_crema
			var nuevo := Color(color.r * k, color.g * k, color.b * k, c.a)
			img.set_pixel(x, y, c.lerp(nuevo, peso))
	var t := ImageTexture.create_from_image(img)
	_tenidas[clave] = t
	return t


## Estilo de caja con marco pintado (9 partes), para paneles y botones de texto.
static func estilo(color: Color) -> StyleBoxTexture:
	var clave := color.to_html()
	if _estilos.has(clave):
		return _estilos[clave]
	var e := StyleBoxTexture.new()
	e.texture = tenida("panel_9", color)
	e.set_texture_margin_all(MARGEN)
	e.set_content_margin_all(MARGEN - 4)
	_estilos[clave] = e
	return e


## Botón redondo pintado: cara del color pedido con aro de latón. Los violetas
## usan el botón de ulti (con su halo) y el coral el suyo.
static func boton_redondo(ci: CanvasItem, centro: Vector2, radio: float, color: Color) -> void:
	var tex: Texture2D
	if color.is_equal_approx(Hud.BotonHud.COLOR_ULTI):
		tex = textura(RUTA_HUD + "boton_ulti.png")
	elif color.is_equal_approx(Paleta.CORAL):
		tex = textura(RUTA_HUD + "boton_coral.png")
	else:
		tex = tenida("boton", color)
	var lado := radio * 2.0 * tex.get_size().x / 170.0
	ci.draw_texture_rect(tex, Rect2(centro - Vector2(lado, lado * tex.get_size().y / tex.get_size().x) / 2.0,
			Vector2(lado, lado * tex.get_size().y / tex.get_size().x)), false)


## Dibuja un icono centrado que quepa en un cuadrado de `lado` px.
## `volteo` (±1, ±1) da la vuelta al icono (la flecha derecha es la izquierda volteada).
static func dibujar_icono(ci: CanvasItem, tex: Texture2D, centro: Vector2, lado: float,
		modulo: Color = Color.WHITE, volteo: Vector2 = Vector2.ONE) -> void:
	var t := tex.get_size()
	var tam := t * (lado / maxf(t.x, t.y))
	ci.draw_set_transform(centro, 0.0, volteo)
	ci.draw_texture_rect(tex, Rect2(-tam / 2.0, tam), false, modulo)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
