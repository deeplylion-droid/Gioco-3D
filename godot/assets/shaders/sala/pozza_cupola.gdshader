// Un palmo d'acqua nera sul pavimento della sala, con la cupola dentro, capovolta. I bordi seguono le piastrelle.
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_schlick_ggx;
#include "res://assets/shaders/sala/cupola_riflessa.gdshaderinc"
uniform float specchio = 0.62;
varying vec3 wp;

vec2 gocce(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 cella = floor(p * 0.8 + fi * 0.37);
		float h = nave_hash(cella + fi * 17.0);
		float vita = fract(t * 0.32 + h);
		vec2 c = (cella + 0.5 + 0.3 * vec2(nave_hash(cella + 3.1) - 0.5, nave_hash(cella + 9.7) - 0.5) - fi * 0.37) / 0.8;
		vec2 d = p - c;
		float r = length(d);
		float onda = sin((r - vita * 0.75) * 46.0) * exp(-(((r - vita * 0.75) * 11.0) * ((r - vita * 0.75) * 11.0))) * (1.0 - vita) * step(0.55, h);
		g += d / max(r, 0.01) * onda;
	}
	return g;
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float orlo = 0.92 - length(u) + (nave_rumore(wp.xz * 0.9 + 4.0) - 0.5) * 0.75 + (nave_fbm3(wp.xz * 4.0) - 0.5) * 0.28;
	float acqua = smoothstep(0.10, 0.38, orlo);         // lo specchio nasce piano
	float bagnato = smoothstep(-0.12, 0.14, orlo);       // e intorno il pavimento è solo bagnato, scuro
	float t = nave_moto.w;
	vec2 onda = gocce(wp.xz, t) * 0.012
			+ 0.0022 * vec2(sin(wp.x * 5.0 + t * 1.7) + sin(wp.z * 7.3 - t * 1.1), sin(wp.z * 4.1 + t * 1.3) + sin(wp.x * 8.7 + t * 0.9));
	// il pelo resta orizzontale davvero: con la nave la cupola scivola nell'acqua
	vec3 n = normalize(vec3(onda.x - nave_giu.x * 0.5, 1.0, onda.y - nave_giu.z * 0.5));
	// il menisco lungo l'orlo
	float menisco = smoothstep(0.10, 0.15, orlo) * (1.0 - smoothstep(0.15, 0.24, orlo));
	vec3 occhio_w = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 vista = normalize(wp - occhio_w);
	vec3 d = reflect(vista, n);
	d.y = abs(d.y);
	vec4 r = cupola_riflessa(wp, d, clamp(length(onda) * 25.0, 0.0, 1.0));
	float f = mix(specchio, 1.0, pow(1.0 - clamp(dot(-vista, n), 0.0, 1.0), 4.0));
	ALBEDO = vec3(0.004, 0.006, 0.008);
	ROUGHNESS = 0.03;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = r.rgb * f * acqua * (1.0 - 0.3 * menisco);
	ALPHA = max(bagnato * 0.38, acqua * mix(0.80, 0.95, r.w));
}
