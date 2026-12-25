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
	float a = atan(p.y, p.x) + 0.10 * (nave_rumore(p * 2.0) - 0.5);
	float n = 17.0;
	float k = a / 6.2831 * n;
	float id = floor(k);
	float lungo = mix(0.7, 3.4, nave_hash(vec2(id, 3.0))) * apre;
	float raggio = smoothstep(0.012 + 0.01 / (r + 0.3), 0.0, abs(fract(k) - 0.5 - 0.3 * (nave_hash(vec2(id, 1.0)) - 0.5)) * r * 6.2831 / n) * step(r, lungo);
	float an = r * 3.1 + 0.8 * nave_hash(vec2(id, 7.0));
	float cerchi = smoothstep(0.06, 0.0, abs(fract(an) - 0.5)) * step(r, 1.7 * apre) * step(0.35, nave_hash(vec2(id, floor(an))));
	float cuore = smoothstep(0.16, 0.05, r + 0.05 * nave_rumore(p * 20.0)) * step(0.01, apre);
	float c = clamp(raggio + cerchi + cuore, 0.0, 1.0);
	ALBEDO = vec3(0.62, 0.85, 0.86) * (0.35 + 0.65 * nave_rumore(p * 5.0));
	ALPHA = c * 0.85;
}
