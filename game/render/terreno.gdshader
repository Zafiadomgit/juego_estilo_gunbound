// Shader del terreno destructible (estilo B vectorial con la luz de A).
//
// La máscara es la de la simulación (1 = sólido, 0 = vacío). A partir de ella se
// pinta, como lo haría un ilustrador con pocas tintas planas:
//   - Luz con dirección fija (el sol arriba a la derecha): borde iluminado en los
//     lados que miran al sol y sombra dura en los contrarios.
//   - Roca en estratos irregulares (no senoidales) y losas con grietas finas.
//   - Hierba con borde dentado y briznas sueltas que asoman por encima.
//   - Raíces que cuelgan bajo las islas.
//   - Contorno de tinta más grueso abajo que arriba (peso de línea).
// Todo se recalcula solo cuando cambia la máscara, así que los cráteres y muros
// heredan el mismo acabado sin trabajo extra.
shader_type canvas_item;

uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec4 color_musgo : source_color = vec4(0.498, 0.690, 0.290, 1.0);
uniform vec4 color_musgo_claro : source_color = vec4(0.659, 0.808, 0.408, 1.0);
uniform vec4 color_roca : source_color = vec4(0.404, 0.349, 0.318, 1.0);
uniform vec4 color_roca_clara : source_color = vec4(0.522, 0.455, 0.408, 1.0);
uniform vec4 color_sombra : source_color = vec4(0.220, 0.235, 0.227, 1.0);
uniform vec4 color_veta : source_color = vec4(1.0, 0.478, 0.102, 1.0);
// Color de la luz del sol del bioma (borde iluminado).
uniform vec4 color_luz : source_color = vec4(0.953, 0.894, 0.796, 1.0);
uniform vec4 color_tinta : source_color = vec4(0.169, 0.184, 0.180, 1.0);
// Intensidad de las vetas brillantes (magma o cristal): 0..1,5.
uniform float veta_fuerza = 0.6;

float solido(vec2 uv) {
	return step(0.5, texture(mascara, uv).r);
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruido de valor 1D suave (para bordes y estratos que no se repiten).
float ruido1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

// Celdas de Voronoi: devuelve (distancia al borde de la celda, id de la celda).
vec2 losas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 punto = c + vec2(hash2(i + c), hash2(i + c + 17.0)) * 0.8 + 0.1;
			float d = length(punto - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash2(i + c + 3.0);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 mundo = UV / px;
	vec4 salida = vec4(0.0);

	if (solido(UV) < 0.5) {
		// --- Aire: briznas de hierba sobre la superficie y raíces bajo la panza ---
		float suelo = 0.0;
		for (int k = 1; k <= 7; k++) {
			if (solido(UV + vec2(0.0, float(k) * px.y)) > 0.5) {
				suelo = float(k);
				break;
			}
		}
		if (suelo > 0.0) {
			// Briznas: columnas de 2 px con alturas al azar, agrupadas en matas.
			float columna = floor(mundo.x / 2.0);
			float mata = ruido1(mundo.x * 0.08);
			float alto = floor(hash1(columna) * 6.0 * mata + mata * 2.0);
			if (suelo <= alto) {
				vec3 c = suelo > alto - 1.5 ? color_musgo_claro.rgb : color_musgo.rgb;
				salida = vec4(c, 1.0);
			}
		} else {
			float techo = 0.0;
			for (int k = 1; k <= 18; k += 2) {
				if (solido(UV - vec2(0.0, float(k) * px.y)) > 0.5) {
					techo = float(k);
					break;
				}
			}
			if (techo > 0.0) {
				// Raíces: hilos de 2 px que ondulan, solo en algunas columnas.
				float hilo = floor((mundo.x + sin(mundo.y * 0.25) * 1.5) / 3.0);
				float largo = hash1(hilo + 91.0) * 18.0;
				if (hash1(hilo) > 0.82 && techo < largo) {
					salida = vec4(mix(color_sombra.rgb, color_roca.rgb, 0.35), 1.0);
				}
			}
		}
		COLOR = salida;
	} else {
		// --- Sólido ---
		float arriba = 15.0;
		for (int k = 1; k <= 14; k++) {
			if (solido(UV - vec2(0.0, float(k) * px.y)) < 0.5) {
				arriba = float(k);
				break;
			}
		}
		float abajo = 13.0;
		for (int k = 1; k <= 12; k++) {
			if (solido(UV + vec2(0.0, float(k) * px.y)) < 0.5) {
				abajo = float(k);
				break;
			}
		}
		// Luz direccional: ¿hay aire hacia el sol (arriba a la derecha) o al revés?
		float hacia_luz = 0.0;
		float contra_luz = 0.0;
		for (int k = 1; k <= 4; k++) {
			float d = float(k) * 1.5;
			hacia_luz = max(hacia_luz, (1.0 - solido(UV + vec2(d * px.x, -d * px.y))) * (5.0 - float(k)));
			contra_luz = max(contra_luz, (1.0 - solido(UV + vec2(-d * px.x, d * px.y))) * (5.0 - float(k)));
		}
		// Contorno: más fino arriba (2 px) y más grueso abajo y en los lados (3 px).
		float borde_fino = 4.0 - (solido(UV + vec2(2.0 * px.x, 0.0)) + solido(UV - vec2(2.0 * px.x, 0.0))
				+ solido(UV - vec2(0.0, 2.0 * px.y)) + solido(UV + vec2(0.0, 3.0 * px.y)));

		// Estratos: bandas planas cuyo grosor y ondulación cambian a lo largo del mapa.
		float onda = ruido1(mundo.x * 0.004) * 40.0 + ruido1(mundo.x * 0.021) * 9.0;
		float banda = floor((mundo.y + onda) / (18.0 + 10.0 * ruido1(mundo.y * 0.01)));
		float tono = hash1(banda);
		vec3 c = tono < 0.45 ? color_roca.rgb : (tono < 0.8 ? mix(color_roca.rgb, color_roca_clara.rgb, 0.55) : color_roca_clara.rgb);
		// Losas: algunas piedras con su propio tono y grietas finas entre ellas.
		vec2 l = losas(mundo / vec2(34.0, 22.0));
		if (l.y > 0.72) {
			c = mix(c, color_roca_clara.rgb, 0.35);
		} else if (l.y < 0.12) {
			c = mix(c, color_sombra.rgb, 0.25);
		}
		// Solo algunas grietas, y más cerca de la superficie: no una red por todas partes.
	float grieta = step(l.x, 0.04) * step(0.8, hash2(floor(mundo / 30.0)))
			* (1.0 - smoothstep(30.0, 90.0, arriba + abajo * 0.0));
		c = mix(c, color_sombra.rgb, grieta * 0.7);
		// Sombra dura de la panza (dos escalones, sin degradado).
		if (abajo <= 4.0) {
			c = mix(c, color_sombra.rgb, 0.6);
		} else if (abajo <= 10.0) {
			c = mix(c, color_sombra.rgb, 0.3);
		}
		// Sombra propia en los lados que no miran al sol.
		c = mix(c, color_sombra.rgb, step(1.5, contra_luz) * 0.35);
		// Vetas brillantes (magma o cristal) como gemas sueltas en lo profundo.
		vec2 celda = floor(mundo / 40.0);
		vec2 centro_gema = (celda + vec2(hash2(celda), hash2(celda + 5.0))) * 40.0;
		vec2 dg = abs(mundo - centro_gema);
		float gema = step(dg.x / 5.0 + dg.y / 3.0, 1.0) * step(1.0 - 0.3 * veta_fuerza, hash2(celda + 9.0));
		c = mix(c, color_veta.rgb, gema * step(16.0, arriba) * step(12.0, abajo) * min(veta_fuerza, 1.0));
		// Hierba: grosor variable y borde inferior en "gotas".
		float grosor = 6.0 + ruido1(mundo.x * 0.05) * 4.0
				+ step(0.7, hash1(floor(mundo.x / 4.0))) * 3.0;
		if (arriba <= grosor) {
			c = color_musgo.rgb;
			// Luz en la parte de arriba de la hierba.
			if (arriba <= 2.5) {
				c = color_musgo_claro.rgb;
			}
			// Sombra justo debajo del borde de la hierba.
		} else if (arriba <= grosor + 2.0) {
			c = mix(c, color_sombra.rgb, 0.45);
		}
		// Borde iluminado hacia el sol.
		if (hacia_luz > 2.5 && arriba > 2.5) {
			c = mix(c, color_luz.rgb, 0.35);
		}
		// Grano muy leve, para que no se vea plano de ordenador.
		c *= 0.97 + 0.06 * hash2(floor(mundo / 2.0));
		if (borde_fino > 0.5) {
			c = color_tinta.rgb;
		}
		COLOR = vec4(c, 1.0);
	}
}
