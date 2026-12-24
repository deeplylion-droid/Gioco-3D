// La corsa nei tubi vista dall'occhio: i bordi si allungano (solo oltre il 60% del raggio), le gocce scappano verso i
// bordi, il rosa di lei entra dagli angoli, lo schiaffo d'acqua e il nero dei sipari, il flash della foto.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D rumore : repeat_enable, filter_linear;
uniform float corsa = 0.0;       // 0-1: quanto si va forte
uniform float bagnato = 0.0;     // 0-1: gocce sulla lente
uniform float schiaffo = 0.0;    // 0-1: l'acqua in faccia ai sipari
uniform float buio = 0.0;        // bordi scuri quando lei e' addosso
uniform float nero = 0.0;
uniform float bianco = 0.0;
uniform float tempo = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q) / 1.4142;
	vec2 qa = (UV - 0.5) * asp;
	float ra = length(qa);
	// gocce: settori intorno al centro, ognuno con la sua striscia che scappa in fuori
	float ang = atan(qa.y, qa.x);
	float sett = floor((ang / TAU + 0.5) * 46.0);
	float hs = h(vec2(sett, 3.0));
	float giro = floor(tempo * (0.7 + hs) + hs * 7.0);
	float fase = fract(tempo * (0.7 + hs) + hs * 7.0);
	float vivo = step(1.0 - bagnato * 0.55, h(vec2(sett, giro)));
	float du = (fract((ang / TAU + 0.5) * 46.0) - 0.5) + 0.25 * (h(vec2(giro, sett)) - 0.5);
	float testa = mix(0.30, 1.05, fase * fase);
	float coda = mix(0.02, 0.16, fase);
	float lungo = smoothstep(testa - coda, testa, ra) * (1.0 - smoothstep(testa, testa + 0.012, ra));
	float larga = ra * TAU / 46.0 * abs(du);
	float goccia = vivo * lungo * smoothstep(0.0075, 0.002, larga);
	// lo schiaffo ai sipari: una lamina d'acqua che cola
	float lam = texture(rumore, vec2(UV.x * 1.3, UV.y * 0.35 - tempo * 0.9)).r;
	float lam2 = texture(rumore, vec2(UV.x * 2.9 + 0.3, UV.y * 0.6 - tempo * 1.7)).r;
	vec2 piega = vec2(lam - 0.5, lam2 - 0.5) * 0.16 * schiaffo;
	piega += normalize(qa + 0.0001) / asp * goccia * -0.035;
	vec2 uv = UV + piega;
	vec3 c = vec3(0.0);
	float lungo_sfoca = corsa * 0.075 * smoothstep(0.42, 1.0, r);
	float pesi = 0.0;
	float dit = h(FRAGCOORD.xy);
	for (int i = 0; i < 8; i++) {
		float k = (float(i) + dit) / 8.0;
		c += textureLod(schermo, uv - (uv - 0.5) * lungo_sfoca * k, 0.0).rgb;
		pesi += 1.0;
	}
	c /= pesi;
	c += vec3(0.75, 0.88, 1.0) * goccia * (0.05 + dot(c, vec3(0.5)));
	c = mix(c, c * 0.75 + vec3(0.20, 0.24, 0.25) * lam, schiaffo * 0.6);
	c *= 1.0 - buio * smoothstep(0.45, 1.0, r);
	c = mix(c, vec3(1.0, 0.97, 0.90), bianco);
	c *= 1.0 - nero;
	COLOR = vec4(c, 1.0);
}
