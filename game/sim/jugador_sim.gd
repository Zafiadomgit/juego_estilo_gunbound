class_name JugadorSim
extends RefCounted
## Estado de un jugador dentro de la simulación. Solo datos enteros, sin nodos.

var id: int = 0
## Equipo 0 (azul, marcador círculo) o 1 (coral, marcador rombo).
var equipo: int = 0
## Posición de los pies, en milipíxeles.
var x: int = 0
var y: int = 0
## Velocidad vertical al caer, en milipíxeles por tick.
var vy: int = 0
var cayendo: bool = false
## Altura (en píxeles) donde empezó la caída, para el daño por caída.
var y_inicio_caida: int = 0
var vida: int = 0
var vida_max: int = 0
var combustible: int = 0
var combustible_max: int = 0
## Ángulo de tiro en grados, relativo al suelo y hacia donde mira.
var angulo: int = 45
## 1 = mira a la derecha, -1 = a la izquierda.
var mirando: int = 1
var vivo: bool = true
## Turnos propios que faltan para poder usar el especial otra vez.
var enfriamiento_especial: int = 0
## Potencia del último disparo (la UI la marca como referencia "ANT.").
var ultima_potencia: int = -1
## Datos del personaje (de JSON); no cambian durante la partida.
var personaje: Dictionary = {}


## Centro del cuerpo en milipíxeles (para impactos y daño).
func centro_y() -> int:
	return y - int(personaje["altura_centro"]) * Fijo.ESCALA


## Mezcla el estado en un hash (orden fijo de campos).
func mezclar_hash(h: int) -> int:
	for v in [id, equipo, x, y, vy, int(cayendo), y_inicio_caida, vida, combustible,
			angulo, mirando, int(vivo), enfriamiento_especial, ultima_potencia]:
		h = Fijo.hash_mezclar(h, v)
	return h
