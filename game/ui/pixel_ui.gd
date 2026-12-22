class_name PixelUI
## Piezas de interfaz en píxel-art "pergamino" (v0.7.3).
##
## Las texturas salen de `tools/generar_ui_pixel.py`: están dibujadas a mano píxel a
## píxel y ya ampliadas x3 (un píxel del dibujo = 3 px de pantalla). Aquí solo se
## cargan y se dibujan a su tamaño exacto, en posiciones enteras, para que el píxel se
## vea limpio. Los marcos son nine-patch: sus bordes no se deforman al estirarlos.

const RUTA := "res://assets/ui/pixel/"
## Tamaño de un píxel del dibujo en la pantalla.
const P := 3

## Colores de la paleta (los mismos que en el generador).
const TINTA := Color("#2B1D1A")
const MADERA := Color("#563C39")
const MADERA_OSCURA := Color("#3A2828")
const PERGAMINO := Color("#F3E0BE")
const PERGAMINO_CLARO := Color("#FCF3E0")
const PERGAMINO_SOMBRA := Color("#E2C9A0")
const LACRE := Color("#8E1F24")
const LATON := Color("#C49648")
const LATON_CLARO := Color("#F0CF85")
const PISTA := Color("#2A1C1C")

## Márgenes de cada marco nine-patch, en píxeles de pantalla: [izq, arriba, der, abajo].
const MARGENES := {
	"marco": [30, 30, 30, 30],
	"marco_esquinas": [30, 30, 30, 30],
	"pergamino": [18, 18, 18, 18],
	"ranura": [18, 18, 18, 18],
	"barra_fina": [6, 6, 6, 6],
	"barra_gruesa": [12, 12, 12, 12],
	"cinta": [54, 0, 54, 0],
}
## Diámetros (en píxeles del dibujo) de los medallones generados.
const DIAMETROS := [14, 21, 26, 32, 35, 50]

static var _texturas := {}
static var _cajas := {}


static func textura(nombre: String) -> Texture2D:
	if not _texturas.has(nombre):
		var ruta := RUTA + nombre + ".png"
		_texturas[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[nombre]


## StyleBox nine-patch de una pieza (para PanelContainer, Button…). `margen` es el
## relleno interior del contenido.
static func caja(nombre: String, margen: int = -1) -> StyleBoxTexture:
	var clave := "%s:%d" % [nombre, margen]
	if _cajas.has(clave):
		return _cajas[clave]
	var e := StyleBoxTexture.new()
	e.texture = textura(nombre)
	var m: Array = MARGENES.get(nombre, [24, 21, 24, 21])
	e.texture_margin_left = m[0]
	e.texture_margin_top = m[1]
	e.texture_margin_right = m[2]
	e.texture_margin_bottom = m[3]
	if margen >= 0:
		e.set_content_margin_all(margen)
	_cajas[clave] = e
	return e


## Botón de placa: `cara` es crema, rojo, verde, azul, violeta, oro, apagado u oscuro.
static func caja_placa(cara: String, pulsada: bool = false, margen: int = 14) -> StyleBoxTexture:
	return caja("placa_%s%s" % [cara, "_pulsada" if pulsada else ""], margen)


## Dibuja una pieza nine-patch en `r` (se redondea a píxeles enteros).
static func dibujar(ci: CanvasItem, nombre: String, r: Rect2, modular: Color = Color.WHITE) -> void:
	var tex := textura(nombre)
	if tex == null:
		return
	var m: Array = MARGENES.get(nombre, [24, 21, 24, 21])
	RenderingServer.canvas_item_add_nine_patch(ci.get_canvas_item(), Rect2(r.position.round(), r.size.round()),
			Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(), Vector2(m[0], m[1]), Vector2(m[2], m[3]),
			RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, modular)


## Panel de madera con papel dentro. `acento` tiñe las cantoneras de metal (latón por
## defecto; el color del equipo en la placa del jugador activo, etc.).
static func panel(ci: CanvasItem, r: Rect2, acento: Color = LATON) -> void:
	dibujar(ci, "marco", r)
	dibujar(ci, "marco_esquinas", r, acento)


static func placa(ci: CanvasItem, r: Rect2, cara: String = "crema", pulsada: bool = false) -> void:
	dibujar(ci, "placa_%s%s" % [cara, "_pulsada" if pulsada else ""], r)


## Medallón redondo centrado en `c`. Usa el diámetro generado más parecido a `diametro`
## (en píxeles de pantalla) sin reescalarlo.
static func redondo(ci: CanvasItem, c: Vector2, diametro: float, cara: String = "crema") -> void:
	var d := diametro_cercano(diametro)
	var tex := textura("redondo_%d_%s" % [d, cara])
	if tex == null:
		return
	var lado := float(d * P)
	ci.draw_texture(tex, (c - Vector2(lado, lado) / 2.0).round())


static func diametro_cercano(diametro: float) -> int:
	var mejor: int = DIAMETROS[0]
	for d in DIAMETROS:
		if absf(d * P - diametro) < absf(mejor * P - diametro):
			mejor = d
	return mejor


## Icono de píxel centrado en `c`. `escala` entera (1 = tamaño natural, 2 = doble).
static func icono(ci: CanvasItem, nombre: String, c: Vector2, escala: int = 1,
		modular: Color = Color.WHITE, volteo: Vector2 = Vector2.ONE) -> bool:
	var tex := textura("icono_" + nombre)
	if tex == null:
		return false
	var tam := tex.get_size() * escala
	if volteo == Vector2.ONE:
		ci.draw_texture_rect(tex, Rect2((c - tam / 2.0).round(), tam), false, modular)
	else:
		ci.draw_set_transform(c.round(), 0.0, volteo)
		ci.draw_texture_rect(tex, Rect2((-tam / 2.0).round(), tam), false, modular)
		ci.draw_set_transform(Vector2.ZERO)
	return true


## Icono girado 90° (para las flechas de arriba/abajo).
static func icono_girado(ci: CanvasItem, nombre: String, c: Vector2, angulo: float,
		escala: int = 1, modular: Color = Color.WHITE) -> void:
	var tex := textura("icono_" + nombre)
	if tex == null:
		return
	var tam := tex.get_size() * escala
	ci.draw_set_transform(c.round(), angulo, Vector2.ONE)
	ci.draw_texture_rect(tex, Rect2((-tam / 2.0).round(), tam), false, modular)
	ci.draw_set_transform(Vector2.ZERO)


## Barra fina: pista oscura y relleno en escalones de un píxel del dibujo, con una
## fila de luz arriba y una de sombra abajo. `k` de 0 a 1.
static func barra(ci: CanvasItem, r: Rect2, k: float, color: Color, minimo: float = 0.0,
		gruesa: bool = false) -> void:
	var rr := Rect2(r.position.round(), r.size.round())
	dibujar(ci, "barra_gruesa" if gruesa else "barra_fina", rr)
	var borde := 3 * P if gruesa else P
	var dentro := rr.grow(-borde)
	var kk := clampf(k, 0.0, 1.0)
	if kk <= 0.0 and minimo <= 0.0:
		return
	kk = maxf(kk, minimo)
	var ancho := snappedf(dentro.size.x * kk, P)
	if ancho <= 0.0:
		ancho = P
	ci.draw_rect(Rect2(dentro.position, Vector2(ancho, dentro.size.y)), color)
	if dentro.size.y >= 3 * P:
		ci.draw_rect(Rect2(dentro.position, Vector2(ancho, P)), color.lightened(0.35))
		ci.draw_rect(Rect2(dentro.position + Vector2(0, dentro.size.y - P), Vector2(ancho, P)), color.darkened(0.3))
	elif dentro.size.y >= 2 * P:
		ci.draw_rect(Rect2(dentro.position, Vector2(ancho, P)), color.lightened(0.35))


## Texto de píxel. Los colores claros llevan contorno de tinta y sombra dura (se leen
## sobre el cielo o la madera); los oscuros van limpios (sobre el papel).
static func texto(ci: CanvasItem, fuente: Font, pos: Vector2, cadena: String, tam: int,
		color: Color = TINTA, ancho: float = -1.0,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, contorno: int = 0) -> void:
	var p := pos.round()
	if color.get_luminance() > 0.55 or contorno > 0:
		var grosor := maxi(contorno, 6)
		ci.draw_string_outline(fuente, p + Vector2(0, P), cadena, alineacion, ancho, tam, grosor, TINTA)
		ci.draw_string_outline(fuente, p, cadena, alineacion, ancho, tam, grosor, TINTA)
	ci.draw_string(fuente, p, cadena, alineacion, ancho, tam, color)


## Aro de reloj en escalones de píxel: celdas de 3 px entre `r_dentro` y `r_fuera`,
## rellenas hasta la fracción `k` (desde arriba, en sentido horario).
static func aro(ci: CanvasItem, c: Vector2, r_fuera: float, r_dentro: float, k: float,
		color: Color, fondo: Color) -> void:
	var n := int(ceil(r_fuera / P))
	var cc := c.round()
	for j in range(-n, n):
		for i in range(-n, n):
			var centro := Vector2(i + 0.5, j + 0.5) * P
			var dist := centro.length()
			if dist > r_fuera or dist < r_dentro:
				continue
			var a := fposmod(atan2(centro.x, -centro.y), TAU) / TAU
			var lleno := a <= k
			var col := color if lleno else fondo
			if dist > r_fuera - P or dist < r_dentro + P:
				col = col.darkened(0.25)
			ci.draw_rect(Rect2(cc + Vector2(i, j) * P, Vector2(P, P)), col)


## Línea gruesa de píxeles (agujas de los diales).
static func linea(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, grosor: int = 1) -> void:
	var pasos := int(ceil(a.distance_to(b) / P))
	for s in pasos + 1:
		var q := a.lerp(b, float(s) / maxf(1.0, pasos))
		var celda := (q / P).floor() * P
		ci.draw_rect(Rect2(celda - Vector2(grosor - 1, grosor - 1) * P / 2.0, Vector2(P, P) * grosor), color)


## Fuente de píxel (Jersey 15, OFL): sus números no se confunden (5/S, 950/980).
## Pixelify Sans queda de reserva para los símbolos que Jersey no tenga.
static var _fuentes := {}


static func fuente(peso: int = 700) -> Font:
	if not _fuentes.has(peso):
		var v := FontVariation.new()
		v.base_font = load("res://assets/fuentes/Jersey15.woff2")
		v.fallbacks = [load("res://assets/fuentes/PixelifySans.ttf")]
		v.variation_embolden = 0.2 if peso >= 700 else 0.0
		_fuentes[peso] = v
	return _fuentes[peso]
