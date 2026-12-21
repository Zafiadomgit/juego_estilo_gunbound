// Shader del terreno destructible, estilo pintado a mano (docs/direccion-de-arte.md §4).
//
// La máscara es la de la simulación (1 = sólido, 0 = vacío). Con ella se pinta, como
// lo haría un ilustrador:
//   - Roca en bloques facetados (como los de Brasa): cada bloque es una cara plana
//     que recibe más o menos luz del sol (arriba a la derecha), con juntas oscuras.
//   - Pincelada: grano diagonal y manchas grandes de tono, nada de estratos en onda.
//   - Hierba pintada con mechones irregulares que sobresalen y alguna flor.
//   - La barriga de la isla se oscurece hacia abajo; cuelgan raíces y piedras.
//   - Detalle por bioma: raíces (pradera), grietas de magma (ceniza), cristales
//     turquesa y lavanda (cristal).
//   - Borde de cráter al rojo que se enfría a roca oscura en 1,5 s.
//   - Contorno oscuro suave, solo abajo y en los lados en sombra.
// Los cráteres y muros heredan el acabado porque todo sale de la máscara.
//
// Desde v0.6.0, si hay textura pintada del bioma (`con_textura`), la roca sale de
// ella (se repite sin costuras) en lugar de los bloques por código; la hierba, la
// barriga, el borde de luz, los cráteres y el contorno siguen siendo del shader.
shader_type canvas_item;

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec4 color_musgo : source_color = vec4(0.498, 0.690, 0.290, 1.0);
uniform vec4 color_musgo_claro : source_color = vec4(0.659, 0.808, 0.408, 1.0);
uniform vec4 color_roca : source_color = vec4(0.404, 0.349, 0.318, 1.0);
uniform vec4 color_roca_clara : source_color = vec4(0.522, 0.455, 0.408, 1.0);
uniform vec4 color_sombra : source_color = vec4(0.220, 0.235, 0.227, 1.0);
uniform vec4 color_veta : source_color = vec4(1.0, 0.478, 0.102, 1.0);
uniform vec4 color_luz : source_color = vec4(0.953, 0.894, 0.796, 1.0);
uniform vec4 color_tinta : source_color = vec4(0.169, 0.184, 0.180, 1.0);
uniform vec4 color_flor : source_color = vec4(0.910, 0.439, 0.353, 1.0);
uniform float veta_fuerza = 0.6;
// 0 = pradera (raíces y flores), 1 = ceniza (magma), 2 = cristal.
uniform int bioma = 0;
// Cráteres recientes: x, y, radio (px del mapa) y edad en segundos.
uniform vec4 crateres[8];
// Roca pintada del bioma (assets/mapas/<bioma>/roca.png) y cuántos px del mapa ocupa.
uniform sampler2D textura_roca : source_color, filter_linear_mipmap, repeat_enable;
uniform bool con_textura = false;
uniform float tam_textura = 230.0;

float solido(vec2 uv) {
	return step(0.5, texture(mascara, uv).r);
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
			mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ruido1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

// Bloques facetados (Voronoi): x = distancia a la junta, y = id del bloque,
// zw = vector desde el centro del bloque (para la inclinación de la cara).
vec4 bloques(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	vec2 rel = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 punto = c + vec2(hash2(i + c), hash2(i + c + 17.0)) * 0.8 + 0.1;
			float d = length(punto - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash2(i + c + 3.0);
				rel = f - punto;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec4(d2 - d1, id, rel);
}

// 1 si el punto está en un cráter reciente (sin hierba: la explosión la quemó).
float en_crater(vec2 mundo) {
	float q = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 cr = crateres[i];
		if (cr.z > 0.0 && length(mundo - cr.xy) < cr.z + 6.0) {
			q = 1.0;
		}
	}
	return q;
}


// --- Sólido ---
vec3 pintar_solido(vec2 uv, vec2 px, vec2 mundo) {
	float arriba = 18.0;
	for (int k = 1; k <= 17; k++) {
		if (solido(uv - vec2(0.0, float(k) * px.y)) < 0.5) {
			arriba = float(k);
			break;
		}
	}
	float arriba_lejos = arriba;
	if (arriba >= 18.0) {
		arriba_lejos = 120.0;
		for (int k = 24; k <= 120; k += 12) {
			if (solido(uv - vec2(0.0, float(k) * px.y)) < 0.5) {
				arriba_lejos = float(k);
				break;
			}
		}
	}
	float abajo = 44.0;
	for (int k = 1; k <= 44; k += 3) {
		if (solido(uv + vec2(0.0, float(k) * px.y)) < 0.5) {
			abajo = float(k);
			break;
		}
	}
	// Luz direccional: aire hacia el sol (arriba a la derecha) o hacia el lado contrario.
	float hacia_luz = 0.0;
	float contra_luz = 0.0;
	for (int k = 1; k <= 4; k++) {
		float d = float(k) * 1.5;
		hacia_luz = max(hacia_luz, (1.0 - solido(uv + vec2(d * px.x, -d * px.y))) * (5.0 - float(k)));
		contra_luz = max(contra_luz, (1.0 - solido(uv + vec2(-d * px.x, d * px.y))) * (5.0 - float(k)));
	}

	// Bloques facetados: cada cara tiene su inclinación y recibe la luz según ella.
	vec2 escala = vec2(44.0, 30.0);
	vec4 b = bloques(mundo / escala);
	float giro = b.y * 6.2831;
	vec3 normal = normalize(vec3(cos(giro) * 0.7 + b.z * 0.9, sin(giro) * 0.7 + b.w * 0.9, 1.0));
	vec3 luz = normalize(vec3(0.55, -0.65, 0.75));
	float sombreado = dot(normal, luz);
	// Tres tonos con transición corta: se lee como pintado por planos.
	float tono = smoothstep(0.35, 0.55, sombreado) * 0.5 + smoothstep(0.7, 0.85, sombreado) * 0.5;
	vec3 c = mix(mix(color_sombra.rgb, color_roca.rgb, 0.55), color_roca.rgb, smoothstep(0.0, 0.5, tono));
	c = mix(c, color_roca_clara.rgb, smoothstep(0.5, 1.0, tono));
	// Juntas entre bloques: oscuras, con un hilo de luz en el lado que mira al sol.
	// Bisel: cada bloque se aclara hacia su borde de arriba a la derecha.
	c *= 0.9 + 0.22 * clamp(dot(b.zw, vec2(0.6, -0.8)) + 0.4, 0.0, 1.0);
	// Juntas: no todas se marcan (un pintor no repasa cada piedra).
	float junta = 1.0 - smoothstep(0.02, 0.07, b.x);
	float marca = 0.35 + 0.45 * ruido(mundo * 0.03);
	c = mix(c, color_sombra.rgb, junta * marca);
	// Manchas grandes de tono y pincelada diagonal.
	float mancha = ruido(mundo * 0.012);
	c *= 0.9 + 0.2 * mancha;
	vec2 diag = vec2(mundo.x + mundo.y, mundo.x - mundo.y) * 0.7071;
	float pincel = ruido(diag * vec2(0.04, 0.3)) * 0.6 + ruido(diag * vec2(0.09, 0.7)) * 0.4;
	c *= 0.9 + 0.2 * pincel;

	// Roca pintada: sustituye a los bloques por código (y a sus detalles de bioma).
	if (con_textura) {
		c = texture(textura_roca, mundo / tam_textura).rgb;
		if (bioma == 1) {
			// La lava pintada late despacio.
			float lava = smoothstep(0.25, 0.5, c.r - c.b) * smoothstep(0.55, 0.8, c.r);
			c *= 1.0 + lava * 0.25 * sin(TIME * 2.0 + mundo.x * 0.02);
		} else if (bioma == 2) {
			// Los cristales pintados brillan un poco.
			float brillo = smoothstep(0.15, 0.35, c.b - c.r) * smoothstep(0.5, 0.8, c.b);
			c *= 1.0 + brillo * 0.2 * sin(TIME * 1.5 + mundo.y * 0.03);
		}
	}
	// Profundidad: la barriga se oscurece hacia abajo y la roca honda es más fría.
	float barriga = 1.0 - smoothstep(2.0, 42.0, abajo);
	c = mix(c, color_sombra.rgb * 0.85, barriga * 0.6);
	c = mix(c, color_sombra.rgb, smoothstep(30.0, 120.0, arriba_lejos) * 0.25);

	// Detalle de bioma en lo hondo.
	float hondo = step(14.0, arriba_lejos) * step(8.0, abajo);
	if (con_textura) {
		// Nada: la textura ya trae sus vetas, cristales o raíces.
	} else if (bioma == 1) {
		// Grietas de magma por algunas juntas: brillan y laten despacio.
		float grieta = (1.0 - smoothstep(0.02, 0.06, b.x)) * step(0.8, hash2(floor(mundo / escala * 0.5)));
		float pulso = 0.75 + 0.25 * sin(TIME * 2.0 + b.y * 6.0);
		c = mix(c, color_veta.rgb, grieta * hondo * min(veta_fuerza, 1.0) * pulso);
	} else if (bioma == 2) {
		// Cristales incrustados: rombos turquesa con una cara clara.
		vec2 celda = floor(mundo / 36.0);
		vec2 centro = (celda + 0.2 + vec2(hash2(celda), hash2(celda + 5.0)) * 0.6) * 36.0;
		vec2 dg = mundo - centro;
		float rombo = abs(dg.x) / 5.0 + abs(dg.y) / 8.0;
		if (rombo < 1.0 && hash2(celda + 9.0) > 1.0 - 0.45 * veta_fuerza && hondo > 0.5) {
			c = mix(color_veta.rgb, color_luz.rgb, step(0.0, dg.x) * 0.45 + step(dg.y, 0.0) * 0.15);
		}
	} else {
		// Pradera: raíces finas dentro de la tierra y alguna piedra clara.
		float raiz = abs(sin(mundo.x * 0.045 + ruido1(mundo.y * 0.05) * 4.0) * 30.0 - mod(mundo.y, 60.0) + 15.0);
		float hay_raiz = step(raiz, 1.1) * step(0.7, hash1(floor(mundo.x / 60.0) + floor(mundo.y / 60.0) * 7.0));
		c = mix(c, mix(color_sombra.rgb, color_roca.rgb, 0.5), hay_raiz * step(arriba, 60.0) * 0.8);
		vec2 celda = floor(mundo / 40.0);
		vec2 centro = (celda + vec2(hash2(celda), hash2(celda + 5.0))) * 40.0;
		vec2 dg = (mundo - centro) / vec2(5.0, 3.5);
		if (dot(dg, dg) < 1.0 && hash2(celda + 9.0) > 1.0 - 0.3 * veta_fuerza && hondo > 0.5) {
			c = mix(color_roca_clara.rgb, color_luz.rgb, 0.25 + step(0.0, dg.x) * 0.2 - step(0.0, dg.y) * 0.2);
		}
	}

	// Hierba pintada encima: grosor irregular, luz arriba, borde de abajo en "gotas".
	float grosor = 7.0 + ruido1(mundo.x * 0.05) * 5.0 + step(0.72, hash1(floor(mundo.x / 5.0))) * 3.0;
	if (bioma == 1) {
		grosor = 3.0 + ruido1(mundo.x * 0.08) * 3.0;
	}
	// En los cráteres recientes no hay hierba: la explosión la ha quemado.
	float quemado = en_crater(mundo);
	if (arriba <= grosor && quemado < 0.5) {
		float k = arriba / grosor;
		vec3 hierba = mix(color_musgo_claro.rgb, color_musgo.rgb, smoothstep(0.15, 0.7, k));
		// Trazos verticales de pincel dentro de la hierba.
		hierba *= 0.92 + 0.16 * hash1(floor(mundo.x / 2.0) + floor(arriba / 3.0) * 13.0);
		c = mix(hierba, color_musgo.rgb * 0.75, smoothstep(0.8, 1.0, k));
	} else if (arriba <= grosor + 3.0 && quemado < 0.5) {
		c = mix(c, color_sombra.rgb, 0.4);
	}
	// Borde que mira al sol: luz cálida.
	if (hacia_luz > 2.5 && arriba > 2.0) {
		c = mix(c, color_luz.rgb, 0.3);
	}
	// Lados en sombra: algo más oscuros.
	c = mix(c, color_sombra.rgb, step(1.5, contra_luz) * 0.3);

	// Cráteres: borde al rojo que se enfría, y chamuscado que queda.
	for (int i = 0; i < 8; i++) {
		vec4 cr = crateres[i];
		if (cr.z <= 0.0) {
			continue;
		}
		float d = length(mundo - cr.xy) - cr.z;
		if (d > 10.0) {
			continue;
		}
		float cerca = 1.0 - smoothstep(0.0, 10.0, d);
		float calor = clamp(1.0 - cr.w / 1.5, 0.0, 1.0);
		vec3 rojo = mix(vec3(1.0, 0.478, 0.102), vec3(1.0, 0.83, 0.36), calor * cerca);
		c = mix(c, color_sombra.rgb * 0.8, cerca * 0.45);
		c = mix(c, rojo, cerca * calor * calor);
	}

	// Contorno oscuro suave: fino arriba (solo si hay hierba no se pinta), más
	// marcado abajo y en los lados.
	float borde_abajo = 1.0 - solido(uv + vec2(0.0, 2.0 * px.y));
	float borde_lados = 2.0 - solido(uv + vec2(2.0 * px.x, 0.0)) - solido(uv - vec2(2.0 * px.x, 0.0));
	float borde = max(borde_abajo, min(borde_lados, 1.0) * (1.0 - step(arriba, grosor)));
	c = mix(c, color_tinta.rgb, borde * 0.7);
	return c;
}


void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 mundo = UV / px;
	vec4 salida = vec4(0.0);

	if (solido(UV) < 0.5) {
		// --- Aire: mechones de hierba encima, raíces y piedras colgando debajo ---
		float suelo = 0.0;
		for (int k = 1; k <= 9; k++) {
			if (solido(UV + vec2(0.0, float(k) * px.y)) > 0.5) {
				suelo = float(k);
				break;
			}
		}
		if (suelo > 0.0 && bioma != 1 && en_crater(mundo) < 0.5) {
			// Mechones: hojas finas que se afilan, agrupadas en matas irregulares.
			float mata = ruido1(mundo.x * 0.07);
			float hoja = floor(mundo.x / 2.0);
			float inclina = (hash1(hoja + 3.0) - 0.5) * 2.0;
			float x_hoja = mundo.x + inclina * suelo * 0.5;
			float alto = floor(hash1(floor(x_hoja / 2.0)) * 8.0 * mata * mata + mata * 2.5);
			if (suelo <= alto) {
				float k = suelo / max(alto, 1.0);
				vec3 c = mix(color_musgo.rgb, color_musgo_claro.rgb, k);
				salida = vec4(c, 1.0 - step(0.85, k) * 0.4);
				// Flores pequeñas en lo alto de algunos mechones (pradera).
				if (bioma == 0 && suelo >= alto - 1.5 && hash1(floor(mundo.x / 6.0) + 40.0) > 0.93) {
					salida = vec4(hash1(floor(mundo.x / 6.0)) > 0.5 ? color_flor.rgb : color_luz.rgb, 1.0);
				}
			}
		} else if (suelo > 0.0 && suelo <= 2.0 && bioma == 1) {
			// Ceniza: costra irregular de 1-2 px.
			if (hash1(floor(mundo.x / 3.0)) > 0.55) {
				salida = vec4(color_musgo.rgb, 1.0);
			}
		} else {
			float techo = 0.0;
			for (int k = 1; k <= 26; k += 2) {
				if (solido(UV - vec2(0.0, float(k) * px.y)) > 0.5) {
					techo = float(k);
					break;
				}
			}
			if (techo > 0.0) {
				float hilo = floor((mundo.x + sin(mundo.y * 0.22) * 1.5) / 3.0);
				float largo = hash1(hilo + 91.0) * 24.0;
				if (bioma == 2) {
					// Cristales que cuelgan: puntas de diamante.
					float col = floor(mundo.x / 14.0);
					float alto_c = 6.0 + hash1(col + 5.0) * 16.0;
					float cx = (col + 0.5) * 14.0;
					float ancho = (1.0 - techo / alto_c) * 5.0;
					if (hash1(col) > 0.6 && techo < alto_c && abs(mundo.x - cx) < ancho) {
						float lado = step(cx, mundo.x);
						salida = vec4(mix(color_veta.rgb, color_luz.rgb, 0.3 + lado * 0.3), 0.9);
					}
				} else if (hash1(hilo) > 0.8 && techo < largo) {
					// Raíces: hilos de 2 px que ondulan.
					salida = vec4(mix(color_sombra.rgb, color_roca.rgb, 0.4), 1.0);
				} else {
					// Piedras sueltas colgando de una raíz.
					float col = floor(mundo.x / 20.0);
					float py = 10.0 + hash1(col + 2.0) * 14.0;
					float cx = (col + 0.5) * 20.0;
					float d = length(vec2(mundo.x - cx, (techo - py) * 0.8));
					if (hash1(col + 7.0) > 0.75 && (d < 3.2 || (abs(mundo.x - cx) < 0.8 && techo < py))) {
						salida = vec4(mix(color_roca.rgb, color_sombra.rgb, step(mundo.x, cx) * 0.5), 1.0);
					}
				}
			}
		}
		COLOR = salida;
	} else {
		COLOR = vec4(pintar_solido(UV, px, mundo), 1.0);
	}
}
