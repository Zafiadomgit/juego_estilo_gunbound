class_name RemateUlti
extends Node2D
## Remate de las ultis: al volver al combate, el final de la ulti se queda unos
## segundos sobre el rival alcanzado, para que la cinemática y la partida enlacen.
##
##   Cirro  (rafaga)   un remolino de tres vueltas que envuelve al rival y sube
##   Brasa  (lluvia)   el meteoro cae encima y luego le quedan brasas
##   Lumen  (destello) una estrella late sobre su cabeza, con otras en órbita
##   Coral  (racimo)   la flor de perlas se abre sobre él
##   Raíz   (muro)     las raíces le crecen alrededor desde el suelo
##
## Solo es dibujo: no toca la simulación. Las texturas son los iconos pintados de
## v0.6.0 en grande (assets/efectos/ulti); si faltan, no se dibuja nada.

const DURACION := 3.2
const ENTRADA := 0.25
const SALIDA := 0.7
## Qué textura usa el remate de cada campeón.
const TEXTURA := {"cirro": "rafaga", "brasa": "lluvia", "lumen": "destello",
		"coral": "racimo", "raiz": "muro"}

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
	var nombre: String = TEXTURA[campeon]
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


## Dibuja `tex` centrada en `centro`, de `lado` píxeles, girada y aplastada.
func _pieza(tex: Texture2D, centro: Vector2, lado: float, giro: float, aplastar: Vector2,
		color: Color) -> void:
	draw_set_transform(centro, giro, aplastar)
	var tam := tex.get_size() * (lado / maxf(tex.get_width(), tex.get_height()))
	draw_texture_rect(tex, Rect2(-tam * 0.5, tam), false, color)


## Cirro: tres vueltas de viento apiladas como un embudo que gira sobre el rival;
## al final el remolino se lo lleva hacia arriba y se deshace.
func _remolino(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var subida := maxf(0.0, t - (DURACION - SALIDA)) * 90.0
	var capas := [[0.12, 0.6, 1.0], [0.5, 0.85, -1.0], [0.95, 1.15, 1.0]]
	for i in capas.size():
		var c: Array = capas[i]
		var vaiven := sin(t * 5.0 + i * 1.7) * 6.0
		var centro := pies + Vector2(vaiven, -alto * float(c[0]) - subida * (0.4 + i * 0.3))
		var lado := alto * 1.3 * float(c[1])
		# Giro rápido, y cada capa en sentido contrario a la de al lado.
		var giro := t * 9.0 * float(c[2]) + i
		_pieza(tex, centro, lado, giro, Vector2(1.0, 0.5), Color(1, 1, 1, a * (0.75 + 0.08 * i)))
	# Hojas sueltas: la misma pincelada en pequeño, dando vueltas alrededor.
	for k in 3:
		var ang := t * 6.0 + k * TAU / 3.0
		var p := pies + Vector2(cos(ang) * alto * 0.75, -alto * 0.55 + sin(ang) * alto * 0.2 - subida * 0.6)
		_pieza(tex, p, alto * 0.25, -t * 12.0, Vector2.ONE, Color(1, 1, 1, a * 0.6))


## Brasa: el meteoro cae sobre el rival y luego le quedan brasas que suben.
func _meteoro(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var caida := clampf(t / 0.35, 0.0, 1.0)
	if caida < 1.0:
		var p := pies + Vector2(alto * 1.2 * (1.0 - caida), -alto * 0.5 - alto * 2.5 * (1.0 - caida))
		_pieza(tex, p, alto * 1.0, 0.0, Vector2.ONE, Color(1, 1, 1, a))
	for k in 5:
		# Cada brasa sube en bucle, con su propio desfase y lado.
		var f := fmod(t * 0.7 + k * 0.21, 1.0)
		var p := pies + Vector2((k - 2) * alto * 0.2 + sin(t * 3.0 + k) * 4.0, -alto * 0.15 - f * alto * 1.2)
		_pieza(tex, p, alto * (0.55 - f * 0.25), t * 2.0 + k, Vector2.ONE,
				Color(1, 1, 1, a * (1.0 - f) * caida))


## Lumen: la estrella late sobre la cabeza y cuatro más pequeñas le giran alrededor.
func _estrella(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var cabeza := pies + Vector2(0, -alto * 1.3)
	var late := 1.0 + sin(t * 8.0) * 0.12
	_pieza(tex, cabeza, alto * 0.95 * late, t * 0.8, Vector2.ONE, Color(1, 1, 1, a))
	for k in 4:
		var ang := t * 2.5 + k * TAU / 4.0
		var p := cabeza + Vector2(cos(ang) * alto * 0.6, sin(ang) * alto * 0.25)
		_pieza(tex, p, alto * 0.25, -t * 2.0, Vector2.ONE, Color(1, 1, 1, a * 0.8))


## Coral: la flor de perlas brota sobre él con un rebote y se mece.
func _flor(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var k := clampf(t / 0.45, 0.0, 1.0)
	# Rebote al abrirse: se pasa un poco y vuelve.
	var escala := 1.0 + sin(k * PI) * 0.25 if k < 1.0 else 1.0
	escala *= k
	var p := pies + Vector2(0, -alto * 1.45 + sin(t * 3.0) * 3.0)
	_pieza(tex, p, alto * 0.8 * escala, sin(t * 2.5) * 0.15, Vector2.ONE, Color(1, 1, 1, a))


## Raíz: las raíces crecen desde el suelo alrededor del rival y lo atrapan.
func _raices(tex: Texture2D, pies: Vector2, alto: float, t: float, a: float) -> void:
	var crece := clampf(t / 0.5, 0.0, 1.0)
	var tam := tex.get_size() * (alto * 0.95 / maxf(tex.get_width(), tex.get_height()))
	# Se descubre de abajo arriba: solo se dibuja la parte que ya ha salido del suelo.
	var visible := tam.y * crece
	var fuente := Rect2(0, tex.get_height() * (1.0 - crece), tex.get_width(), tex.get_height() * crece)
	draw_set_transform(pies + Vector2(0, 6), sin(t * 2.0) * 0.03, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(-tam.x * 0.5, -visible, tam.x, visible), fuente, Color(1, 1, 1, a * 0.9))
