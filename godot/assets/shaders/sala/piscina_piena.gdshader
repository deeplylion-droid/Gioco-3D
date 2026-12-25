// La piscina che avevi vuotato tu: piena fino all'orlo, nera, uno specchio. Sotto di te, capovolta, c'è la cupola di lei.
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://assets/shaders/sala/cupola_riflessa.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// il pelo resta orizzontale davvero: con la nave, un orlo si copre e l'altro si scopre
	VERTEX.y += clamp(nave_pendenza_acqua(wp.xz - vec2(0.0, -4.1)) * 0.35, -0.10, 0.10);
}
void fragment() {
	float t = nave_moto.w;
	vec3 occhio_w = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 vista = normalize(wp - occhio_w);
	float lontano = length(wp - occhio_w);
	vec2 p = wp.xz;
	vec2 onda = 0.010 * vec2(cos(p.x * 0.9 + p.y * 0.35 + t * 0.8), cos(p.y * 0.8 - p.x * 0.3 + t * 0.65))
			+ 0.006 * vec2(cos(p.x * 2.3 - t * 1.3 + p.y), cos(p.y * 2.7 + t * 1.1 - p.x * 0.8));
	vec2 fine = vec2(nave_rumore(p * 5.0 + vec2(t * 0.5, 0.0)), nave_rumore(p * 5.0 + vec2(7.0, t * 0.45))) - 0.5;
	onda += fine * 0.016 / (1.0 + lontano * 0.12);
	vec3 n = normalize(vec3(onda.x - nave_giu.x * 0.5, 1.0, onda.y - nave_giu.z * 0.5));
	vec3 d = reflect(vista, n);
	d.y = max(abs(d.y), 0.01);
	vec4 r = cupola_riflessa(wp, d, clamp(lontano * 0.03, 0.0, 0.6));
	float f = mix(0.50, 1.0, pow(1.0 - clamp(dot(-vista, n), 0.0, 1.0), 3.0));
	ALBEDO = vec3(0.003, 0.005, 0.007);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = r.rgb * f;
}
