class_name Acabado
extends CanvasLayer
## Capa de acabado: viñeta cálida y grano de papel sobre el mundo (ver acabado.gdshader).
## Va en la capa 5: por encima del juego y por debajo del HUD (capa 10), para que los
## botones se sigan viendo limpios.


## Capa de dibujo (en el menú va entre el fondo y los botones).
var capa: int = 5


func _ready() -> void:
	layer = capa
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/acabado.gdshader")
	r.material = mat
	add_child(r)
