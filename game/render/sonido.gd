class_name Sonido
extends Node
## Efectos de sonido y música. Los archivos vienen de Fendaria (síntesis propia y
## Kenney CC0); ver ASSETS.md.

const SFX := {
	"disparo": "res://assets/audio/sfx/fireshot.ogg",
	"especial": "res://assets/audio/sfx/magic.ogg",
	"explosion": "res://assets/audio/sfx/boom.ogg",
	"dano": "res://assets/audio/sfx/hurt.ogg",
	"muerte": "res://assets/audio/sfx/die.ogg",
	"paso": "res://assets/audio/sfx/step.ogg",
	"click": "res://assets/audio/sfx/click.ogg",
	"turno": "res://assets/audio/sfx/level.ogg",
}

var _reproductores: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _cache: Dictionary = {}


func _ready() -> void:
	for i in 8:
		var r := AudioStreamPlayer.new()
		add_child(r)
		_reproductores.append(r)
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = -10.0
	add_child(_musica)


func sfx(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	if not SFX.has(nombre):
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
