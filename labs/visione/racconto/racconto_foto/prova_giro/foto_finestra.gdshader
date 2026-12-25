shader_type spatial;
render_mode unshaded, cull_back;
// La Polaroid di sempre con finestra = 0; una finestra sulla stanza di allora con finestra = 1.
// La direzione viene da SCREEN_UV e dal campo vero della camera: cosi' vale anche con fov_override e z_clip_scale delle mani.
uniform sampler2D allora : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 base_x; uniform vec3 base_y; uniform vec3 base_z;
uniform float mezzo_campo = 0.4112;
uniform float tan_mezzo_fov = 0.6009;
uniform float finestra : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 n = SCREEN_UV * 2.0 - 1.0;
	vec3 v = vec3(n.x * tan_mezzo_fov * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -n.y * tan_mezzo_fov, -1.0);
	vec3 d = mat3(INV_VIEW_MATRIX) * v;
	vec2 p = vec2(dot(d, base_x), -dot(d, base_y)) / dot(d, base_z);
	vec2 uv = mix(UV, p / (2.0 * mezzo_campo) + 0.5, finestra);
	ALBEDO = textureLod(allora, uv, 0.0).rgb;
}
