shader_type spatial;
// Il vetro nero dell'oblo' quando la luce di lei se n'e' andata: uno specchio.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D riflesso : source_color, filter_linear;
uniform float quanto = 0.0;
void fragment() {
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	vec3 c = texture(riflesso, uv).rgb;
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = c * (1.0 - 0.45 * r * r) * vec3(0.86, 0.95, 1.0);
	ALPHA = quanto;
}
