class_name JugadorSim
extends RefCounted
## Estado de un jugador dentro de la simulación. Solo datos enteros, sin nodos.

var id: int = 0
## Equipo 0 (azul, marcador círculo) o 1 (coral, marcador rombo).
var equipo: int = 0
## Posición de los pies, en milipíxeles.
var x: int = 0
var y: int = 0
## Velocidad al caer o al salir despedido, en milipíxeles por tick.
var vx: int = 0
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
## Barra de ulti (0..reglas["ulti_carga_max"]); se llena al hacer y recibir daño.
var carga_ulti: int = 0
## Potencia del último disparo (la UI la marca como referencia "ANT.").
var ultima_potencia: int = -1
## Escudo activo: absorbe este daño hasta el inicio de su siguiente turno.
var escudo: int = 0
## Potenciadores que le quedan: {"curacion": n, "salto": n…} (0 = no lo eligió).
var items: Dictionary = {}
## Los potenciadores que eligió, en su orden (para los botones del HUD).
var potenciadores: Array[String] = []
## El próximo disparo sale dos veces (ítem "doble").
var doble_pendiente: bool = false
## Potenciadores activos: el próximo disparo te lleva a donde explote (salto) o te
## cura con su daño (vampiro); el espejo devuelve un disparo rival.
var salto_pendiente: bool = false
var vampiro_pendiente: bool = false
var espejo: bool = false
## Ya usó un ítem este turno (máximo uno por turno).
var item_usado: bool = false
## Datos del personaje (de JSON); no cambian durante la partida.
var personaje: Dictionary = {}


## Centro del cuerpo en milipíxeles (para impactos y daño).
func centro_y() -> int:
	return y - int(personaje["altura_centro"]) * Fijo.ESCALA


## Mezcla el estado en un hash (orden fijo de campos).
func mezclar_hash(h: int) -> int:
	for v in [id, equipo, x, y, vx, vy, int(cayendo), y_inicio_caida, vida, combustible,
			angulo, mirando, int(vivo), enfriamiento_especial, carga_ulti, ultima_potencia, escudo,
			int(doble_pendiente), int(item_usado), int(salto_pendiente), int(vampiro_pendiente), int(espejo)]:
		h = Fijo.hash_mezclar(h, v)
	# Ítems en orden fijo (no se depende del orden interno del diccionario).
	for clave in Partida.ITEMS:
		h = Fijo.hash_mezclar(h, int(items.get(clave, 0)))
	return h


## Blindaje en milésimas (250 = recibe un 25 % menos de daño de explosiones).
func blindaje() -> int:
	return int(personaje.get("blindaje", 0))
