class_name ProyectilSim
extends RefCounted
## Un proyectil en vuelo. Posición y velocidad en milipíxeles (por tick).
##
## Tipos (campo `tipo`, viene del JSON del personaje):
##   "bala"    explota al tocar terreno o a un jugador (cráter + daño).
##   "semilla" al tocar terreno sigue excavando un túnel durante unos ticks y luego explota.
##   "muro"    al tocar algo levanta un muro de terreno en vez de abrir un cráter.
##   "rafaga"  explota con poco cráter y empuja a los jugadores cercanos.

var x: int = 0
var y: int = 0
var vx: int = 0
var vy: int = 0
var tipo: String = "bala"
var dano: int = 0
var radio_crater: int = 0
var radio_dano: int = 0
## Cuánto le afecta el viento, en milésimas (1000 = normal).
var viento_mil: int = 1000
## Fuerza del empuje de "rafaga" (milipíxeles por tick).
var empuje: int = 0
## Ticks que sigue excavando una "semilla" dentro del terreno.
var perforacion: int = 0
var radio_tunel: int = 0
var perforando: bool = false
var muro_ancho: int = 0
var muro_alto: int = 0
## Id del jugador que disparó (no se choca con él durante los primeros ticks).
var dueno: int = 0
var ticks_vida: int = 0
var activo: bool = true
## Si viene del especial (solo cambia el dibujo y el sonido).
var especial: bool = false


func mezclar_hash(h: int) -> int:
	for v in [x, y, vx, vy, dano, radio_crater, radio_dano, viento_mil, empuje, perforacion,
			radio_tunel, int(perforando), muro_ancho, muro_alto, dueno, ticks_vida, int(activo),
			int(especial)]:
		h = Fijo.hash_mezclar(h, v)
	return h
