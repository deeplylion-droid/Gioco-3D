// La lama d'acqua della grande onda: scavalca il bordo della piscina, corre sul pavimento, si ferma e si ritira lasciando
// lucido. UV.y: 0 al bordo della piscina, 1 in fondo alla corsa. Nella lama che torna, una volta, c'è una mano.
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec2 misure = vec2(8.0, 6.5);
uniform float fronte = 0.0;       // dov'è arrivata l'acqua (m)
uniform float massimo = 0.0;      // fin dove è arrivata (m): da lì in qua è bagnato
uniform float bagnato = 0.0;      // quanto è ancora lucido
uniform float mano = 0.0;
uniform vec2 mano_dove = vec2(0.0, 2.0);
varying vec2 v_p;
varying float v_f;

float bordo(float x, float lungo) {
	return lungo * (0.86 + 0.14 * sin(x * 0.9 + 1.0)) + 0.5 * (nave_fbm3(vec2(x * 0.8, lungo * 0.25)) - 0.5) * smoothstep(0.0, 1.0, lungo);
}
float capsula(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
// una mano piccola, aperta (m)
float forma_mano(vec2 p) {
	float d = capsula(p, vec2(0.0, -0.02), vec2(0.0, 0.03), 0.045);
	d = min(d, capsula(p, vec2(-0.035, 0.05), vec2(-0.055, 0.13), 0.011));
	d = min(d, capsula(p, vec2(-0.012, 0.06), vec2(-0.018, 0.155), 0.012));
	d = min(d, capsula(p, vec2(0.013, 0.06), vec2(0.018, 0.15), 0.012));
	d = min(d, capsula(p, vec2(0.036, 0.05), vec2(0.052, 0.12), 0.010));
	d = min(d, capsula(p, vec2(0.04, -0.01), vec2(0.095, 0.045), 0.013));
	d = min(d, capsula(p, vec2(0.0, -0.06), vec2(0.01, -0.34), 0.024));
	return d;
}
void vertex() {
	v_p = vec2((UV.x - 0.5) * misure.x, UV.y * misure.y);
	float f = bordo(v_p.x, fronte);
	v_f = f;
	// il labbro è alto quattro dita, dietro è un velo
	float dietro = f - v_p.y;
	VERTEX.y += smoothstep(-0.05, 0.12, dietro) * (0.012 + 0.05 * exp(-max(dietro - 0.15, 0.0) * 2.2)) * smoothstep(0.0, 0.6, fronte);
}
void fragment() {
	float t = nave_moto.w;
	float dietro = bordo(v_p.x, fronte) - v_p.y;
	float lato = smoothstep(0.5, 0.36, abs(v_p.x) / misure.x);
	float acqua = smoothstep(0.0, 0.05, dietro) * lato * step(0.02, fronte);
	float umido = smoothstep(0.0, 0.1, bordo(v_p.x, massimo) - v_p.y) * lato * bagnato;
	vec2 corre = vec2(v_p.x, v_p.y - fronte * 0.8);
	float grana = nave_fbm3(corre * vec2(5.0, 7.0) + t * 0.3);
	float schiuma = smoothstep(0.55, 0.9, grana + 0.75 * exp(-max(dietro, 0.0) * 5.0) + 0.12 * exp(-max(dietro, 0.0) * 0.6)) * acqua;
	schiuma *= smoothstep(0.25, 0.75, nave_fbm3(corre * vec2(19.0, 27.0) - t * 0.5) + 0.35 * exp(-max(dietro, 0.0) * 3.0));   // merletto, non nuvole
	float e = 0.03;
	float n0 = nave_fbm3(corre * 6.0 + t);
	vec2 pend = vec2(nave_fbm3((corre + vec2(e, 0.0)) * 6.0 + t) - n0, nave_fbm3((corre + vec2(0.0, e)) * 6.0 + t) - n0) / e * 0.05 * acqua;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(-pend.x, 1.0, -pend.y)), 0.0)).xyz);
	float m = smoothstep(0.012, -0.004, forma_mano(v_p - mano_dove + pend * 0.16)) * mano * acqua;
	ALBEDO = mix(mix(vec3(0.01, 0.022, 0.024), vec3(0.62, 0.68, 0.7), schiuma), vec3(0.30, 0.33, 0.32), m * 0.8);
	ROUGHNESS = mix(0.04, 0.6, schiuma);
	SPECULAR = 0.6;
	ALPHA = max(max(acqua * 0.55, umido * 0.34), max(schiuma * 0.9, m * 0.55));
}
