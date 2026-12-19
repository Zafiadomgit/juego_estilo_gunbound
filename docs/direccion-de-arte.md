# Dirección de arte de Fendaria: Skyfire (aprobada el 2026-12-19)

**Decisión del 19 dic 2026:** el estilo de la hoja de concepto de Brasa ([`arte/rediseno/01-brasa-hoja.jpg`](arte/rediseno/01-brasa-hoja.jpg)) es el estilo de **todo el juego**: personajes, fondos, cielo, terreno, decorado, efectos e interfaz ilustrada. Sustituye al dibujo por código (círculos, tubos y formas planas), que ya no se usa para nada visible salvo la interfaz de botones y barras.

Referencias fijas, por orden de prioridad:
1. Las 5 hojas de concepto de campeones en [`arte/rediseno/`](arte/rediseno/) (`01` a `05`), con sus [fichas](arte/rediseno/fichas-campeones.md) y los prompts usados en `arte/rediseno/prompts/`.
2. La escena "estilo B" ([`arte/hito0/estilo-B-vectorial.png`](arte/hito0/estilo-B-vectorial.png)): islas flotantes, luz y nubes.

## 1. Reglas generales (valen para todo)

- **Técnica:** ilustración 2D pintada a mano y estilizada. Formas grandes y claras, pincelada visible pero limpia, bordes de forma nítidos.
- **Luz:** sol cálido fijo **arriba a la derecha**. Lado iluminado cálido (crema/oro), lado de sombra frío (azul gris). Nunca luz plana.
- **Contorno:** oscuro y solo en la silueta exterior, más grueso abajo. Dentro de la figura no hay líneas: el volumen lo dan las manchas de luz y sombra.
- **Formas:** facetadas y un poco irregulares. Nada de círculos perfectos, líneas rectas de regla ni simetría total.
- **Detalle:** mucho en los puntos focales (cara, arma, grietas de lava) y poco en el resto. El ruido uniforme es lo que hace que algo parezca "IA".
- **Saturación por capas:** primer plano jugable con más contraste y saturación; plano medio menos; fondo apagado hacia el color del cielo.
- **Acento común:** el coral `#E8705A` aparece en cada campeón (estandarte, pañuelo, lazo o caparazón) y en la interfaz.
- **Prohibido:** brillo de plástico 3D, piel o metal con aspecto "airbrush", texto dentro de las imágenes, caras de mascota genérica, chibi.

## 2. Cielo

- Degradado pintado en **bandas suaves** con pinceladas horizontales, no un degradado digital liso.
- Sol grande y blando, color crema `#F3E4CB`, con halo y 3 o 4 rayos diagonales suaves.
- Nubes de cúmulo pintadas por masas: base plana en sombra azul gris, cima iluminada crema, borde con luz de oro. Nunca círculos pegados.
- Mar de nubes abajo, que tapa la base de las islas y da sensación de altura.
- Por bioma: Pradera flotante = azul cielo `#5EA3B9` a `#9FCAD3`; Cañón de ceniza = coral a violeta con sol rojo bajo; Bosque de cristal = azul profundo con estrellas y una luna fría.

## 3. Fondos (islas lejanas y plano medio)

- 3 capas de parallax: islas muy lejanas (casi del color del cielo), islas medias con cascadas y ruinas, y una capa cercana sin contorno.
- Islas con forma de **punta de roca invertida**, facetada, con hierba y musgo arriba, raíces y lianas colgando, cascadas que caen al vacío.
- Elementos de mundo: torres y ruinas de piedra clara, columnas rotas, pinos estilizados, arcos de piedra. Siempre pequeños y lejanos.
- El fondo nunca compite con un proyectil: menos contraste y nada de blancos puros.

## 4. Terreno jugable (el piso que se destruye)

- **Superficie:** franja de hierba pintada con mechones irregulares que sobresalen del borde y alguna flor pequeña.
- **Roca interior:** bloques facetados como los de Brasa, en `#675951` con sombra `#383C3A`, con vetas y algún cristal o raíz incrustado. Sin estratos en ondas perfectas.
- **Barriga de la isla:** se oscurece hacia abajo, con raíces y piedras sueltas colgando.
- **Borde de cráter:** al rojo con `#FF7A1A` al impactar y se enfría a roca oscura en 1,5 s; escombros facetados que caen al vacío.
- Técnica en el motor: textura pintada que se repite (tileable) + la máscara de destrucción que ya existe. El borde del cráter lo dibuja un shader con esta paleta.

## 5. Detalles y decorado

- Por bioma, un juego de piezas sueltas pintadas en el mismo estilo: matas, flores, rocas, troncos, columnas rotas, estandartes coral, setas (Pradera); rocas volcánicas, humo, huesos de piedra, braseros (Ceniza); cristales turquesa y lavanda, setas luminosas, faroles (Cristal).
- Cada pieza con su sombra de contacto y luz desde la derecha. Caen si se destruye el suelo, como ahora.

## 6. Efectos de habilidades

Reglas: el proyectil es **lo más brillante de la pantalla**; los efectos son formas pintadas grandes y legibles (llamas en lenguas, humo en bolas facetadas, chispas como estrellas de 4 puntas), con pocas partículas y bien elegidas. Las ultis añaden el destello violeta que ya usa el juego.

| Campeón | Disparo | Especial | Ulti |
|---|---|---|---|
| Brasa | Roca fundida facetada con estela de fuego y humo | Lluvia de brasas: 3 brasas pequeñas | Meteoro: roca enorme con cola de fuego y cráter al rojo |
| Cirro | Dardo de plumas blancas con remolino de viento pálido | Ráfaga: abanico de líneas de viento que empuja | Ojo del huracán: remolino violeta que avanza recto y estalla en huracán |
| Raíz | Semilla-taladro ámbar que gira y levanta tierra | Muro de raíces que brota del suelo | Bosque taladro: 3 semillas que revientan en raíces y tierra |
| Lumen | Chispa amarilla que rebota con estela | Destello: teletransporte con estallido de luz | Supernova: estrella blanca y violeta que rebota y estalla |
| Coral | Perla blanca pesada con brillo de nácar | Racimo de esporas que se abre en lo alto | Marea de perlas: lluvia de perlas con impactos en cadena |

## 7. Interfaz

- Se mantiene la interfaz crema y coral con Fredoka. Los retratos de las tarjetas pasan a ser **ilustraciones de busto** en este estilo, con el fondo del bioma favorito de cada campeón.

## 8. Piezas que faltan y costo estimado (ElevenLabs)

Costo real medido hoy con gpt-image-2.5-sunburst, 2K, calidad alta: **259 créditos** por imagen con una referencia y **380** con dos referencias (la de estilo + una hoja aprobada, que es lo que da coherencia).

| # | Pieza | Imágenes | Créditos aprox. |
|---|---|---|---|
| 1 | Hoja final de Brasa corregida (perfil real, mortero más corto) | 1 | 380 |
| 2 | Retratos de busto para las tarjetas de selección | 5 | 1.900 |
| 3 | Fondos por bioma (cielo + islas lejanas, para separar en capas) | 3 | 1.140 |
| 4 | Hoja de terreno por bioma (hierba, roca interior, barriga, borde de cráter) | 3 | 1.140 |
| 5 | Hoja de decorado por bioma | 3 | 1.140 |
| 6 | Hoja de efectos: proyectiles, explosiones y ultis | 5 | 1.900 |
| 7 | ~~Poses de juego por campeón con fondo transparente~~ **Hechas el 19 dic** (1.295 créditos): `arte/rediseno/poses/` | 5 | ~~1.900~~ |
| 8 | Icono de la app 512 px y gráfico destacado 1024×500 de Google Play | 2 | 760 |
| | **Total imágenes pendientes** | **22** | **≈8.360** |
| 9 | Rehacer las 5 cinemáticas de ultis (Seedance 2.5 Flash, 480p, 5 s) | 5 | ≈12.780 (lo que costaron hoy) |

Con lo que queda este mes (unos 15.000 tras las hojas de hoy) caben todas las imágenes, pero **no** imágenes + cinemáticas. Recomendación: imágenes este mes, cinemáticas el mes próximo con los créditos nuevos y usando las poses del punto 7 como referencia.

## 9. Cómo pasar a los campeones al juego

1. Con la pose de juego (punto 7) sobre fondo transparente, se recorta cada campeón en **capas**: cuerpo, cabeza, arma, y piezas que se mueven (vela de Cirro, alas de Lumen, pinzas de Coral, estandarte de Brasa, arbolito de Raíz).
2. En Godot se monta cada capa como `Sprite2D` con un esqueleto simple (`Skeleton2D` o `AnimationPlayer` con rotaciones), para la respiración, el retroceso del arma, el squash & stretch y el golpe. Esto da animación fluida sin dibujar cada fotograma.
3. Tamaño: exportar a 512 px de alto por campeón (se ve nítido en pantallas 1080p a 1/6 del alto) y un atlas por campeón.
4. Lo que hay en `game/render/dibujo_personajes.gd` se sustituye por estas escenas; la simulación no cambia (radio del cuerpo y altura del centro siguen en los JSON).
5. Registrar cada imagen en [`ASSETS.md`](../ASSETS.md) con herramienta, plan y fecha (el plan Starter de ElevenLabs da licencia comercial) y hacer un retoque humano encima antes de publicar, por el tema del copyright de las imágenes hechas solo con IA.
