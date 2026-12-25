// Il nastro di lei che scende nella colonna e sale dalla vasca: velo pieghettato, i bordi accesi, bagnato.
// "quanto" è fin dove è arrivato (0-1 lungo il nastro); "molle" lo affloscia quando resta senz'acqua.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always;
uniform float quanto = 0.0;
uniform float molle = 0.0;
uniform float tempo = 0.0;
void vertex() {
	float libero = smoothstep(0.55, 1.0, UV.y);
	VERTEX += vec3(sin(tempo * 2.1 + UV.y * 9.0), 0.0, cos(tempo * 1.7 + UV.y * 7.0)) * 0.03 * libero;
	VERTEX.y -= molle * molle * libero * 1.4;
}
void fragment() {
	if (UV.y > quanto) {
		discard;
	}
	float x = UV.x * 2.0 - 1.0;
	float piega = 0.5 + 0.5 * sin(x * 7.0 + sin(UV.y * 40.0) * 0.9);
	float bordo = smoothstep(0.70, 0.98, abs(x));
	ALBEDO = vec3(0.55, 0.06, 0.26);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	EMISSION = (vec3(1.0, 0.15, 0.50) * (0.22 + 0.45 * piega + bordo) + vec3(1.0, 0.6, 0.8) * bordo * 0.25) * (1.0 - 0.8 * molle);
	ALPHA = 0.94 * (1.0 - molle * molle);
}
