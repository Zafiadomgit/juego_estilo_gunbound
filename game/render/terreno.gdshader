// Shader del terreno destructible (estilo B vectorial).
// La textura es la máscara L8 de la simulación: 1 = sólido, 0 = vacío.
// A partir de ella se pinta: borde de césped arriba, roca con vetas en el
// interior, sombra en la panza de la isla y un contorno oscuro.
shader_type canvas_item;

// La misma máscara que TEXTURE, como uniform para poder leerla desde funciones.
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec4 color_musgo : source_color = vec4(0.498, 0.690, 0.290, 1.0);
uniform vec4 color_musgo_claro : source_color = vec4(0.659, 0.808, 0.408, 1.0);
uniform vec4 color_roca : source_color = vec4(0.404, 0.349, 0.318, 1.0);
uniform vec4 color_roca_clara : source_color = vec4(0.522, 0.455, 0.408, 1.0);
uniform vec4 color_sombra : source_color = vec4(0.220, 0.235, 0.227, 1.0);
uniform vec4 color_veta : source_color = vec4(1.0, 0.478, 0.102, 1.0);
// Intensidad de las vetas brillantes (magma o cristal) según el bioma: 0..1,5.
uniform float veta_fuerza = 0.6;

float solido(vec2 uv) {
	return step(0.5, texture(mascara, uv).r);
}

// Ruido barato para dar textura a la roca sin imágenes.
float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (solido(UV) < 0.5) {
		COLOR = vec4(0.0);
	} else {
		// Distancia (en píxeles) hasta el aire por arriba, hasta 14 px.
		float arriba = 15.0;
		for (int k = 1; k <= 14; k++) {
			if (solido(UV - vec2(0.0, float(k) * px.y)) < 0.5) {
				arriba = float(k);
				break;
			}
		}
		// Distancia hasta el aire por abajo (para la sombra de la panza), hasta 10 px.
		float abajo = 11.0;
		for (int k = 1; k <= 10; k++) {
			if (solido(UV + vec2(0.0, float(k) * px.y)) < 0.5) {
				abajo = float(k);
				break;
			}
		}
		// Contorno: algún vecino a 2 px está vacío.
		float borde = 4.0 - (solido(UV + vec2(2.0 * px.x, 0.0)) + solido(UV - vec2(2.0 * px.x, 0.0))
				+ solido(UV + vec2(0.0, 2.0 * px.y)) + solido(UV - vec2(0.0, 2.0 * px.y)));

		vec2 mundo = UV / px;
		// Roca: vetas horizontales suaves y un moteado leve.
		float vetas = smoothstep(0.35, 0.65, sin(mundo.y * 0.09 + sin(mundo.x * 0.013) * 2.0) * 0.5 + 0.5);
		vec3 c = mix(color_roca.rgb, color_roca_clara.rgb, vetas * 0.45);
		c *= 0.94 + 0.06 * ruido(floor(mundo / 3.0));
		// Oscurece hacia la panza.
		c = mix(c, color_sombra.rgb, (1.0 - smoothstep(0.0, 10.0, abajo)) * 0.55);
		// Vetas brillantes (magma o cristal) en lo profundo; su fuerza depende del bioma.
		float veta_magma = smoothstep(1.0 - 0.012 * veta_fuerza / 0.6, 1.0, sin(mundo.x * 0.031 + mundo.y * 0.017) * sin(mundo.y * 0.045));
		c = mix(c, color_veta.rgb, veta_magma * step(14.5, arriba) * step(10.5, abajo) * min(veta_fuerza, 1.0));
		// Césped: banda de 9 px con el borde superior más claro.
		if (arriba <= 9.0) {
			c = arriba <= 3.0 ? color_musgo_claro.rgb : color_musgo.rgb;
		} else if (arriba <= 11.0) {
			c = mix(c, color_sombra.rgb, 0.35);
		}
		if (borde > 0.5) {
			c = mix(c, color_sombra.rgb, arriba <= 9.0 ? 0.55 : 0.75);
		}
		COLOR = vec4(c, 1.0);
	}
}
