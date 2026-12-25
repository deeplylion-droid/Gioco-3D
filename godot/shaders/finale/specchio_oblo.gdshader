shader_type spatial;
// Il vetro nero dell'oblo' quando la luce di lei se n'e' andata: uno specchio.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D riflesso : source_color, filter_linear;
uniform float quanto = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	// bombato: ai bordi la stanza si stringe
	vec2 q = p * (0.72 + 0.28 * r * r);
	vec3 c = texture(riflesso, vec2(0.5 - q.x * 0.5, 0.5 + q.y * 0.5)).rgb;
	if (r > 1.0) discard;
	ALBEDO = c * (1.0 - 0.45 * r * r) * vec3(0.86, 0.95, 1.0) * 1.7;
	ALPHA = quanto;
}
