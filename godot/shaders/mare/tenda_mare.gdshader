shader_type spatial;
// Il mare che entra di traverso dal vetro rotto: una tenda bianca. UV.x lungo il getto (0 il vetro, 1 dove cade), UV.y di traverso.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float quanto = 0.0;
uniform vec3 rosa = vec3(1.0, 0.45, 0.62);
void vertex() {
	float t = TIME;
	VERTEX += NORMAL * (nave_rumore(vec2(UV.x * 5.0 - t * 5.0, UV.y * 7.0)) - 0.5) * 0.38 * UV.x;
}
void fragment() {
	float t = TIME;
	float a = nave_rumore(vec2(UV.x * 7.0 - t * 9.0, UV.y * 26.0));
	float b = nave_rumore(vec2(UV.x * 19.0 - t * 15.0, UV.y * 61.0 + a * 2.0));
	float f = a * 0.6 + b * 0.4;
	float bordo = smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.84, UV.y);
	float testa = smoothstep(quanto * 1.25, quanto * 1.25 - 0.22, UV.x);
	vec3 c = mix(vec3(0.05, 0.16, 0.17), vec3(0.80, 0.92, 0.92), smoothstep(0.30, 0.72, f));
	ALBEDO = c;
	EMISSION = c * mix(vec3(0.05, 0.11, 0.12), rosa * 0.30, UV.x);
	ROUGHNESS = 0.35;
	ALPHA = clamp(smoothstep(0.12, 0.55, f + 0.25 * bordo) * bordo * testa, 0.0, 0.97);
}
