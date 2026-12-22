class_name Sonido
extends Node
## Efectos de sonido y música. Los archivos vienen de Fendaria (síntesis propia y
## Kenney CC0) y de OpenGameArt (CC0, en `assets/audio/sfx_cc0/` y la música);
## ver ASSETS.md y `assets/audio/LICENCIAS_CC0.md`.

const SFX := {
	"disparo": "res://assets/audio/sfx_cc0/disparo.ogg",
	"especial": "res://assets/audio/sfx_cc0/especial.ogg",
	"explosion": "res://assets/audio/sfx_cc0/impacto.ogg",
	"dano": "res://assets/audio/sfx_cc0/golpe.ogg",
	"muerte": "res://assets/audio/sfx_cc0/muerte.ogg",
	# Ultis (v0.7.6): carga al anunciarla, cañonazo grande y explosión retro.
	"carga_ulti": "res://assets/audio/sfx_cc0/carga_ulti.ogg",
	"disparo_ulti": "res://assets/audio/sfx_cc0/disparo_ulti.ogg",
	"impacto_ulti": "res://assets/audio/sfx_cc0/impacto_ulti.ogg",
	"ulti_lista": "res://assets/audio/sfx_cc0/ulti_lista.ogg",
	"paso": "res://assets/audio/sfx/step.ogg",
	"click": "res://assets/audio/sfx_cc0/click.ogg",
	"turno": "res://assets/audio/sfx_cc0/turno.ogg",
	"curacion": "res://assets/audio/sfx_cc0/curacion.ogg",
	"escudo": "res://assets/audio/sfx_cc0/escudo.ogg",
	"doble": "res://assets/audio/sfx_cc0/doble.ogg",
	"rafaga": "res://assets/audio/sfx_cc0/rafaga.ogg",
	"semilla": "res://assets/audio/sfx_cc0/semilla.ogg",
	"muro": "res://assets/audio/sfx_cc0/muro.ogg",
	"bloqueado": "res://assets/audio/sfx_cc0/bloqueado.ogg",
	"rebote": "res://assets/audio/sfx_cc0/rebote.ogg",
}

var _reproductores: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _cache: Dictionary = {}


func _ready() -> void:
	Config.aplicar_sonido()  # Crea los buses si aún no existen.
	for i in 8:
		var r := AudioStreamPlayer.new()
		r.bus = "Efectos"
		add_child(r)
		_reproductores.append(r)
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = -10.0
	_musica.bus = "Musica"
	add_child(_musica)


## Mientras se ve una cinemática los efectos del combate no suenan (suena el vídeo).
var silenciado: bool = false


func sfx(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	if silenciado or not SFX.has(nombre):
		return
	if not _cache.has(nombre):
		_cache[nombre] = load(SFX[nombre])
	for r in _reproductores:
		if not r.playing:
			r.stream = _cache[nombre]
			r.volume_db = volumen_db
			r.pitch_scale = tono
			r.play()
			return


func musica(ruta: String, bucle: bool = true) -> void:
	var stream: AudioStream = load(ruta)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = bucle
	_musica.stream = stream
	_musica.play()
