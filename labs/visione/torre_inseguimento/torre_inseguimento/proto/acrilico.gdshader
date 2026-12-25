// L'anello sul mare: acrilico trasparente bagnato, cerchi d'acciaio ogni 3 m, pioggia fuori che scappa indietro.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform float lampo = 0.0;
varying float vs; varying float va;
void vertex() { vs = UV.y; va = UV.x * TAU; }
void fragment() {
	float g = abs(fract(vs / 3.0) - 0.5) * 3.0; g = 1.5 - g;
	float cerchio = 1.0 - smoothstep(0.045, 0.06, g);
	float fondo = cos(va);
	float f1 = texture(rumore, vec2(UV.x * 7.0, (vs - TIME * 11.0) * 0.04)).r;
	float letto = smoothstep(0.62, 0.88, fondo);
	float f3 = texture(rumore, vec2(UV.x * 19.0 + 0.2, (vs - TIME * 13.0) * 0.09)).r;
	float schiuma = letto * smoothstep(0.62, 0.9, f1 * 0.7 + f3 * 0.42);
	float riv = texture(rumore, vec2(UV.x * 31.0 + sin(vs * 0.7) * 0.02, (vs + TIME * 2.0) * 0.03)).r;
	float tr = texture(rumore, vec2(UV.x * 13.0, (vs + TIME * 3.0) * 0.21)).r;
	float pioggia = smoothstep(0.66, 0.80, riv) * smoothstep(0.45, 0.65, tr) * (1.0 - letto);
	float taglio = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.55, 0.65, 0.7), vec3(0.10, 0.10, 0.11), cerchio);
	ALPHA = clamp(0.03 + 0.26 * taglio + 0.30 * schiuma + 0.20 * pioggia + cerchio, 0.0, 1.0);
	METALLIC = cerchio * 0.8; ROUGHNESS = mix(0.05, 0.4, cerchio);
	EMISSION = vec3(0.72, 0.82, 1.0) * lampo * (pioggia * 0.5 + schiuma * 0.35 + taglio * 0.12) * (1.0 - cerchio);
	NORMAL_MAP = vec3(0.5 + (riv - 0.5) * pioggia * 0.6, 0.5, 1.0);
}
