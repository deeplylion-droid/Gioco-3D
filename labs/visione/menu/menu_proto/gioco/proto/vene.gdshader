// Sotto il pelo dell'acqua i tentacoli si accendono (la luce sale dal basso); sopra restano vinile spento.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float pelo = 2.0;
uniform float vita = 1.0;
uniform float sale = 0.0;   // quanto la luce sale oltre il pelo (m)
varying float y_mondo;
varying float dist;
void vertex() {
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float m = 1.0 - smoothstep(pelo + sale - 0.12, pelo + sale + 0.02, y_mondo);
	vec3 e = texture(tex, UV).rgb;
	float onda = 0.75 + 0.25 * sin(y_mondo * 9.0 - TIME * 2.2);
	ALBEDO = e * vec3(1.0, 0.34, 0.62) * m * vita * onda * exp(-dist * 0.12);
	ALPHA = 1.0;
}
