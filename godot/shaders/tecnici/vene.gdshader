shader_type spatial;
render_mode cull_back;
// I manicotti di vetro sui tubi del raccordo (Vene): vetro sporco e scuro, con dentro un filo d'acqua; quando la luce di
// lei ci passa, il tratto alla sua altezza si accende. INSTANCE_CUSTOM: x = dove sta il centro lungo la strada (m),
// y = mezza lunghezza (m, col segno: verso in cui cresce la strada).
uniform float testa = -100.0;      // dove sta lei lungo la strada (m)
uniform float forza : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rosa : source_color = vec3(1.0, 0.34, 0.66);
varying float s;
varying float lungo;

void vertex() {
	// la mesh è un cilindro alto 1 lungo Y
	lungo = VERTEX.y;
	s = INSTANCE_CUSTOM.x + VERTEX.y * 2.0 * INSTANCE_CUSTOM.y;
}

float r1(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	float d = s - testa;
	// la testa tonda e una coda che sbiadisce dietro
	float luce = exp(-d * d * 3.2) + 0.45 * exp(-max(-d, 0.0) * 1.3) * step(d, 0.0);
	luce *= forza * (0.86 + 0.14 * sin(TIME * 9.0 + s * 5.0));
	float fianco = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	// granelli che corrono con lei
	float g = step(0.93, r1(floor(s * 60.0) + floor(UV.x * 24.0) * 13.0 + floor(TIME * 7.0) * 3.0)) * luce;
	ALBEDO = mix(vec3(0.02, 0.028, 0.028), vec3(0.10, 0.02, 0.05), luce);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = rosa * luce * mix(2.6, 0.9, fianco) + vec3(1.0, 0.8, 0.9) * g * 1.5;
}
