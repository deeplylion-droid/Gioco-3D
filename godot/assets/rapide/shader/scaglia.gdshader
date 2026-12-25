shader_type spatial;
// Una scaglia della tela: di qua la vernice, di là la trama grezza.
render_mode cull_disabled;
varying vec3 tinta;
void vertex() { tinta = COLOR.rgb; }
void fragment() {
	float trama = 0.90 + 0.10 * sin(UV.x * 150.0) * sin(UV.y * 150.0);
	float crepe = smoothstep(0.02, 0.06, abs(fract(UV.x * 2.3 + 0.35 * sin(UV.y * 5.0)) - 0.5));
	ALBEDO = FRONT_FACING ? tinta * trama * mix(0.6, 1.0, crepe) : vec3(0.30, 0.24, 0.16) * trama;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
