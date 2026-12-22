class_name ProyectilSim
extends RefCounted
## Un proyectil en vuelo. Posición y velocidad en milipíxeles (por tick).
##
## Tipos (campo `tipo`, viene del JSON del personaje):
##   "bala"    explota al tocar terreno o a un jugador (cráter + daño).
##   "semilla" al tocar terreno sigue excavando un túnel durante unos ticks y luego explota.
##   "muro"    al tocar algo levanta un muro de terreno en vez de abrir un cráter.
##   "rafaga"  explota con poco cráter y empuja a los jugadores cercanos.
##   "rebote"  rebota en el terreno unas veces (pierde fuerza) y explota en el último toque.
##   "racimo"  al llegar a lo más alto se abre en varios fragmentos ("bala") en abanico.
##   "salto"   explota y lleva a su dueño al punto de impacto (teletransporte).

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
## "rebote": rebotes que le quedan y cuánta velocidad conserva en cada uno (milésimas).
var rebotes: int = 0
var rebote_mil: int = 0
## "racimo": cuántos fragmentos suelta, separación horizontal entre ellos (mpx/tick)
## y daño, cráter y radio de daño de cada fragmento.
var fragmentos: int = 0
var fragmento_separacion: int = 0
var fragmento_dano: int = 0
var fragmento_crater: int = 0
var fragmento_radio_dano: int = 0
## Id del jugador que disparó (no se choca con él durante los primeros ticks).
var dueno: int = 0
var ticks_vida: int = 0
## Bosque de cristal (v0.9.0): veces que ya rebotó en un cristal (hay un máximo).
var rebotes_cristal: int = 0
var activo: bool = true
## Si viene del especial (solo cambia el dibujo y el sonido).
var especial: bool = false
## Si viene de la ulti (dibujo más grande y sonido propio).
var ulti: bool = false
## Potenciadores: lleva a su dueño a donde explote (salto) o le cura con el daño (vampiro).
var lleva_dueno: bool = false
var vampiro: bool = false


func mezclar_hash(h: int) -> int:
	for v in [x, y, vx, vy, dano, radio_crater, radio_dano, viento_mil, empuje, perforacion,
			radio_tunel, int(perforando), muro_ancho, muro_alto, dueno, ticks_vida, int(activo),
			int(especial), int(ulti), rebotes, rebote_mil, fragmentos, fragmento_separacion, fragmento_dano,
			fragmento_crater, fragmento_radio_dano, int(lleva_dueno), int(vampiro), rebotes_cristal]:
		h = Fijo.hash_mezclar(h, v)
	return h
