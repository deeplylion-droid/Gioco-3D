// Lontano, tutt'intorno all'anello: la pioggia che chiude l'orizzonte e copre la fine del mare. UV.y = 0 in alto, 1 in basso.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 orizzonte : source_color = vec3(0.10, 0.125, 0.17);
uniform float lampo = 0.0;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
void fragment() {
	float veli = texture(rumore, vec2(UV.x * 5.0 + TIME * 0.004, UV.y * 0.35 - TIME * 0.02)).r;
	float veli2 = texture(rumore, vec2(UV.x * 13.0 - TIME * 0.006, UV.y * 0.22 - TIME * 0.05)).r;
	ALBEDO = orizzonte * (0.16 + 0.9 * lampo) * mix(0.75, 1.25, veli * 0.6 + veli2 * 0.4);
	ALPHA = smoothstep(0.0, 0.62, UV.y + (veli - 0.5) * 0.35);
}
