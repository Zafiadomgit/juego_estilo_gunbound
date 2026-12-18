// Acabado final de la imagen (por encima del mundo y por debajo del HUD):
//   - Viñeta cálida muy suave en los bordes, como la luz de una ilustración.
//   - Grano de papel fijo (no parpadea), para quitar el aspecto de "relleno digital".
shader_type canvas_item;

uniform vec4 color_vineta : source_color = vec4(0.30, 0.18, 0.16, 1.0);
uniform float fuerza_vineta = 0.22;
uniform float fuerza_grano = 0.016;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = (uv - 0.5) * vec2(1.0, 0.8);
	float v = smoothstep(0.3, 0.75, length(d)) * fuerza_vineta;
	// Grano: ruido por bloques de 3 px de pantalla, centrado en 0.
	float g = (hash2(floor(FRAGCOORD.xy / 3.0)) - 0.5) * fuerza_grano;
	// Mezcla de las dos capas: viñeta (color cálido) y grano (blanco o negro).
	vec3 grano = vec3(g > 0.0 ? 1.0 : 0.0);
	float alfa = v + abs(g);
	vec3 rgb = (color_vineta.rgb * v + grano * abs(g)) / max(alfa, 0.0001);
	COLOR = vec4(rgb, alfa);
}
