class_name Prng
extends RefCounted
## Generador de números pseudoaleatorios propio (xorshift32).
##
## No se usa `randi()` de Godot porque su algoritmo puede cambiar entre versiones
## y no existe igual en el servidor. Con la misma semilla, esta clase da siempre la
## misma secuencia, aquí y en TypeScript.

const MASCARA_32: int = 0xFFFFFFFF

var estado: int = 1


func _init(semilla: int = 1) -> void:
	estado = semilla & MASCARA_32
	# xorshift no puede arrancar en 0 (se quedaría en 0 para siempre).
	if estado == 0:
		estado = 0x9E3779B9


## Siguiente número de 32 bits sin signo.
func siguiente() -> int:
	var x: int = estado
	x = (x ^ (x << 13)) & MASCARA_32
	x = x ^ (x >> 17)
	x = (x ^ (x << 5)) & MASCARA_32
	estado = x
	return x


## Entero en el rango [minimo, maximo], ambos incluidos.
func rango(minimo: int, maximo: int) -> int:
	var ancho: int = maximo - minimo + 1
	if ancho <= 0:
		return minimo
	return minimo + siguiente() % ancho
