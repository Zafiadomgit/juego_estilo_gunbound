class_name ProyectilSim
extends RefCounted
## Un proyectil en vuelo. Posición y velocidad en milipíxeles (por tick).

var x: int = 0
var y: int = 0
var vx: int = 0
var vy: int = 0
var dano: int = 0
var radio_crater: int = 0
var radio_dano: int = 0
## Id del jugador que disparó (no se choca con él durante los primeros ticks).
var dueno: int = 0
var ticks_vida: int = 0
var activo: bool = true
## "normal" o "especial" (solo lo usa el render para elegir el dibujo).
var tipo: String = "normal"


func mezclar_hash(h: int) -> int:
	for v in [x, y, vx, vy, dano, radio_crater, radio_dano, dueno, ticks_vida, int(activo)]:
		h = Fijo.hash_mezclar(h, v)
	return h
