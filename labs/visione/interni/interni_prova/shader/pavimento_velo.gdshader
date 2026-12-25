shader_type spatial;
// Piastrelle con sopra il velo d'acqua che pende col rollio (opaco: riceve gli SSR). Niente geometria in piu'.
#include "res://shader/rumore.gdshaderinc"
uniform vec4 velo = vec4(0.0, 0.0, -1.0, 0.0);   // quota acqua = x*wx + y*wz + z
uniform vec4 passi[8];                              // x, z, secondi da quando, forza
uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55);
uniform float rosa_da_x = 1e6;                      // la lingua rosa arriva fin qui (da est)
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float onde(vec2 p, float t) { return 0.004 * sin(p.x * 9.0 - t * 2.4 + 2.0 * vn(p * 1.7)) + 0.0025 * sin(p.y * 17.0 + p.x * 6.0 + t * 3.1) + 0.003 * (vn(p * 6.0 + t * 0.5) - 0.5); }
void fragment() {
	vec2 p = wp.xz; float t = TIME;
	float frangia = 0.02 * (fbm(p * 3.0) - 0.5);
	float d = velo.x * p.x + velo.y * p.y + velo.z - wp.y + frangia;       // profondita'
	float acqua = smoothstep(0.0, 0.004, d);
	vec2 off = acqua * vec2(onde(p + vec2(0.05, 0.0), t) - onde(p, t), onde(p + vec2(0.0, 0.05), t) - onde(p, t)) * 2.0;
	vec2 q = (p + off) / 0.20; vec2 c = floor(q); vec2 f = fract(q);
	float fuga = 1.0 - smoothstep(0.0, 0.035, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float n = fbm(p * 1.3); float n2 = fbm(p * 7.0);
	vec3 alb = mix(vec3(0.20, 0.23, 0.22), vec3(0.29, 0.31, 0.29), h21(c)) * mix(0.55, 1.05, n);
	alb = mix(alb, vec3(0.045, 0.04, 0.035), fuga * 0.85);
	alb = mix(alb, vec3(0.07, 0.055, 0.035), smoothstep(0.5, 0.72, n2) * 0.6);
	float umido = smoothstep(-0.02, 0.0, d);
	alb *= mix(1.0, 0.55, umido);
	alb = mix(alb, vec3(0.012, 0.018, 0.018), acqua * (1.0 - exp(-max(d, 0.0) * 26.0)));
	float schiuma = acqua * (1.0 - smoothstep(0.004, 0.016, d)) * smoothstep(0.35, 0.65, vn(p * 34.0 + t * 0.4));
	alb = mix(alb, vec3(0.42, 0.44, 0.42), schiuma * 0.55);
	ALBEDO = alb;
	ROUGHNESS = mix(mix(0.62, 0.24, umido), 0.02, acqua * (1.0 - schiuma));
	SPECULAR = 0.55;
	float e = 0.03; float o0 = onde(p, t);
	vec3 nw = normalize(vec3(-(onde(p + vec2(e, 0.0), t) - o0) / e, 1.0, -(onde(p + vec2(0.0, e), t) - o0) / e) * vec3(0.55, 1.0, 0.55));
	vec3 nf = normalize(vec3((n2 - 0.5) * 0.10, 1.0, (n - 0.5) * 0.10));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nf, nw, acqua), 0.0)).xyz);
	// bioluminescenza: la lingua rosa e gli anelli dei passi
	float lingua = smoothstep(rosa_da_x - 0.5, rosa_da_x + 1.6, p.x + 0.5 * (fbm(p * 1.8) - 0.5)) * acqua;
	float luce = lingua * (0.10 + 0.25 * smoothstep(0.55, 0.8, fbm(p * 4.0 + t * 0.15)));
	for (int i = 0; i < 8; i++) {
		float dt = passi[i].z; if (passi[i].w <= 0.0) continue;
		float r = length(p - passi[i].xy);
		luce += passi[i].w * exp(-dt * 1.6) * (exp(-pow((r - 0.55 * dt) / 0.05, 2.0)) + 0.6 * exp(-r * r / 0.02)) * umido;
	}
	EMISSION = rosa * luce * 1.6;
}
