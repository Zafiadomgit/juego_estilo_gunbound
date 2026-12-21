class_name Config
## Ajustes del jugador guardados en `user://config.cfg` (idioma, sonido, tutorial y
## la última dificultad elegida). Todo es local: no se envía a ningún servidor.

const RUTA := "user://config.cfg"

static var idioma: String = ""
static var musica: bool = true
static var efectos: bool = true
static var tutorial_visto: bool = false
static var dificultad: int = 1
## Aspecto (skin) elegido para cada campeón: {id_campeón: id_aspecto}.
static var aspectos: Dictionary = {}
## Cinemáticas de las ultis: Cinematica.Modo (0 siempre, 1 solo la primera vez, 2 nunca).
static var cinematicas: int = 0
## Potenciadores elegidos la última vez (se repiten en la siguiente partida).
static var potenciadores: Array = []
## Campeones cuya cinemática ya se vio alguna vez.
static var cinematicas_vistas: Array = []


static func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		idioma = str(c.get_value("general", "idioma", ""))
		musica = bool(c.get_value("sonido", "musica", true))
		efectos = bool(c.get_value("sonido", "efectos", true))
		tutorial_visto = bool(c.get_value("general", "tutorial_visto", false))
		dificultad = int(c.get_value("general", "dificultad", 1))
		cinematicas = int(c.get_value("general", "cinematicas", 0))
		cinematicas_vistas = Array(c.get_value("general", "cinematicas_vistas", []))
		potenciadores = Array(c.get_value("general", "potenciadores", []))
		aspectos = {}
		if c.has_section("aspectos"):
			for pj in c.get_section_keys("aspectos"):
				aspectos[pj] = str(c.get_value("aspectos", pj, Aspectos.ORIGINAL))
	if idioma == "":
		idioma = Textos.idioma_sistema()
	Textos.cambiar_idioma(idioma)
	aplicar_sonido()


static func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("general", "idioma", idioma)
	c.set_value("general", "tutorial_visto", tutorial_visto)
	c.set_value("general", "dificultad", dificultad)
	c.set_value("general", "cinematicas", cinematicas)
	c.set_value("general", "cinematicas_vistas", cinematicas_vistas)
	c.set_value("general", "potenciadores", potenciadores)
	c.set_value("sonido", "musica", musica)
	c.set_value("sonido", "efectos", efectos)
	for pj in aspectos:
		c.set_value("aspectos", pj, aspectos[pj])
	c.save(RUTA)


## Aspecto elegido para un campeón (el original si no eligió ninguno o ya no existe).
static func aspecto(pj: String) -> String:
	return Aspectos.validar(pj, str(aspectos.get(pj, Aspectos.ORIGINAL)))


static func elegir_aspecto(pj: String, id: String) -> void:
	aspectos[pj] = Aspectos.validar(pj, id)
	guardar()


## Silencia los buses de audio según los ajustes.
static func aplicar_sonido() -> void:
	_asegurar_bus("Musica")
	_asegurar_bus("Efectos")
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), not musica)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efectos"), not efectos)


static func _asegurar_bus(nombre: String) -> void:
	if AudioServer.get_bus_index(nombre) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, "Master")
