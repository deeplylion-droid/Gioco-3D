shader_type spatial;
// La garza sull'occhio sinistro (RicoveroInfermeria): la trama larga dei fili fuori fuoco, più fitta verso il bordo esterno,
// l'orlo sfilacciato verso il naso. Si vede appena attraverso.
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled;

uniform float strappo : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;

float caso(float x) {
	return fract(sin(x * 91.7) * 4371.3);
}

float filo(float x, float passo) {
	float i = floor(x / passo);
	float f = fract(x / passo) - 0.5 + (caso(i) - 0.5) * 0.35;
	return smoothstep(0.36, 0.10, abs(f)) * (0.7 + 0.3 * caso(i + 3.0));
}

void fragment() {
	vec2 q = UV;
	float onda = sin(q.y * 9.0 + 1.0) * 0.012 + sin(q.y * 23.0) * 0.005;
	float bordo = 0.93 + onda + 0.03 * caso(floor(q.y * 70.0));
	float dentro = smoothstep(bordo + 0.035, bordo - 0.035, q.x);
	vec2 s = q + vec2(sin(q.y * 14.0) * 0.004, sin(q.x * 11.0) * 0.006);
	float a = filo(s.x, 0.021);
	float b = filo(s.y, 0.015);
	float trama = max(a, b) * 0.75 + a * b * 0.25;
	// la luce della stanza la tinge: quello che c'è dietro, molto sfocato
	vec3 dietro = textureLod(schermo, SCREEN_UV, 5.5).rgb;
	vec3 vicino = textureLod(schermo, SCREEN_UV, 3.0).rgb;
	vec3 tela = dietro * vec3(1.05, 1.0, 0.93) * (0.55 + 0.75 * trama) + vec3(0.012, 0.011, 0.010) * trama;
	ALBEDO = mix(vicino, tela, 0.55 + 0.35 * trama);
	ALPHA = dentro * (1.0 - smoothstep(0.75, 1.0, strappo));
}
