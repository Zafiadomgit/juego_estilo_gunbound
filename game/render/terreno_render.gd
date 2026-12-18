class_name TerrenoRender
extends Sprite2D
## Dibuja el terreno de la simulación: sube la máscara como textura L8 y el shader
## `terreno.gdshader` la pinta. Solo lee `Terreno`; nunca lo modifica.

var _terreno: Terreno
var _imagen: Image
var _textura: ImageTexture
var _ops_dibujadas: int = 0


## `paleta` es el diccionario "paleta" del JSON del mapa (colores en hexadecimal).
func configurar(terreno: Terreno, paleta: Dictionary = {}) -> void:
	_terreno = terreno
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_imagen = Image.create_from_data(terreno.ancho, terreno.alto, false, Image.FORMAT_L8, terreno.mascara)
	_textura = ImageTexture.create_from_image(_imagen)
	texture = _textura
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/terreno.gdshader")
	mat.set_shader_parameter("mascara", _textura)
	for clave in ["musgo", "musgo_claro", "roca", "roca_clara", "sombra", "veta"]:
		if paleta.has(clave):
			mat.set_shader_parameter("color_" + clave, Color(str(paleta[clave])))
	if paleta.has("sol"):
		mat.set_shader_parameter("color_luz", Color(str(paleta["sol"])))
	mat.set_shader_parameter("color_tinta", Paleta.TINTA)
	if paleta.has("veta_fuerza"):
		mat.set_shader_parameter("veta_fuerza", float(paleta["veta_fuerza"]) / 100.0)
	material = mat
	_ops_dibujadas = terreno.operaciones.size()


## Vuelve a subir la máscara si hubo cráteres o muros nuevos desde el último frame.
func _process(_delta: float) -> void:
	if _terreno == null or _terreno.operaciones.size() == _ops_dibujadas:
		return
	_ops_dibujadas = _terreno.operaciones.size()
	_imagen.set_data(_terreno.ancho, _terreno.alto, false, Image.FORMAT_L8, _terreno.mascara)
	_textura.update(_imagen)
