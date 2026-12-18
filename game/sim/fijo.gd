class_name Fijo
## Matemática entera para la simulación determinista.
##
## Regla de oro de `sim/`: NADA de `float`. Las posiciones y velocidades van en
## "milipíxeles" (píxel × 1000) y los senos/cosenos salen de una tabla fija.
## Así el resultado es idéntico en cualquier móvil y en el servidor (TypeScript).
##
## Nota para la versión en TypeScript: la división entera de GDScript trunca hacia
## cero, igual que `Math.trunc(a / b)`. Por eso aquí se usa `/` en enteros y nunca
## `floor`.

## Escala del punto fijo: 1 píxel = 1000 unidades.
const ESCALA: int = 1000

## Escala de la tabla trigonométrica: sin(90°) = 10000.
const ESCALA_TRIG: int = 10000

## sin(d) × 10000 para d = 0..90 grados (redondeado). Generada una sola vez fuera del
## juego y copiada aquí, para no depender del `sin()` en coma flotante de cada CPU.
const TABLA_SENO: Array[int] = [
	0, 175, 349, 523, 698, 872, 1045, 1219, 1392, 1564,
	1736, 1908, 2079, 2250, 2419, 2588, 2756, 2924, 3090, 3256,
	3420, 3584, 3746, 3907, 4067, 4226, 4384, 4540, 4695, 4848,
	5000, 5150, 5299, 5446, 5592, 5736, 5878, 6018, 6157, 6293,
	6428, 6561, 6691, 6820, 6947, 7071, 7193, 7314, 7431, 7547,
	7660, 7771, 7880, 7986, 8090, 8192, 8290, 8387, 8480, 8572,
	8660, 8746, 8829, 8910, 8988, 9063, 9135, 9205, 9272, 9336,
	9397, 9455, 9511, 9563, 9613, 9659, 9703, 9744, 9781, 9816,
	9848, 9877, 9903, 9925, 9945, 9962, 9976, 9986, 9994, 9998,
	10000,
]


## Seno de un ángulo entero en grados (cualquier valor), × 10000.
static func seno(grados: int) -> int:
	var g: int = grados % 360
	if g < 0:
		g += 360
	if g <= 90:
		return TABLA_SENO[g]
	if g <= 180:
		return TABLA_SENO[180 - g]
	if g <= 270:
		return -TABLA_SENO[g - 180]
	return -TABLA_SENO[360 - g]


## Coseno de un ángulo entero en grados, × 10000.
static func coseno(grados: int) -> int:
	return seno(grados + 90)


## Raíz cuadrada entera (parte entera de √n) por el método de Newton.
static func raiz(n: int) -> int:
	if n <= 0:
		return 0
	var x: int = n
	var y: int = (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


## Limita un entero al rango [minimo, maximo].
static func limitar(v: int, minimo: int, maximo: int) -> int:
	if v < minimo:
		return minimo
	if v > maximo:
		return maximo
	return v


## Valor absoluto entero.
static func absoluto(v: int) -> int:
	return -v if v < 0 else v


## Suaviza t (0..1000) con la curva 3t² − 2t³, también en 0..1000.
## Se usa para interpolar el ruido del terreno sin escalones.
static func suavizar(t: int) -> int:
	return t * t * (3000 - 2 * t) / 1000000


## Un paso del hash FNV-1a de 32 bits. Se usa para comparar estados (pruebas de
## repetición y, en el hito 3, cliente contra servidor).
static func hash_mezclar(h: int, valor: int) -> int:
	var v: int = valor & 0xFFFFFFFF
	# Se mezclan los 4 bytes del valor, uno a uno, como en FNV-1a.
	for i in 4:
		h = h ^ ((v >> (i * 8)) & 0xFF)
		h = (h * 16777619) & 0xFFFFFFFF
	return h


## Valor inicial del hash FNV-1a de 32 bits.
const HASH_INICIAL: int = 2166136261
