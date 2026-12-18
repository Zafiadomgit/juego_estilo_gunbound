class_name TerrenoRender
extends Sprite2D
## Dibuja el terreno de la simulación: sube la máscara como textura L8 y el shader
## `terreno.gdshader` la pinta. Solo lee `Terreno`; nunca lo modifica.

var _terreno: Terreno
var _imagen: Image
var _textura: ImageTexture
var _crateres_dibujados: int = 0


func configurar(terreno: Terreno) -> void:
	_terreno = terreno
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_imagen = Image.create_from_data(terreno.ancho, terreno.alto, false, Image.FORMAT_L8, terreno.mascara)
	_textura = ImageTexture.create_from_image(_imagen)
	texture = _textura
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/terreno.gdshader")
	mat.set_shader_parameter("mascara", _textura)
	material = mat
	_crateres_dibujados = terreno.crateres.size()


## Vuelve a subir la máscara si hubo cráteres nuevos desde el último frame.
func _process(_delta: float) -> void:
	if _terreno == null or _terreno.crateres.size() == _crateres_dibujados:
		return
	_crateres_dibujados = _terreno.crateres.size()
	_imagen.set_data(_terreno.ancho, _terreno.alto, false, Image.FORMAT_L8, _terreno.mascara)
	_textura.update(_imagen)
