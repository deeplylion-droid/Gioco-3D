// Un nastro di lei: velo pieghettato, i bordi accesi, bagnato.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always;
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float piega = 0.5 + 0.5 * sin(x * 7.0 + sin(UV.y * 40.0) * 0.9);
	float bordo = smoothstep(0.70, 0.98, abs(x));
	ALBEDO = vec3(0.55, 0.06, 0.26);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	EMISSION = vec3(1.0, 0.15, 0.50) * (0.22 + 0.45 * piega + 1.0 * bordo) + vec3(1.0, 0.6, 0.8) * bordo * 0.25;
	ALPHA = 0.94;
}
