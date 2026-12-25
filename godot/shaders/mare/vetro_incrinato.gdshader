shader_type spatial;
// La stella nel vetro, dove ha battuto l'ancora: raggi e cerchi storti. UV 0..1 sul pannello, "centro" dove ha battuto.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec2 centro = vec2(0.5, 0.45);
uniform vec2 misura = vec2(6.0, 3.4);
uniform float apre = 0.0;
void fragment() {
	vec2 p = (UV - centro) * misura;
	float r = length(p);
	float a = atan(p.y, p.x) + (0.42 * (nave_rumore(p * 1.3) - 0.5) + 0.16 * (nave_rumore(p * 6.0 + 9.0) - 0.5)) * smoothstep(0.0, 0.8, r);
	float n = 23.0;
	float k = a / 6.2831 * n;
	float id = floor(k);
	float lungo = mix(0.35, 3.8, pow(nave_hash(vec2(id, 3.0)), 1.6)) * apre;
	float raggio = smoothstep(0.012 + 0.01 / (r + 0.3), 0.0, abs(fract(k) - 0.5 - 0.3 * (nave_hash(vec2(id, 1.0)) - 0.5)) * r * 6.2831 / n) * step(r, lungo);
	float an = r * 4.3 + 1.7 * nave_hash(vec2(id, 7.0)) + 0.9 * nave_rumore(p * 3.0);
	float cerchi = smoothstep(0.06, 0.0, abs(fract(an) - 0.5)) * step(r, 1.1 * apre) * step(0.52, nave_hash(vec2(id, floor(an))));
	float cuore = smoothstep(0.52, 0.10, r + 0.34 * nave_rumore(p * 9.0)) * (0.45 + 0.55 * nave_rumore(p * 38.0)) * step(0.01, apre);
	float c = clamp(raggio + cerchi + cuore, 0.0, 1.0);
	ALBEDO = vec3(0.62, 0.85, 0.86) * (0.35 + 0.65 * nave_rumore(p * 5.0));
	ALPHA = c * 0.85;
}
