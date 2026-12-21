// Brillo que cruza el logo en diagonal cada pocos segundos (solo donde hay dibujo).
shader_type canvas_item;

uniform float cada = 4.5;     // segundos entre barridos
uniform float dura = 0.9;     // lo que tarda en cruzar
uniform float ancho = 0.08;   // grosor de la franja (en UV)

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float fase = mod(TIME, cada) / dura;          // 0..1 mientras cruza, >1 en reposo
	float centro = mix(-0.3, 1.3, fase);
	float d = abs((UV.x + UV.y * 0.45) - centro);
	float franja = (1.0 - smoothstep(0.0, ancho, d)) * step(fase, 1.0);
	c.rgb += vec3(1.0, 0.92, 0.7) * franja * 0.55 * c.a;
	COLOR = c * COLOR;
}
