// Le particelle sospese nell'acqua del titolo: puntini fuori fuoco che si accendono vicino alla luce rosa.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 luce = vec3(0.0);
uniform vec3 rosa = vec3(1.0, 0.32, 0.62);
uniform vec3 freddo = vec3(0.10, 0.17, 0.20);
uniform float pelo = 2.0;
uniform float forza = 1.0;
varying vec3 p;
varying float sfuoca;
void vertex() {
	p = MODEL_MATRIX[3].xyz;
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	sfuoca = clamp(abs(-v.z - 5.5) / 4.5, 0.0, 1.0);
	v.xy += VERTEX.xy * s * (1.0 + sfuoca * 2.2);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float disco = mix(smoothstep(1.0, 0.0, r) * 1.6, smoothstep(1.0, 0.7, r) * 0.12, sfuoca);
	float d = distance(p, luce);
	vec3 c = freddo + rosa * 1.7 / (0.25 + d * d);
	ALBEDO = c * disco * forza * step(p.y, pelo - 0.03);
	ALPHA = 1.0;
}
