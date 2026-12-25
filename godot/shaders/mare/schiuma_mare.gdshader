shader_type spatial;
// La schiuma dove il getto del mare cade, a cavallo del bordo della banchina: ribolle al centro e si allarga a lembi. UV: -1..1
// dal centro della macchia, continue fra il pezzo sul canale e quello sulla banchina.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float quanto = 0.0;
void fragment() {
	float t = TIME;
	vec2 p = UV;
	float r = length(p);
	vec2 q = p * 3.2;
	float a = nave_fbm3(q + vec2(t * 0.55, -t * 0.4));
	float b = nave_rumore(q * 3.2 + a * 3.0 - vec2(t * 0.9, t * 0.5));
	// i lembi che vanno via dal centro
	float onda = nave_fbm3(vec2(r * 4.5 - t * 1.1, a * 2.0) + p * 1.4);
	float forma = smoothstep(1.0, 0.15, r + (a - 0.5) * 0.9);
	float s = smoothstep(0.38, 0.72, a * 0.35 + b * 0.30 + onda * 0.35 + 0.30 * (0.7 - r));
	ALBEDO = mix(vec3(0.10, 0.17, 0.18), vec3(0.40, 0.46, 0.47), s);
	// (sul bordo, che è a x = 0, l'acqua scivola giù: la schiuma si dirada, niente riga bianca dritta)
	float orlo = mix(0.25, 1.0, smoothstep(0.0, 0.16, abs(p.x) + (b - 0.5) * 0.16));
	ALPHA = orlo * forma * s * 0.85 * quanto;
}
