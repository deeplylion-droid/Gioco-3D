// L'aria attorno a chi guarda: pochi granelli in una scatola che gira con la camera (posizione a modulo), illuminati dalle
// luci vere. Nel buio non si vedono, quindi i neri restano neri. Cadono lungo la verticale vera; vicino a lei scorrono verso
// di lei (la deriva la somma aria_vicina.gd).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, diffuse_lambert_wrap, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 scatola = vec3(5.0, 3.0, 5.0);
uniform vec3 deriva = vec3(0.0);
uniform float quanta : hint_range(0.0, 1.0) = 0.5;
uniform vec3 tinta : source_color = vec3(0.85, 0.82, 0.75);
uniform float viva : hint_range(0.0, 1.0) = 1.0;   // quanto si muove da sola (0: aria ferma)
varying float v_a;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 cam = CAMERA_POSITION_WORLD;
	float t = nave_moto.w;
	vec3 q = s.xyz * scatola + deriva * (0.7 + 0.6 * s.w)
			+ 0.10 * (0.25 + 0.75 * viva) * vec3(sin(t * 0.31 + s.x * 40.0), sin(t * 0.23 + s.y * 40.0), sin(t * 0.27 + s.z * 40.0));
	vec3 rel = mod(q - cam, scatola) - scatola * 0.5;
	float d = length(rel);
	float misura = mix(0.0068, 0.0042, viva) * (0.6 + 0.9 * s.w);
	float w = max(misura, 1.3 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
	vec3 centro = (VIEW_MATRIX * vec4(cam + rel, 1.0)).xyz;
	VERTEX = centro + vec3(VERTEX.xy * w * 2.0, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	vec3 bordo = abs(rel) / (scatola * 0.5);
	v_a = smoothstep(1.0, 0.75, max(bordo.x, max(bordo.y, bordo.z))) * smoothstep(0.3, 0.8, d);
	v_a *= (misura * misura) / (w * w) * step(s.w, 0.15 + 0.85 * quanta) * smoothstep(0.0, 0.1, quanta);
	// luccicano girando su sé stessi
	v_a *= 0.55 + 0.45 * sin(t * (0.6 + s.x) * mix(0.5, 1.0, viva) + s.y * 30.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tinta * mix(9.0, 2.2, viva);   // (piccoli e pochi: la luce vera da sola non basta; nell'aria ferma sono oro contro il cartone acceso)
	BACKLIGHT = vec3(0.9);
	ALPHA = smoothstep(1.0, 0.2, r) * v_a * 0.9;
}
