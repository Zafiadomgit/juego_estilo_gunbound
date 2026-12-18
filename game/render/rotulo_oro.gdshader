shader_type canvas_item;
// Oro antiguo para el rótulo «LUMEN» de la intro: degradado vertical con bisel
// (claro arriba, bronce en el centro, reflejo cálido abajo), pátina de desgaste y
// un brillo que recorre las letras. Se aplica al texto (la forma la da la fuente).

uniform float y_arriba = 0.0;
uniform float y_abajo = 100.0;
// Posición x del brillo (en coordenadas locales). Muy negativa = sin brillo.
uniform float brillo_x = -10000.0;
uniform float brillo_ancho = 60.0;
uniform float escala_patina = 1.8;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 degradado(float k) {
	vec3 c0 = vec3(1.0, 0.953, 0.784);    // #fff3c8
	vec3 c1 = vec3(0.945, 0.788, 0.416);  // #f1c96a
	vec3 c2 = vec3(0.659, 0.439, 0.122);  // #a8701f
	vec3 c3 = vec3(0.851, 0.643, 0.278);  // #d9a447
	vec3 c4 = vec3(0.965, 0.863, 0.580);  // #f6dc94
	if (k < 0.28) return mix(c0, c1, k / 0.28);
	if (k < 0.5) return mix(c1, c2, (k - 0.28) / 0.22);
	if (k < 0.62) return mix(c2, c3, (k - 0.5) / 0.12);
	return mix(c3, c4, (k - 0.62) / 0.38);
}

void fragment() {
	float alfa = texture(TEXTURE, UV).a * COLOR.a;
	float k = clamp((local.y - y_arriba) / (y_abajo - y_arriba), 0.0, 1.0);
	vec3 oro = degradado(k);
	// Pátina: motas oscuras fijas (semilla = posición), como en Fendaria.
	vec2 celda = floor(local / escala_patina);
	float mota = step(0.9, hash(celda)) * (0.12 + 0.28 * hash(celda + 7.0));
	oro = mix(oro, vec3(0.235, 0.125, 0.031), mota);
	// Brillo que pasa de izquierda a derecha.
	float b = 1.0 - smoothstep(0.0, brillo_ancho, abs(local.x - brillo_x));
	oro += vec3(1.0, 0.98, 0.88) * b * 0.8;
	COLOR = vec4(oro, alfa);
}
