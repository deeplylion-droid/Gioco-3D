// Un fascio di luce che scende da una pozza nel mare (MultiMesh: l'istanza è la pozza). Additivo, si apre e si spegne scendendo.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float water_time;
global uniform sampler2D water_noise_tex;
uniform vec4 pozze[25];
uniform float energia = 1.0;
varying flat vec3 v_col;
varying vec3 v_loc;
varying vec3 v_nv;

void vertex() {
	v_col = pozze[INSTANCE_ID].rgb;
	v_loc = VERTEX;
	// si apre scendendo, e pende tutto un poco
	float giu = 0.5 - VERTEX.y;
	VERTEX.xz *= 1.0 + giu * 0.55;
	VERTEX.x += giu * 0.35;
}

void fragment() {
	float giu = 0.5 - v_loc.y;
	float n = texture(water_noise_tex, vec2(v_loc.x * 0.9 + v_loc.z * 1.3 + float(water_time) * 0.03, 0.2)).r;
	float taglio = abs(dot(normalize(NORMAL), VIEW));
	float bordo = smoothstep(0.0, 0.75, taglio);
	float vicino = smoothstep(0.25, 1.4, length(VERTEX));
	ALBEDO = v_col * exp(-giu * 4.2) * (0.35 + 1.3 * n) * bordo * vicino * 0.038 * energia;
}
