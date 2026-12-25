shader_type spatial;
// Pelle della nave: strati. 0 lamiera e ruggine, 1 minio, 2 vernice (o carta da parati), 3 muffa, 4 bagnato.
// La vecchia linea dell'acqua e' un piano inclinato nel mondo, unico per tutte le stanze.
#include "res://shader/rumore.gdshaderinc"
uniform int modo = 0;            // 0 ferro, 1 carta da parati, 2 boiserie
uniform vec3 tinta : source_color = vec3(0.30, 0.36, 0.34);
uniform vec4 linea_vecchia = vec4(0.05, 0.0, 0.62, 0.0);   // quota = x*wx + y*wz + z
uniform float usura = 0.5;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
vec3 carta(vec2 q) {
	// righe larghe e conchiglie a ventaglio, slavate
	vec3 c = mix(vec3(0.62, 0.55, 0.42), vec3(0.56, 0.47, 0.35), step(0.5, fract(q.x * 3.2)));
	vec2 g = vec2(q.x * 3.2, q.y * 3.2); g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = fract(g) - vec2(0.5, 0.18); float r = length(f); float a = atan(f.x, f.y);
	float vent = step(r, 0.36) * step(abs(a), 1.15);
	float raggi = 0.5 + 0.5 * cos(a * 13.0);
	c = mix(c, mix(vec3(0.12, 0.33, 0.34), vec3(0.62, 0.28, 0.22), step(0.5, h21(floor(g)))), vent * (0.35 + 0.65 * raggi) * smoothstep(0.03, 0.10, r) * 0.8);
	return c;
}
void fragment() {
	vec2 q = abs(wn.x) > 0.6 ? vec2(wp.z, wp.y) : (abs(wn.y) > 0.6 ? wp.xz : vec2(wp.x, wp.y));
	float n1 = fbm(q * 2.3 + 3.0); float n2 = fbm(q * 9.0 + 11.0); float n3 = fbm(q * 0.7);
	float linea = linea_vecchia.x * wp.x + linea_vecchia.y * wp.z + linea_vecchia.z;
	float sotto = smoothstep(0.03, -0.03, wp.y - linea);
	// campo di distacco: piu' alto in basso, sotto la linea e dove il rumore lo dice
	float campo = n1 * 0.7 + n2 * 0.3 + usura * 0.35 + sotto * 0.16 - 0.10 * smoothstep(0.3, 2.0, wp.y);
	float soglia = modo == 1 ? 0.74 : 0.70;
	float via = smoothstep(soglia, soglia + 0.012, campo);            // la pelle manca
	float minio = via * (1.0 - smoothstep(soglia + 0.03, soglia + 0.075, campo));
	vec3 rug = mix(vec3(0.20, 0.075, 0.03), vec3(0.07, 0.045, 0.035), n2);
	vec3 nudo = mix(rug, vec3(0.42, 0.14, 0.05), minio * 0.8);
	vec3 pelle = tinta * mix(0.72, 1.12, n3) * mix(0.9, 1.05, n2);
	if (modo == 1) pelle = carta(q) * mix(0.55, 1.05, n3);
	if (modo == 2) { float v = fbm(vec2(q.x * 26.0, q.y * 1.4)); pelle = mix(vec3(0.17, 0.075, 0.035), vec3(0.30, 0.15, 0.07), v); }
	vec3 alb = mix(pelle, nudo, via);
	// colature
	float col = smoothstep(0.62, 0.85, vn(vec2(q.x * 14.0, q.y * 0.7))) * smoothstep(0.35, 0.7, n1);
	alb = mix(alb, alb * vec3(0.42, 0.30, 0.20), col * 0.65);
	// linea vecchia: bordo di sale e alghe sotto
	float sale = exp(-pow((wp.y - linea - 0.012 * n2) / 0.012, 2.0));
	alb = mix(alb, alb * vec3(0.36, 0.44, 0.30), sotto * (0.55 + 0.35 * n1));
	alb = mix(alb, vec3(0.55, 0.53, 0.46), sale * 0.55);
	// muffa in alto per la carta
	float muffa = modo == 1 ? smoothstep(0.52, 0.66, fbm(q * 5.0 + 31.0)) * smoothstep(1.1, 2.3, wp.y) : 0.0;
	alb = mix(alb, vec3(0.03, 0.035, 0.03), muffa * 0.75);
	ALBEDO = alb;
	float bagn = clamp(col * 0.8 + sotto * 0.5, 0.0, 1.0);
	ROUGHNESS = clamp(mix(modo == 1 ? 0.72 : 0.42, 0.85, via) - bagn * 0.38, 0.08, 1.0);
	METALLIC = modo == 0 ? via * 0.35 : 0.0;
	// il bordo dello strato ha spessore: normale dal gradiente del campo
	float b = smoothstep(soglia - 0.05, soglia, campo) * (1.0 - smoothstep(soglia, soglia + 0.03, campo));
	vec3 g = dFdx(campo) * normalize(dFdx(VERTEX)) / max(length(dFdx(VERTEX)), 1e-4) + dFdy(campo) * normalize(dFdy(VERTEX)) / max(length(dFdy(VERTEX)), 1e-4);
	NORMAL = normalize(NORMAL - g * (0.05 + 0.10 * b));
	AO = mix(1.0, 0.55, b); AO_LIGHT_AFFECT = 0.6;
}
