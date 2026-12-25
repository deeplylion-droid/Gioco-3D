// L'acqua del mare che entra dai vetri rotti: una colonna che si sfilaccia cadendo; la luce di lei ci corre dentro.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 0.0;       // 0 chiusa, 1 piena
uniform float lei = 0.0;
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);
uniform float seme = 0.0;
uniform float battito_giu = -1.0;   // dove sta il colpo di luce lungo la colonna (0 in alto, 1 in basso)
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float giu = UV.y;
	float n = vn(vec2(UV.x * 7.0 + seme, giu * 9.0 - TIME * 5.0));
	VERTEX.xz *= 0.75 + 0.7 * n + 0.5 * giu;
}
void fragment() {
	float giu = UV.y;
	float v = TIME * 3.4;
	float fili = vn(vec2(UV.x * 26.0 + seme, giu * 5.0 - v)) * 0.6 + vn(vec2(UV.x * 61.0 + seme, giu * 11.0 - v * 1.5)) * 0.4;
	float vuoti = smoothstep(0.30 + 0.28 * giu, 0.78, fili + 0.25 * forza);
	float bordo = pow(abs(dot(NORMAL, VIEW)), 0.7);
	ALBEDO = vec3(0.55, 0.68, 0.70);
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
	ALPHA = clamp(vuoti * forza * (0.35 + 0.65 * bordo) * 0.85, 0.0, 1.0);
	float colpo = exp(-pow((giu - battito_giu) / 0.13, 2.0));
	EMISSION = colore_lei * lei * (0.16 + 0.55 * vuoti + 3.2 * colpo * (0.4 + vuoti)) + vec3(0.02, 0.07, 0.07) * forza;
}
