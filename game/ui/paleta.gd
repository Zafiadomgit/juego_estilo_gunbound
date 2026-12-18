class_name Paleta
## Colores de la guía de estilo (docs/guia-estilo.md). Usar siempre estos nombres
## en lugar de escribir colores sueltos en el código.

const CIELO_DIA := Color("#5EA3B9")
const CIELO_CLARO := Color("#9FCAD3")
const NUBE := Color("#E2E2DA")
const CREMA_SOL := Color("#F3E4CB")
const ROCA := Color("#675951")
const ROCA_SOMBRA := Color("#383C3A")
const MUSGO_GRIS := Color("#8E9B8A")
const MUSGO := Color("#7FB04A")
const MAGMA := Color("#FF7A1A")
const CORAL := Color("#E8705A")
const ORO_ATARDECER := Color("#F5C79A")
const AZUL_EQUIPO := Color("#3D8BFF")

## Tinta oscura para textos y contornos (roca-sombra un poco más profunda).
const TINTA := Color("#2B2F2E")

## Color de cada equipo: 0 = azul (círculo), 1 = coral (rombo).
static func equipo(e: int) -> Color:
	return AZUL_EQUIPO if e == 0 else CORAL
