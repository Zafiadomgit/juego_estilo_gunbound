class_name TerrenoRender
extends Sprite2D
## Dibuja el terreno de la simulación: sube la máscara como textura L8 y el shader
## `terreno.gdshader` la pinta. Solo lee `Terreno`; nunca lo modifica.
##
## También lleva la cuenta de los últimos cráteres y su edad, para que el shader pinte
## el borde al rojo que se enfría (es solo decorado: usa tiempo real).

const MAX_CRATERES := 8
const BIOMAS := {"polen": 0, "ceniza": 1, "cristal": 2}

var _terreno: Terreno
var _imagen: Image
var _textura: ImageTexture
var _ops_dibujadas: int = 0
## [x, y, radio, edad] de los últimos cráteres.
var _crateres: Array[Vector4] = []


## `mapa` es el JSON del mapa (usa su "paleta" y su "ambiente").
func configurar(terreno: Terreno, mapa: Dictionary = {}) -> void:
	_terreno = terreno
	var paleta: Dictionary = mapa.get("paleta", {})
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_imagen = Image.create_from_data(terreno.ancho, terreno.alto, false, Image.FORMAT_L8, terreno.mascara)
	_textura = ImageTexture.create_from_image(_imagen)
	texture = _textura
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/terreno.gdshader")
	mat.set_shader_parameter("mascara", _textura)
	for clave in ["musgo", "musgo_claro", "roca", "roca_clara", "sombra", "veta", "flor"]:
		if paleta.has(clave):
			mat.set_shader_parameter("color_" + clave, Color(str(paleta[clave])))
	if paleta.has("sol"):
		mat.set_shader_parameter("color_luz", Color(str(paleta["sol"])))
	mat.set_shader_parameter("color_tinta", Paleta.TINTA)
	if paleta.has("veta_fuerza"):
		mat.set_shader_parameter("veta_fuerza", float(paleta["veta_fuerza"]) / 100.0)
	mat.set_shader_parameter("bioma", int(BIOMAS.get(str(mapa.get("ambiente", "polen")), 0)))
	# Roca pintada del bioma, si existe (v0.6.0).
	var ruta := "res://assets/mapas/%s/roca.png" % Fondo.CARPETAS.get(str(mapa.get("ambiente", "polen")), "pradera")
	if Fondo.usar_pintado and ResourceLoader.exists(ruta):
		mat.set_shader_parameter("textura_roca", load(ruta))
		mat.set_shader_parameter("con_textura", true)
	material = mat
	_ops_dibujadas = terreno.operaciones.size()
	_crateres.clear()
	_subir_crateres()


## Vuelve a subir la máscara si hubo cráteres o muros nuevos, y envejece los cráteres.
func _process(delta: float) -> void:
	if _terreno == null:
		return
	for i in _crateres.size():
		_crateres[i].w += delta
	if _terreno.operaciones.size() != _ops_dibujadas:
		for i in range(_ops_dibujadas, _terreno.operaciones.size()):
			var op: Array = _terreno.operaciones[i]
			if int(op[0]) == Terreno.OP_CRATER:
				_crateres.append(Vector4(float(op[1]), float(op[2]), float(op[3]), 0.0))
		while _crateres.size() > MAX_CRATERES:
			_crateres.pop_front()
		_ops_dibujadas = _terreno.operaciones.size()
		_imagen.set_data(_terreno.ancho, _terreno.alto, false, Image.FORMAT_L8, _terreno.mascara)
		_textura.update(_imagen)
	_subir_crateres()


func _subir_crateres() -> void:
	if material == null:
		return
	var lista := PackedVector4Array()
	for c in _crateres:
		lista.append(c)
	while lista.size() < MAX_CRATERES:
		lista.append(Vector4(0, 0, 0, 99))
	(material as ShaderMaterial).set_shader_parameter("crateres", lista)
