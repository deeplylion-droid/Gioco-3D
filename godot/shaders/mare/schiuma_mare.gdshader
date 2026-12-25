shader_type spatial;
// La schiuma dove il getto del mare cade nel canale e sulla banchina: una macchia che ribolle. UV 0-1 sul rettangolo.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float quanto = 0.0;
void fragment() {
	float t = TIME;
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = nave_fbm3(p * 3.2 + vec2(t * 0.55, -t * 0.4));
	float b = nave_rumore(p * 11.0 - p * t * 0.9 + a * 3.0);
	float forma = smoothstep(1.0, 0.25, r + (a - 0.5) * 0.7);
	float s = smoothstep(0.35, 0.75, a * 0.55 + b * 0.45 + 0.25 * (1.0 - r));
	ALBEDO = mix(vec3(0.10, 0.17, 0.18), vec3(0.42, 0.47, 0.48), s);
	ALPHA = forma * s * 0.85 * quanto;
}
