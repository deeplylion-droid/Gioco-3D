// Le vene di lei nel titolo: sotto il pelo dell'acqua i tentacoli si accendono, sopra restano vinile spento. La
// quota sale con la possessione (MenuScena.sale). Strato sommato sopra il materiale dei tentacoli (next_pass).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float pelo = 2.0;
uniform float vita = 1.0;
/** Quanto la luce sale oltre il pelo (m). */
uniform float sale = 0.0;
uniform vec3 tinta = vec3(1.0, 0.34, 0.62);
varying float y_mondo;
varying float dist;
void vertex() {
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float q = pelo + sale;
	float m = 1.0 - smoothstep(q - 0.14, q + 0.02, y_mondo);
	// il fronte che sale è più chiaro di quello che si lascia dietro
	float fronte = exp(-abs(y_mondo - q + 0.08) * 14.0) * smoothstep(0.0, 0.05, sale);
	vec3 e = texture(tex, UV).rgb;
	float onda = 0.72 + 0.28 * sin(y_mondo * 8.0 - TIME * 2.2);
	ALBEDO = e * tinta * (m * onda + fronte * 1.6) * vita * exp(-dist * 0.10);
	ALPHA = 1.0;
}
