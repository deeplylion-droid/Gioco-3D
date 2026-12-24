// Il fiato nel freddo: dieci sbuffi morbidi che escono dalla bocca, rallentano, si allargano e spariscono. Illuminati dalle
// luci vere: al buio non si vedono.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, diffuse_lambert_wrap, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 da = vec3(0.0);
uniform vec3 verso = vec3(0.0, 0.0, -1.0);
uniform float eta = 10.0;             // secondi dall'inizio dello sbuffo
uniform float quanto = 1.0;
varying float v_a;
varying vec2 v_g;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float e = eta - s.x * 0.7;
	float k = clamp(e / (1.1 + 0.6 * s.w), 0.0, 1.0);
	float via = 0.42 * (1.0 - exp(-e * 2.2)) * (0.7 + 0.5 * s.w);
	vec3 p = da + verso * via + (s.xyz - 0.5) * (0.03 + 0.16 * k) + vec3(0.0, 0.05 * k, 0.0);
	float m = mix(0.035, 0.15, sqrt(k));
	float a = s.y * 6.28 + k * (s.z - 0.5) * 2.0;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * 2.0 * m;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = c + vec3(q, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_a = step(0.0, e) * smoothstep(0.0, 0.15, k) * pow(1.0 - k, 1.6) * quanto * smoothstep(0.12, 0.3, -c.z);
	v_g = s.xy * 17.0;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float n = nave_fbm3(UV * 2.6 + v_g);
	ALBEDO = vec3(0.75, 0.8, 0.85);
	BACKLIGHT = vec3(0.5);
	ALPHA = smoothstep(1.0, 0.1, r) * smoothstep(0.2, 0.75, n) * v_a * 0.16;
}
