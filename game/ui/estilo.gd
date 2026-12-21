class_name Estilo
## Estilo de la interfaz. Desde v0.7.3 es píxel-art de pergamino y madera (PixelUI):
## marcos nine-patch dibujados a mano, placas con remaches, medallones con tachas de
## latón y texto en fuente de píxel. Las funciones mantienen la firma de v0.7.1, así
## todas las pantallas cambian de golpe.

## Papel de los paneles y texto de tinta encima.
const FONDO := PixelUI.PERGAMINO
const FONDO_ALTO := PixelUI.PERGAMINO_CLARO
## Metal de las cantoneras y acentos.
const FILO := PixelUI.LATON
const FILO_OSCURO := Color("#7A5828")
const TEXTO := PixelUI.TINTA
const TEXTO_SUAVE := Color("#7A5C48")
## Texto claro (sobre el cielo o la madera), siempre con contorno de tinta.
const TEXTO_CLARO := PixelUI.PERGAMINO_CLARO
const SOMBRA := Color(0.08, 0.05, 0.04, 0.4)
const PISTA := PixelUI.PISTA


## Panel de madera con papel. `acento` tiñe las cantoneras (equipo, selección…).
## `radio`, `alfa` y `grosor` se aceptan por compatibilidad y no se usan.
static func panel(ci: CanvasItem, r: Rect2, _radio: float = 18.0, acento: Color = FILO,
		_alfa: float = 0.88, _grosor: float = 3.0) -> void:
	PixelUI.panel(ci, r, acento)


## StyleBox equivalente (para PanelContainer y Button).
static func estilo_panel(_radio: int = 22, _acento: Color = FILO, _fondo: Color = FONDO,
		_alfa: float = 0.92, margen: int = 24) -> StyleBox:
	return PixelUI.caja("marco", maxi(margen, 18))


## Medallón redondo del HUD. La cara se elige por el color pedido.
static func boton_redondo(ci: CanvasItem, c: Vector2, radio: float, cara: Color = FONDO,
		_acento: Color = FILO, apagado: bool = false) -> void:
	PixelUI.redondo(ci, c, radio * 2.0, "apagado" if apagado else cara_de(cara))


## Placa de botón del color más parecido a `color`.
static func pastilla(ci: CanvasItem, r: Rect2, color: Color, hundido: bool = false) -> void:
	PixelUI.placa(ci, r, cara_de(color), hundido)


## Nombre de la cara de botón (crema, rojo, verde, azul, violeta, oro, oscuro) que más
## se parece a un color.
static func cara_de(color: Color) -> String:
	if color.s < 0.25:
		return "crema" if color.v > 0.6 else "oscuro"
	var h := color.h * 360.0
	if h < 25.0 or h >= 330.0:
		return "rojo"
	if h < 60.0:
		return "oro"
	if h < 170.0:
		return "verde"
	if h < 245.0:
		return "azul"
	return "violeta"


## Texto: tinta limpia sobre el papel; los colores claros llevan contorno de tinta.
static func texto(ci: CanvasItem, fuente: Font, pos: Vector2, cadena: String, tam: int,
		color: Color = TEXTO, ancho: float = -1.0,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, contorno: int = 0) -> void:
	PixelUI.texto(ci, fuente, pos, cadena, tam, color, ancho, alineacion, contorno)


## Barra con pista oscura y relleno en escalones de píxel. `k` en 0..1.
static func barra(ci: CanvasItem, r: Rect2, k: float, color: Color, minimo: float = 0.0) -> void:
	PixelUI.barra(ci, r, k, color, minimo)


## Fondo de las pantallas de menú: velo oscuro con viñeta, para que los paneles y los
## títulos destaquen sobre el cielo pintado.
class Velo extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Velo cálido y plano: el cielo pintado queda detrás y los marcos de madera
		# destacan.
		draw_rect(r, Color(0.10, 0.06, 0.05, 0.35))
