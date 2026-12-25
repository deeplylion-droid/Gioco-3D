// Il fascio del seguipersona e dei fari dello show: un cono che si vede nella foschia, più denso vicino alla lente, coi
// bordi morbidi e la polvere che ci passa dentro. Additivo, niente ombre.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.96, 0.88);
uniform float forza = 0.5;
uniform float polvere = 0.6;
uniform float lunghezza = 30.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
global uniform float water_time;

varying vec3 v_pos;
varying float v_f;

float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float rumore(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_f = UV.y;
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// il bordo si spegne dove il cono si vede di taglio
	float taglio = abs(dot(normalize(NORMAL), VIEW));
	float bordo = smoothstep(0.0, 1.0, taglio);
	bordo = pow(bordo, 4.5);
	float lungo = (0.35 + 0.65 * smoothstep(0.0, 0.45, v_f)) * smoothstep(0.0, 0.015, v_f) + 1.6 * exp(-v_f * 60.0) * smoothstep(1.0, 0.72, v_f);
	// (il cono è aperto in fondo: si spegne prima, se no di lato si vede il taglio, un disco grigio dal bordo netto)
	lungo *= smoothstep(1.0, 0.62, v_f);
	float n = rumore(v_pos * 0.55 + vec3(water_time * 0.10, -water_time * 0.05, water_time * 0.07));
	n = mix(1.0, 0.45 + 1.1 * n * rumore(v_pos * 2.3 - vec3(0.0, water_time * 0.12, 0.0)) * 1.8, polvere);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float dietro = -(vp.z / vp.w);
	float contatto = clamp((dietro + VERTEX.z) / 0.8, 0.0, 1.0);
	float vicino = clamp((-VERTEX.z - 0.3) / 2.5, 0.0, 1.0);
	ALBEDO = colore * forza * bordo * lungo * n * contatto * vicino;
}
