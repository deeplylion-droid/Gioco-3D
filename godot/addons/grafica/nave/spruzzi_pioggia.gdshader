// Gli schizzi dove la pioggia dei buchi tocca terra: coroncine di pochi centimetri che saltano su e ricadono, illuminate dalle
// luci vere. Base dell'istanza: x e z le misure del buco, y quanto è alta la caduta sopra il punto d'arrivo.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, diffuse_lambert_wrap, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
varying float v_k;
varying float v_a;
varying float v_s;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float giro = nave_moto.w * (2.6 + 1.8 * s.x) + s.y * 10.0;
	float n = floor(giro);
	v_k = fract(giro);
	vec2 dove = vec2(nave_hash(vec2(n, s.z * 91.0)), nave_hash(vec2(n + 7.0, s.w * 77.0))) - 0.5;
	vec2 via = nave_giu.xz / max(-nave_giu.y, 0.2) * MODEL_MATRIX[1].y;
	vec3 p = MODEL_MATRIX[3].xyz + vec3(dove.x * MODEL_MATRIX[0].x + via.x, 0.0, dove.y * MODEL_MATRIX[2].z + via.y);
	float grande = 0.05 + 0.07 * s.w;
	vec3 c = CAMERA_POSITION_WORLD - p;
	vec3 lato = normalize(vec3(c.z, 0.0, -c.x) + vec3(1e-4, 0.0, 0.0));
	p += lato * VERTEX.x * 2.0 * grande * (0.4 + 0.6 * v_k) + vec3(0.0, (VERTEX.y + 0.5) * grande * 1.6, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(c, 0.0)).xyz);
	v_a = nave_acqua.x * (1.0 - nave_acqua.w) * step(s.w, 0.3 + 0.7 * nave_acqua.x) * smoothstep(18.0, 9.0, length(c));
	v_s = s.x * 17.0 + n;
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float a = 0.0;
	// sette goccioline su archi diversi
	for (int i = 0; i < 7; i++) {
		float h = nave_hash(vec2(float(i), v_s));
		float x = (float(i) / 3.0 - 1.0) * (0.5 + 0.4 * h) * v_k;
		float y = (0.5 + 0.5 * h) * 4.0 * v_k * (1.0 - v_k) * 0.85;
		a += smoothstep(0.075, 0.02, length((q - vec2(x, y)) * vec2(1.0, 0.8)));
	}
	ALBEDO = vec3(0.7, 0.78, 0.86) * mix(3.0, 1.0, clamp(nave_lampo * 3.0, 0.0, 1.0));
	BACKLIGHT = vec3(0.8);
	EMISSION = vec3(0.72, 0.8, 0.9) * (0.035 + 1.1 * nave_lampo);
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - v_k) * v_a * 0.8;
}
