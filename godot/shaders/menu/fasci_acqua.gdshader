// I fasci di luce che scendono dal pelo dell'acqua del titolo: lame verticali rivolte alla camera, sommate alla nebbia
// dell'acqua. Si spengono scendendo e dove non c'è il pelo sopra.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 tinta = vec3(0.58, 0.42, 0.60);
uniform float forza = 0.075;
uniform float lampo = 0.0;
uniform float pelo = 2.0;
uniform float seme = 0.0;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying float y_mondo;
void vertex() {
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	// pochi fasci larghi e molli, che si aprono scendendo
	float u = (UV.x - 0.5) / (0.55 + 0.45 * UV.y) + 0.5;
	float raggi = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float c = fract(fi * 0.381 + seme + 0.03 * sin(TIME * 0.13 + fi * 2.1));
		float l = 0.018 + 0.040 * fract(fi * 0.73 + seme * 3.0);
		raggi += exp(-(((u - c) / l) * ((u - c) / l))) * (0.45 + 0.55 * sin(TIME * (0.21 + 0.07 * fi) + fi * 1.9 + seme * 9.0));
	}
	raggi = max(raggi, 0.0) * (0.75 + 0.5 * textureLod(rumore, vec2(u * 0.6, UV.y * 0.15 - TIME * 0.01), 2.0).r);
	float bordi = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float giu = pelo - y_mondo;
	float alto = smoothstep(0.0, 0.05, giu) * exp(-giu * 0.75);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	float morbido = clamp((VERTEX.z - v.z / v.w) * 1.5, 0.0, 1.0);
	ALBEDO = tinta * raggi * bordi * alto * morbido * forza * (1.0 + lampo * 1.6);
	ALPHA = 1.0;
}
