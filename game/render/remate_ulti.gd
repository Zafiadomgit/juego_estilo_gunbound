class_name RemateUlti
extends Node2D
## Remate de las ultis: al volver al combate, el final de la ulti se queda unos
## segundos sobre el rival alcanzado, para que la cinemática y la partida enlacen.
##
##   Cirro  el tornado envuelve al rival, gira y al final se lo lleva hacia arriba
##   Brasa  el meteoro cae encima y luego le quedan brasas y humo
##   Lumen  una estrella late sobre su cabeza
##   Coral  tres perlas le giran alrededor
##   Raíz   las raíces le crecen alrededor desde el suelo
##
## Solo es dibujo: no toca la simulación. Las texturas son la hoja de efectos
## pintada de v0.6.2 (assets/efectos/ulti); si faltan, no se dibuja nada.

const DURACION := 3.2
const ENTRADA := 0.25
const SALIDA := 0.7
## El tornado de la cinemática de Cirro termina violeta: el remate lleva ese tono.
const VIOLETA_HURACAN := Color(0.84, 0.66, 1.0)
## Qué textura usa el remate de cada campeón.
const TEXTURA := {"cirro": "remolino", "brasa": "meteoro", "lumen": "estrella",
		"coral": "perlas", "raiz": "raices"}

var _texturas: Dictionary = {}
## Remates en curso: {"figura": PersonajeRender, "campeon": String, "t": float}.
var _activos: Array[Dictionary] = []


## Pone (o reinicia) el remate de la ulti de `campeon` sobre `figura`.
func lanzar(figura: PersonajeRender, campeon: String) -> void:
	if _textura(campeon) == null:
		return
	for r in _activos:
		if r["figura"] == figura:
			r["campeon"] = campeon
			# Si ya estaba, no vuelve a entrar desde cero: solo se alarga.
			r["t"] = minf(float(r["t"]), ENTRADA)
			return
	_activos.append({"figura": figura, "campeon": campeon, "t": 0.0})


func activos() -> int:
	return _activos.size()


func _textura(campeon: String) -> Texture2D:
	if not TEXTURA.has(campeon):
		return null
	return _cargar(TEXTURA[campeon])


func _cargar(nombre: String) -> Texture2D:
	if not _texturas.has(nombre):
		var ruta := "res://assets/efectos/ulti/%s.png" % nombre
		_texturas[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[nombre]


func _process(delta: float) -> void:
	if _activos.is_empty():
		return
	for r in _activos:
		r["t"] = float(r["t"]) + delta
	_activos = _activos.filter(func(r: Dictionary) -> bool:
		return float(r["t"]) < DURACION and is_instance_valid(r["figura"]))
	queue_redraw()


func _draw() -> void:
	for r in _activos:
		var figura: PersonajeRender = r["figura"]
		var t: float = r["t"]
		# Opacidad: entra rápido y se apaga al final.
		var a := clampf(t / ENTRADA, 0.0, 1.0) * clampf((DURACION - t) / SALIDA, 0.0, 1.0)
		var pies := figura.position
		var alto := float(figura.jugador.personaje.get("altura_centro", 24)) * 3.0
		var tex := _textura(str(r["campeon"]))
		match str(r["campeon"]):
			"cirro":
				_remolino(tex, pies, alto, t, a)
			"brasa":
				_meteoro(tex, pies, alto, t, a)
			"lumen":
				_estrella(tex, pies, alto, t, a)
			"coral":
				_flor(tex, pies, alto, t, a)
			"raiz":
				_raices(tex, pies, alto, t, a)
	draw_set_transform(Vector2.ZERO)


## Dibuja `tex` de `alto` píxeles de alto (el ancho sale de su proporción), con
## `ancla` (0..1 dentro de la textura) en `punto`, girada y aplastada.
func _pieza(tex: Texture2D, punto: Vector2, alto: float, giro: float, aplastar: Vector2,
		color: Color, ancla := Vector2(0.5, 0.5)) -> void:
	draw_set_transform(punto, giro, aplastar)
	var tam := tex.get_size() * (alto / tex.get_height())
	draw_texture_rect(tex, Rect2(-tam * ancla, tam), false, color)


## Cirro: el tornado pintado envuelve al rival con los pies en el suelo. Para que
## parezca que gira, se funde con su reflejo y se ensancha y estrecha; al final
## se despega del suelo y sube.
func _remolino(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var subida := maxf(0.0, t - (DURACION - SALIDA)) * 140.0
	var base := pies + Vector2(sin(t * 4.0) * 5.0, 14.0 - subida)
	var giro := sin(t * 3.0) * 0.06
	var vuelta := sin(t * 10.0)
	var h := alto * 1.9
	var ancho := 1.0 + 0.06 * sin(t * 7.0)
	_pieza(tex, base, h, giro, Vector2(ancho, 1.0), Color(VIOLETA_HURACAN, a * (0.55 + 0.35 * vuelta * vuelta)), Vector2(0.5, 1.0))
	_pieza(tex, base, h, -giro, Vector2(-ancho, 1.0), Color(VIOLETA_HURACAN, a * 0.45 * (1.0 - vuelta * vuelta)), Vector2(0.5, 1.0))


## Brasa: el meteoro cae sobre el rival y luego le quedan brasas y humo que suben.
func _meteoro(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var caida := clampf(t / 0.4, 0.0, 1.0)
	if caida < 1.0:
		# Entra en diagonal desde arriba a la derecha, como en la hoja (la cola arriba).
		var p := pies + Vector2(alto * 1.6, -alto * 3.2) * (1.0 - caida) + Vector2(0, -alto * 0.4)
		_pieza(tex, p, alto * 1.3, 0.0, Vector2.ONE, Color(1, 1, 1, a))
	var brasas := _cargar("brasas")
	if brasas == null:
		return
	var k := clampf((t - 0.3) / 0.3, 0.0, 1.0)
	for i in 2:
		# Dos nubes de brasas que suben en bucle, desfasadas, para que nunca se corte.
		var f := fmod(t * 0.45 + i * 0.5, 1.0)
		var p := pies + Vector2((i - 0.5) * alto * 0.35, -alto * (0.3 + f * 0.9))
		var vida := sin(f * PI)
		_pieza(brasas, p, alto * (0.9 + f * 0.3), 0.0, Vector2(1 - 2 * i, 1), Color(1, 1, 1, a * k * vida))


## Lumen: la estrella late sobre la cabeza y gira despacio.
func _estrella(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var cabeza := pies + Vector2(0, -alto * 1.35)
	var nace := clampf(t / 0.3, 0.0, 1.0)
	var late := 1.0 + sin(t * 8.0) * 0.1
	_pieza(tex, cabeza, alto * 1.15 * late * nace, sin(t * 1.5) * 0.12, Vector2.ONE, Color(1, 1, 1, a))


## Coral: las tres perlas le giran alrededor, flotando a la altura del pecho.
func _flor(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var k := clampf(t / 0.45, 0.0, 1.0)
	# Rebote al aparecer: se pasa un poco y vuelve.
	var escala := k * (1.0 + sin(k * PI) * 0.25)
	var p := pies + Vector2(cos(t * 2.2) * alto * 0.35, -alto * 1.25 + sin(t * 3.0) * 4.0)
	# Al girar alrededor, por detrás se hacen algo más pequeñas.
	var fondo := 0.85 + 0.15 * sin(t * 2.2)
	_pieza(tex, p, alto * 1.05 * escala * fondo, sin(t * 1.4) * 0.2, Vector2.ONE, Color(1, 1, 1, a))


## Raíz: las raíces crecen desde el suelo alrededor del rival y lo atrapan.
func _raices(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var crece := clampf(t / 0.5, 0.0, 1.0)
	var tam := tex.get_size() * (alto * 1.15 / tex.get_height())
	# Se descubre de abajo arriba: solo se dibuja la parte que ya ha salido del suelo.
	var visible := tam.y * crece
	var fuente := Rect2(0, tex.get_height() * (1.0 - crece), tex.get_width(), tex.get_height() * crece)
	draw_set_transform(pies + Vector2(0, 8), sin(t * 2.0) * 0.03, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(-tam.x * 0.5, -visible, tam.x, visible), fuente, Color(1, 1, 1, a * 0.92))
