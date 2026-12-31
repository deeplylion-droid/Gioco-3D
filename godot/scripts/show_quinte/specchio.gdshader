shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
// Il vetro dello specchio: non riflette niente. Polvere, macchie d'argento ai bordi, ditate all'altezza dei bambini e il
// tuo fiato quando sei vicino. Dietro c'e' la stanza gemella.
uniform vec2 misura = vec2(3.6, 1.5);
uniform vec2 fiato_p = vec2(0.0);
uniform float fiato = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.28 + noise(p * 4.3 + 9.1) * 0.17; }
void fragment() {
	vec2 m = vec2(UV.x, 1.0 - UV.y) * misura;
	vec2 b = min(m, misura - m);
	float bordo = min(b.x, b.y);
	// l'argento mangiato
	float nero = smoothstep(0.16, 0.0, bordo - 0.14 * fbm(m * 6.0) + 0.03);
	nero = max(nero, smoothstep(0.80, 0.86, fbm(m * 3.1 + 11.0)));
	float polvere = 0.035 + 0.05 * fbm(m * vec2(2.0, 7.0));
	float dita = 0.0;
	for (int i = 0; i < 7; i++) {
		vec2 c = vec2(0.5 + 2.7 * hash(vec2(float(i), 3.0)), 0.16 + 0.35 * hash(vec2(float(i), 8.0)));
		dita = max(dita, 0.16 * smoothstep(0.075, 0.03, length((m - c) * vec2(1.0, 0.8))) * noise(m * 60.0));
	}
	float f = fiato * smoothstep(0.24, 0.05, length((m - fiato_p) * vec2(1.0, 1.25)) + 0.05 * fbm(m * 14.0));
	float alone = clamp(polvere + dita + f * 0.62, 0.0, 0.9);
	// (dove l'argento comincia ad andarsene il nero vince subito sulla polvere: se no attorno al vetro correva una riga chiara)
	ALBEDO = mix(vec3(0.62, 0.60, 0.56), vec3(0.018, 0.015, 0.014), nero / max(nero + alone, 0.001));
	ALPHA = max(alone, nero * 0.96);
	ROUGHNESS = mix(0.12, 0.8, clamp(f + dita, 0.0, 1.0));
	SPECULAR = 0.6;
}
