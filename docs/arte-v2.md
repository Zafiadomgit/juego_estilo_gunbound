# Pase de arte v2: que deje de parecer "hecho con IA"

Petición: *"El estilo visual todavía se ve muy 'IA': prioriza que el arte deje de parecer generado por IA, dentro del estilo B con la luz de A ya elegido."*

Todo sigue **dibujado por código** (formas vectoriales y shaders). No se añadió ninguna imagen ni nada generado con IA.

## Diagnóstico: por qué se veía "IA"

| Síntoma | Por qué delata | Arreglo |
|---|---|---|
| Estratos de roca en ondas seno perfectas y regulares | Las capas son demasiado uniformes; nadie las dibuja así | Bandas irregulares con ruido, losas (Voronoi) y grietas solo de vez en cuando |
| Nubes hechas de círculos pegados | Es el "clip-art" genérico de siempre | Siluetas poligonales con bultos, sombra abajo, luz arriba y un borde iluminado |
| Cielo en degradado suave | Liso, sin intención | Bandas de color posterizadas y onduladas (como en una ilustración plana) |
| Islas vacías, sin nada encima | El mundo no parece habitado | Decorado por bioma: árboles, matas, flores, rocas, columnas, troncos secos, humo, cristales y setas. Caen si se destruye el suelo |
| Sin dirección de luz | Todo plano, como un "render" genérico | Sol fijo arriba a la derecha: el terreno, los personajes y las nubes se iluminan por ese lado y se oscurecen por el otro |
| Contorno igual en todas partes | Trazo mecánico | Contorno más grueso abajo (el peso cae), más fino donde da la luz |
| Personajes hechos de círculos planos | Parecían "iconos" | Sombreado en dos tonos (cel shading) hacia la luz, facetas, ceja y cañones de metal/latón que ya no tapan la cara |
| Fondo de islas lejanas como "agujeros" claros | Rompía la profundidad | Siluetas que se funden con el color del cielo a su altura, con estalactitas y árboles |
| Imagen "demasiado limpia" | La perfección digital es lo que más delata | Viñeta cálida, grano fino de 3 px, hierba en el borde, raíces colgando, rayos de sol |

## Qué cambió (archivos)

- `game/render/terreno.gdshader`: reescrito. Luz direccional, contorno variable, estratos con ruido, losas, grietas escasas, sombra de "barriga", vetas de gema, briznas de hierba y raíces colgantes.
- `game/render/fondo.gd`: reescrito. Cielo en bandas, sol con halo y rayos, nubes poligonales, 3 capas de islas lejanas en silueta y bruma ondulada.
- `game/render/decorado.gd` (nuevo): coloca el decorado en el suelo plano, lejos de los puntos de aparición, y lo hace caer cuando desaparece el suelo.
- `game/render/acabado.gd` y `acabado.gdshader` (nuevos): viñeta y grano encima del juego y del menú (debajo del HUD).
- `game/render/dibujo_personajes.gd`: sombreado de dos tonos según la luz (también cuando el personaje mira al otro lado), nuevos colores de metal y latón, y cañones recolocados.
- `game/render/camara.gd`: zoom de 0.95 a 1.08 para que se lean mejor los detalles.
- `game/data/mapas/*.json`: colores más oscuros para las islas lejanas.

La simulación no cambió: las 27 pruebas siguen pasando y el vector de referencia es el mismo.

## Capturas

- Antes y después: `docs/arte/arte-v2/antes-despues-*.png`
- Después: `docs/arte/arte-v2/01-inicio.png`, `03-personaje.png`, `07-ceniza-apuntando.png`, `10-cristal-muro.png`, `11-pradera-ia-pensando.png`

## Pendiente para un siguiente pase

- Animación secundaria: hierba y árboles que se mecen con el viento del turno.
- Ilustraciones de retrato a mano para las tarjetas de selección.
- Revisar el color del cielo de Cañón de ceniza, que satura un poco el HUD.
