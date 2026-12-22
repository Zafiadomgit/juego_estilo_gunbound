class_name Camara
extends Camera2D
## Cámara que sigue al jugador activo o al proyectil, se puede arrastrar con el dedo
## para mirar el mapa y tiembla con las explosiones.

## Punto que la cámara intenta seguir (en coordenadas del mundo).
var objetivo: Vector2 = Vector2.ZERO
## Mientras el jugador arrastra, la cámara deja de seguir el objetivo.
var siguiendo: bool = true
var _temblor: float = 0.0
## Zoom según el momento (v0.8): cerca al apuntar, abierto en vuelo, medio en el impacto.
const ZOOM_APUNTAR := 1.35
const ZOOM_VUELO := 1.0
const ZOOM_IMPACTO := 1.22
var zoom_objetivo: float = ZOOM_APUNTAR
var _rng := RandomNumberGenerator.new()


func configurar(ancho_mapa: int, alto_mapa: int) -> void:
	limit_left = -200
	limit_right = ancho_mapa + 200
	limit_top = -500
	limit_bottom = alto_mapa + 60
	zoom = Vector2(ZOOM_APUNTAR, ZOOM_APUNTAR)
	position_smoothing_enabled = true
	position_smoothing_speed = 4.0


func temblar(fuerza: float) -> void:
	_temblor = maxf(_temblor, fuerza)


## Vuelve a seguir al objetivo (al empezar un turno o disparar).
func volver_a_seguir() -> void:
	siguiendo = true


func _process(delta: float) -> void:
	if siguiendo:
		position = objetivo
	zoom = zoom.lerp(Vector2(zoom_objetivo, zoom_objetivo), minf(1.0, delta * 3.5))
	_temblor = maxf(0.0, _temblor - delta * 30.0)
	offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _temblor


## Arrastre con un dedo (o el ratón) sobre el mundo para mover la cámara.
func _unhandled_input(evento: InputEvent) -> void:
	var arrastre := Vector2.ZERO
	if evento is InputEventScreenDrag:
		arrastre = evento.relative
	elif evento is InputEventMouseMotion and (evento.button_mask & MOUSE_BUTTON_MASK_LEFT) \
			and evento.device != InputEvent.DEVICE_ID_EMULATION:
		# El ratón emulado desde el táctil se ignora (ya llegó como ScreenDrag).
		arrastre = evento.relative
	if arrastre != Vector2.ZERO:
		if siguiendo:
			# Parte desde donde se ve ahora, para que no salte.
			position = get_screen_center_position()
			siguiendo = false
		position -= arrastre / zoom
		position.x = clampf(position.x, limit_left, limit_right)
		position.y = clampf(position.y, limit_top, limit_bottom)
