class_name Cosmeticos
## Cosméticos que se ven en partida (v0.7.5): rastro del proyectil, explosión,
## título, marco y emblema. Solo cambian el aspecto, nunca cómo se juega.
##
## - El catálogo está en `data/cosmeticos.json`.
## - Un cosmético se tiene si es de serie (precio 0 sin origen), si se compró en la
##   tienda con chispas o si se reclamó en el pase de temporada.
## - Se guarda en local (`user://cosmeticos.cfg`): comprados y equipados.

const RUTA_DATOS := "res://data/cosmeticos.json"
const RUTA := "user://cosmeticos.cfg"
const CATEGORIAS: Array[String] = ["rastro", "explosion", "titulo", "marco", "emblema"]

static var _datos: Dictionary = {}
## Comprados en la tienda: "rastro:humo", "titulo:sin_piedad"…
static var comprados: Array = []
## Equipado por categoría (id; "" = el de serie / ninguno).
static var equipados: Dictionary = {}
static var _cargado := false


static func datos() -> Dictionary:
	if _datos.is_empty():
		var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_DATOS))
		_datos = json if json is Dictionary else {}
	return _datos


static func cargar() -> void:
	if _cargado:
		return
	_cargado = true
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		comprados = Array(c.get_value("cosmeticos", "comprados", []))
		equipados = Dictionary(c.get_value("cosmeticos", "equipados", {}))


## Pruebas: no tocar los archivos del jugador.
static var sin_disco := false


static func guardar() -> void:
	if sin_disco:
		return
	var c := ConfigFile.new()
	c.set_value("cosmeticos", "comprados", comprados)
	c.set_value("cosmeticos", "equipados", equipados)
	c.save(RUTA)


static func catalogo(categoria: String) -> Array:
	return datos().get(categoria, [])


static func objeto(categoria: String, id: String) -> Dictionary:
	for o: Dictionary in catalogo(categoria):
		if str(o["id"]) == id:
			return o
	return {}


static func nombre(categoria: String, id: String) -> String:
	return Textos.de_datos(objeto(categoria, id).get("nombre", ""))


static func precio(categoria: String, id: String) -> int:
	return int(objeto(categoria, id).get("precio", 0))


static func del_pase(categoria: String, id: String) -> bool:
	return str(objeto(categoria, id).get("origen", "")) == "pase"


## ¿Lo tiene el jugador?
static func tiene(categoria: String, id: String) -> bool:
	cargar()
	var o := objeto(categoria, id)
	if o.is_empty():
		return false
	if del_pase(categoria, id):
		return _reclamado_en_pase(categoria, id)
	return int(o.get("precio", 0)) == 0 or ("%s:%s" % [categoria, id]) in comprados


## Nivel del pase que lo da (0 si no está en el pase).
static func nivel_pase(categoria: String, id: String) -> int:
	for d: Dictionary in PaseBatalla.niveles():
		for pista in ["libre", "dorado"]:
			var r: Dictionary = d.get(pista, {})
			if str(r.get("tipo", "")) == categoria and str(r.get("id", "")) == id:
				return int(d["nivel"])
	return 0


static func _reclamado_en_pase(categoria: String, id: String) -> bool:
	PaseBatalla.cargar()
	for d: Dictionary in PaseBatalla.niveles():
		for pista in ["libre", "dorado"]:
			var r: Dictionary = d.get(pista, {})
			if str(r.get("tipo", "")) == categoria and str(r.get("id", "")) == id:
				if PaseBatalla.clave(int(d["nivel"]), pista) in PaseBatalla.reclamadas:
					return true
	return false


## Compra con chispas. Devuelve false si no se puede (ya lo tiene, es del pase o no
## llegan las chispas). Al comprar, se equipa.
static func comprar(categoria: String, id: String) -> bool:
	cargar()
	if tiene(categoria, id) or del_pase(categoria, id) or objeto(categoria, id).is_empty():
		return false
	var p := precio(categoria, id)
	PaseBatalla.cargar()
	if PaseBatalla.chispas < p:
		return false
	PaseBatalla.chispas -= p
	PaseBatalla.guardar()
	comprados.append("%s:%s" % [categoria, id])
	equipados[categoria] = id
	guardar()
	return true


static func equipar(categoria: String, id: String) -> bool:
	if not tiene(categoria, id):
		return false
	equipados[categoria] = id
	guardar()
	return true


## Lo que lleva puesto (si dejó de tenerlo, el de serie).
static func equipado(categoria: String) -> String:
	cargar()
	var id := str(equipados.get(categoria, ""))
	return id if tiene(categoria, id) else ""


## Todo lo equipado, para pasárselo a la partida: {"rastro": "humo", ...}.
static func perfil() -> Dictionary:
	var p := {}
	for cat in CATEGORIAS:
		p[cat] = equipado(cat)
	return p


static func colores(categoria: String, id: String) -> Array[Color]:
	var lista: Array[Color] = []
	for h in objeto(categoria, id).get("colores", []):
		lista.append(Color(str(h)))
	return lista


## Muestra del cosmético para la tienda y el pase, centrada en `c` (cabe en `lado`).
static func dibujar_muestra(ci: CanvasItem, categoria: String, id: String, c: Vector2, lado: float, t: float) -> void:
	var cols := colores(categoria, id)
	match categoria:
		"rastro":
			# Bala que cruza con su rastro detrás, en píxeles de 3.
			var escala := clampf(lado / 120.0, 1.0, 2.0)
			for k in 9:
				var x := c.x - lado * 0.42 + k * lado * 0.09
				var y := c.y + sin(k * 0.6 + t * 4.0) * 4.0 * escala
				var col: Color = cols[(k + int(t * 6.0)) % cols.size()] if not cols.is_empty() else Color.WHITE
				var tam := floorf((2.0 + k * 0.5) * (0.8 if id == "" else 1.0) * escala) * 3.0
				ci.draw_rect(Rect2(Vector2(x, y).snapped(Vector2(3, 3)) - Vector2(tam, tam) / 2.0, Vector2(tam, tam)),
						Color(col, 0.35 + k * 0.07))
			var bala := Vector2(c.x + lado * 0.42, c.y).snapped(Vector2(3, 3))
			ci.draw_rect(Rect2(bala - Vector2(12, 12), Vector2(24, 24)), PixelUI.TINTA)
			ci.draw_rect(Rect2(bala - Vector2(9, 9), Vector2(18, 18)), Color("#5A4A44"))
			ci.draw_rect(Rect2(bala - Vector2(6, 6), Vector2(6, 6)), Color("#A89890"))
		"explosion":
			# Estallido a escalones: anillos cuadrados que laten.
			var fase := int(t * 3.0) % 3
			for k in 3:
				var tam := floorf(lado * (0.75 - k * 0.22) * (1.0 + 0.08 * float(fase == k)) / 6.0) * 6.0
				var col: Color = cols[mini(k, cols.size() - 1)] if not cols.is_empty() else Color.WHITE
				var r := Rect2(c - Vector2(tam, tam) / 2.0, Vector2(tam, tam))
				ci.draw_rect(r.grow(3), PixelUI.TINTA if k == 0 else Color(0, 0, 0, 0))
				ci.draw_rect(r, col)
			# Rayos de píxeles en las 8 direcciones, que salen y vuelven.
			var largo := 6.0 + 3.0 * float(fase)
			for k in 8:
				var dir := Vector2.from_angle(TAU * k / 8.0)
				for paso in 2:
					var q := (c + dir * (lado * 0.5 + paso * largo)).snapped(Vector2(3, 3))
					ci.draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)),
							Color(cols[0] if not cols.is_empty() else Color.WHITE, 1.0 - paso * 0.4))
			if id == "confeti" or id == "dorada":
				for k in 8:
					var a := TAU * k / 8.0 + t
					var q := (c + Vector2(cos(a), sin(a)) * lado * 0.7).snapped(Vector2(3, 3))
					ci.draw_rect(Rect2(q, Vector2(6, 6)), cols[k % cols.size()])
		"titulo":
			PixelUI.dibujar(ci, "cinta", Rect2(c - Vector2(lado * 0.55, 24), Vector2(lado * 1.1, 48)))
		"marco":
			var r := Rect2(c - Vector2(lado, lado) * 0.4, Vector2(lado, lado) * 0.8)
			PixelUI.dibujar(ci, "marco", r)
			if not cols.is_empty():
				PixelUI.dibujar(ci, "marco_esquinas", r, cols[0])
		"emblema":
			if id == "":
				PixelUI.redondo(ci, c, lado * 0.8, "apagado")
			else:
				PixelUI.redondo(ci, c, lado * 0.8, str(objeto(categoria, id).get("cara", "crema")))
				PixelUI.icono(ci, "sello", c)


## Limpia unos cosméticos llegados de fuera (el rival online): solo ids conocidos.
static func validar(entrada: Variant) -> Dictionary:
	var p := {}
	if not entrada is Dictionary:
		return p
	for cat in CATEGORIAS:
		var id := str((entrada as Dictionary).get(cat, ""))
		p[cat] = id if not objeto(cat, id).is_empty() else ""
	return p


## Cosméticos de la IA: al azar (fijo por partida), para que se vea variedad.
static func para_ia(semilla: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 7919 + 13
	var p := {}
	for cat in CATEGORIAS:
		var lista := catalogo(cat)
		p[cat] = str(lista[rng.randi() % lista.size()]["id"]) if not lista.is_empty() and rng.randf() < 0.6 else ""
	return p


## Solo para pruebas.
static func reiniciar() -> void:
	comprados = []
	equipados = {}
	_cargado = true
