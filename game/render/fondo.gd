class_name Fondo
extends Node2D
## Fondo con la luz y la atmósfera del estilo A sobre la base vectorial B:
## degradado de cielo, halo de sol, islas lejanas en capas y nubes que se mueven
## despacio. Se dibuja en pantalla (dentro de un CanvasLayer) con un leve parallax.
## Es solo decorado: usa `float` y tiempo real, porque no afecta a la simulación.

var camara: Camera2D
## Colores del bioma (se rellenan con `configurar`; por defecto, la pradera).
var cielo_arriba: Color = Paleta.CIELO_DIA
var cielo_abajo: Color = Paleta.CIELO_CLARO.lerp(Paleta.CREMA_SOL, 0.35)
var color_sol: Color = Paleta.CREMA_SOL
var color_islas: Color = Paleta.CIELO_CLARO.lerp(Paleta.CIELO_DIA, 0.25)
var color_nube: Color = Paleta.NUBE
## Partículas de ambiente: "polen", "ceniza" o "cristal".
var ambiente: String = "polen"
var _motas: Array[Dictionary] = []
var _tiempo: float = 0.0
var _nubes: Array[Dictionary] = []
var _islas_lejanas: Array[PackedVector2Array] = []
var _centros_islas: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # Decorado fijo; no hace falta que dependa de la partida.
	for i in 9:
		_nubes.append({
			"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.06, 0.42),
			"escala": rng.randf_range(0.6, 1.4), "vel": rng.randf_range(0.004, 0.012),
			"capa": rng.randf_range(0.2, 0.6),
		})
	for capa in 2:
		for i in 4:
			_islas_lejanas.append(_isla_lejana(rng, capa))


## Aplica la paleta y el ambiente del JSON del mapa.
func configurar(mapa: Dictionary) -> void:
	var p: Dictionary = mapa.get("paleta", {})
	cielo_arriba = Color(str(p.get("cielo_arriba", cielo_arriba.to_html())))
	cielo_abajo = Color(str(p.get("cielo_abajo", cielo_abajo.to_html())))
	color_sol = Color(str(p.get("sol", color_sol.to_html())))
	color_islas = Color(str(p.get("islas_lejanas", color_islas.to_html())))
	color_nube = Color(str(p.get("nube", color_nube.to_html())))
	ambiente = str(mapa.get("ambiente", "polen"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_motas.clear()
	for i in 40:
		_motas.append({"x": rng.randf(), "y": rng.randf(), "vel": rng.randf_range(0.01, 0.04),
				"fase": rng.randf_range(0.0, TAU), "tam": rng.randf_range(1.5, 4.0)})


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


func _draw() -> void:
	var tam := get_viewport_rect().size
	var desplazamiento := Vector2.ZERO
	if camara:
		desplazamiento = camara.get_screen_center_position()
	# Cielo: degradado vertical de cielo-día a cielo-claro y un toque crema abajo.
	var cielo := PackedVector2Array([Vector2(0, 0), Vector2(tam.x, 0), Vector2(tam.x, tam.y), Vector2(0, tam.y)])
	var colores := PackedColorArray([cielo_arriba, cielo_arriba, cielo_abajo, cielo_abajo])
	draw_polygon(cielo, colores)
	# Sol con halo (la "luz de A").
	var sol := Vector2(tam.x * 0.78 - desplazamiento.x * 0.02, tam.y * 0.2)
	for k in 6:
		var a := 0.07 - k * 0.01
		draw_circle(sol, 60.0 + k * 38.0, Color(color_sol, a))
	draw_circle(sol, 46.0, color_sol.lerp(Paleta.ORO_ATARDECER, 0.25))
	# Islas lejanas (dos capas, más claras cuanto más lejos).
	for i in _islas_lejanas.size():
		var capa: int = i / 4
		var factor := 0.05 + capa * 0.06
		var color := color_islas.lerp(cielo_arriba, 0.1 + capa * 0.2)
		var forma := _islas_lejanas[i]
		var mov := Vector2(-desplazamiento.x * factor, -desplazamiento.y * factor * 0.5)
		# Se envuelve la isla entera (no cada punto) para que no se deforme.
		var cx := _centros_islas[i] * tam.x
		var ox := fposmod(cx + mov.x, tam.x * 1.4) - tam.x * 0.2 - cx
		var trasladada := PackedVector2Array()
		for p in forma:
			trasladada.append(Vector2(p.x * tam.x + ox, p.y * tam.y + mov.y + 40.0 * capa))
		draw_colored_polygon(trasladada, color)
	# Nubes: grupos de círculos con base plana.
	for n in _nubes:
		var x := fposmod(n["x"] * tam.x * 1.3 + _tiempo * n["vel"] * tam.x
				- desplazamiento.x * 0.04 * n["capa"], tam.x * 1.3) - tam.x * 0.15
		var y: float = n["y"] * tam.y
		_dibujar_nube(Vector2(x, y), n["escala"])
	_dibujar_motas(tam)


## Partículas de ambiente: polen que flota, ceniza que cae o destellos de cristal.
func _dibujar_motas(tam: Vector2) -> void:
	for m in _motas:
		var fase: float = m["fase"]
		var x: float
		var y: float
		var color: Color
		match ambiente:
			"ceniza":
				x = fposmod(m["x"] + sin(_tiempo * 0.5 + fase) * 0.01 + _tiempo * 0.006, 1.0) * tam.x
				y = fposmod(m["y"] + _tiempo * m["vel"], 1.0) * tam.y
				color = Color(0.85, 0.8, 0.78, 0.55) if int(fase * 10.0) % 4 else Color(Paleta.MAGMA, 0.8)
			"cristal":
				x = m["x"] * tam.x
				y = fposmod(m["y"] - _tiempo * m["vel"] * 0.3, 1.0) * tam.y
				color = Color(0.65, 0.95, 1.0, 0.35 + 0.45 * absf(sin(_tiempo * 1.5 + fase)))
			_:
				x = fposmod(m["x"] + _tiempo * m["vel"] * 0.5, 1.0) * tam.x
				y = (m["y"] + sin(_tiempo * 0.8 + fase) * 0.02) * tam.y
				color = Color(Paleta.CREMA_SOL, 0.45)
		draw_circle(Vector2(x, y), m["tam"], color)


func _dibujar_nube(c: Vector2, s: float) -> void:
	var color := Color(color_nube, 0.92)
	var sombra := Color(cielo_abajo.lerp(color_nube, 0.4), 0.9)
	draw_circle(c + Vector2(-34, 6) * s, 22.0 * s, sombra)
	draw_circle(c + Vector2(30, 8) * s, 20.0 * s, sombra)
	draw_circle(c + Vector2(-30, 2) * s, 22.0 * s, color)
	draw_circle(c + Vector2(0, -10) * s, 30.0 * s, color)
	draw_circle(c + Vector2(32, 4) * s, 20.0 * s, color)
	draw_rect(Rect2(c + Vector2(-52, 4) * s, Vector2(104, 20) * s), color)


## Silueta de una isla lejana, en coordenadas relativas a la pantalla (0..1).
func _isla_lejana(rng: RandomNumberGenerator, capa: int) -> PackedVector2Array:
	var cx := rng.randf_range(0.0, 1.0)
	_centros_islas.append(cx)
	var cy := rng.randf_range(0.42, 0.62) + capa * 0.05
	var ancho := rng.randf_range(0.10, 0.2) * (1.0 + capa * 0.3)
	var puntos := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var t := float(i) / n
		var x := cx + (t - 0.5) * ancho
		var y := cy - 0.025 * sin(t * PI) - rng.randf_range(0.0, 0.012)
		puntos.append(Vector2(x, y))
	for i in range(n, -1, -1):
		var t := float(i) / n
		var x := cx + (t - 0.5) * ancho * 0.92
		var y := cy + sin(t * PI) * ancho * 0.9 * (0.6 + 0.4 * sin(t * PI * 2.0 + 1.0))
		puntos.append(Vector2(x, y))
	return puntos
