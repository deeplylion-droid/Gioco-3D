// La luce di lei dietro di lei, in fondo allo scivolo: un disco rosa di vapore che respira. Fa il controluce.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55);
uniform float forza = 1.0;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float n = texture(rumore, UV * 0.55 + vec2(TIME * 0.008, -TIME * 0.02)).r * 0.6 + texture(rumore, UV * 1.3 - vec2(0.0, TIME * 0.035)).r * 0.4;
	float a = pow(max(1.0 - r, 0.0), 1.6);
	ALBEDO = mix(rosa, vec3(1.0, 0.62, 0.78), a * 0.45) * a * mix(0.55, 1.25, n) * forza * (0.94 + 0.06 * sin(TIME * 1.5));
}
