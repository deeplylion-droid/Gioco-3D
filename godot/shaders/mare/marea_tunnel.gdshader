shader_type spatial;
// L'acqua che sale nell'ultimo tratto: sua, e quindi luce. UV.x di lato (m), UV.y la strada (m). La cresta corre avanti.
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
/** dove e' arrivata la cresta (m di strada) e da dove viene */
uniform float cresta = 0.0;
uniform float rotto = 495.0;
/** quanto e' accesa, 0 acqua scura, 1 non c'e' piu' un angolo buio */
uniform float accesa = 0.0;
varying float s;
varying float u;
varying vec3 wp;
void vertex() {
	s = UV.y;
	u = UV.x;
	float t = TIME;
	float d = cresta - s;
	float onda = 0.24 * exp(-(((d - 0.7) / 0.8) * ((d - 0.7) / 0.8))) + 0.10 * exp(-(((d - 3.2) / 1.4) * ((d - 3.2) / 1.4)));
	VERTEX.y += onda * (0.8 + 0.4 * nave_rumore(vec2(u * 1.3, t * 2.0))) + 0.035 * sin(s * 1.7 - t * 3.1 + u) * step(0.0, d);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = cresta - s;
	if (d < 0.0) discard;
	float t = TIME;
	vec2 p = vec2(u, s - t * 2.6);
	float a = nave_fbm3(p * 1.7 + vec2(0.0, nave_rumore(p * 3.0) * 0.8));
	float schiuma = smoothstep(0.58, 0.72, a) * (0.25 + 0.75 * exp(-d * 0.10)) + exp(-(((d - 0.45) / 0.55) * ((d - 0.45) / 0.55))) * smoothstep(0.25, 0.6, nave_rumore(p * vec2(6.0, 3.0)));
	schiuma = clamp(schiuma, 0.0, 1.0);
	vec2 g = vec2(nave_rumore(p * 2.6 + 3.0) - nave_rumore(p * 2.6 + vec2(0.4, 3.0)), nave_rumore(p * 2.6) - nave_rumore(p * 2.6 + vec2(0.0, 0.4)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(g.x * 0.55, 1.0, g.y * 0.55)), 0.0)).xyz);
	ALBEDO = mix(vec3(0.010, 0.030, 0.034), vec3(0.70, 0.80, 0.80), schiuma);
	ROUGHNESS = mix(0.06, 0.6, schiuma);
	// da sotto: rosa, poi piu' chiara
	float vene = 0.55 + 0.75 * nave_rumore(vec2(u * 0.7, s * 0.5 - t * 0.7));
	vec3 lume = mix(vec3(1.0, 0.12, 0.34), vec3(1.0, 0.66, 0.74), accesa);
	EMISSION = lume * vene * (0.03 + 0.95 * accesa * accesa) * smoothstep(0.0, 5.0, d + 2.0) * (1.0 - 0.35 * schiuma);
	ALPHA = smoothstep(0.0, 0.35, d);
}
