extends SceneTree
## Hoja de revisión del montaje por capas: cada campeón en reposo, apuntando al
## mínimo y al máximo de su rango, en el retroceso del disparo y recibiendo un golpe.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       --resolution 1280x720 -s res://tests/captura_rig.gd -- <archivo.png>

const IDS: Array[String] = ["brasa", "cirro", "raiz", "lumen", "coral"]
const COLUMNAS := ["Reposo", "Ángulo mínimo", "Ángulo máximo", "Disparo", "Golpe"]

var _salida: String = "user://rig.png"
var _frame: int = 0


class Hoja extends Node2D:
	var fuente: Font = ThemeDB.fallback_font
	## Fogonazo (efecto aparte de la pose) en la columna "Disparo".
	var efectos: Efectos
	var _fogonazos_puestos := false

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("#9FCAD3"))
		for c in COLUMNAS.size():
			draw_string(fuente, Vector2(150 + c * 236, 26), COLUMNAS[c], HORIZONTAL_ALIGNMENT_CENTER, 200, 18, Paleta.TINTA)
		for f in IDS.size():
			var id: String = IDS[f]
			var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/%s.json" % id))
			var angulos := [45.0, float(datos["angulo_minimo"]), float(datos["angulo_maximo"]), 45.0, 45.0]
			for c in COLUMNAS.size():
				var pie := Vector2(250 + c * 236, 160 + f * 136)
				draw_line(pie + Vector2(-80, 0), pie + Vector2(80, 0), Color(Paleta.TINTA, 0.3), 2.0)
				DibujoPersonajes.transformar(self, pie, 0.0, Vector2(1.45, 1.45))
				var boca := DibujoPersonajes.dibujar(self, id, 0.6, angulos[c], 1.0 if c == 4 else 0.0, 1.0,
						1.0 if c == 3 else 0.0)
				# Dirección de tiro real, para comparar con el arma.
				var rad := deg_to_rad(angulos[c])
				if c == 3 and not _fogonazos_puestos:
					efectos.fogonazo(pie + boca * 1.45, Vector2(cos(rad), -sin(rad)), DibujoPersonajes.color_principal(id))
				draw_line(boca, boca + Vector2(cos(rad), -sin(rad)) * 26.0, Color(1, 1, 1, 0.8), 1.5)
				draw_set_transform(Vector2.ZERO)
			draw_string(fuente, Vector2(10, 120 + f * 136), id.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Paleta.TINTA)
		_fogonazos_puestos = true


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_salida = args[0]
	var hoja := Hoja.new()
	root.add_child(hoja)
	hoja.efectos = Efectos.new()
	root.add_child(hoja.efectos)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5:
		root.get_viewport().get_texture().get_image().save_png(_salida)
		return true
	return false
