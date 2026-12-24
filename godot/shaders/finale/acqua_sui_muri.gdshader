shader_type spatial;
// Il mare che trova le fessure e scende sui muri della stanza del finale: scurisce e fa lucido, a rivoli. Si ferma quando
// "scorre" smette di crescere (il mare smette).
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float fronte = 1000.0;
uniform float scorre = 0.0;
varying vec3 wp;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float l = wp.x + wp.z;
	float lingua = (nave_rumore(vec2(l * 2.6, 1.0)) * 0.55 + nave_rumore(vec2(l * 9.0, 4.0)) * 0.25) - 0.4;
	float bagnato = smoothstep(0.0, 0.10, wp.y - fronte - lingua);
	float orlo = smoothstep(0.10, 0.0, abs(wp.y - fronte - lingua - 0.05));
	vec2 q = vec2(l * 11.0 + 0.8 * nave_rumore(vec2(l * 3.0, wp.y * 2.0)), wp.y * 1.3 + scorre);
	float a = nave_rumore(q);
	float rivolo = smoothstep(0.55, 0.85, a) * smoothstep(0.30, 0.6, nave_rumore(vec2(l * 2.0, 8.0)));
	float dx = nave_rumore(q + vec2(0.25, 0.0)) - nave_rumore(q - vec2(0.25, 0.0));
	float dy = nave_rumore(q + vec2(0.0, 0.2)) - nave_rumore(q - vec2(0.0, 0.2));
	NORMAL = normalize(NORMAL + (TANGENT * dx + BINORMAL * dy) * (0.10 + 0.55 * rivolo));
	ALBEDO = vec3(0.012, 0.018, 0.020);
	ROUGHNESS = 0.09;
	SPECULAR = 0.6;
	ALPHA = bagnato * (0.34 + 0.16 * rivolo) + orlo * 0.15 * bagnato;
}
