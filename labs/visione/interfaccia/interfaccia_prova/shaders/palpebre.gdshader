// Il nero fra la morte e la ripartenza: l'interno delle tue palpebre. Chi ti riporta indietro passa davanti con la sua
// luce: rosa lei, turchese i bambini. apertura 0 chiuse, 1 aperte (e lo shader si puo togliere).
shader_type canvas_item;
render_mode unshaded;
uniform float apertura : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
uniform vec3 luce : source_color = vec3(1.0, 0.30, 0.62);
uniform float forza : hint_range(0.0, 1.0) = 0.6;
uniform float passo = 3.2;       // secondi perche la luce attraversi (ti porta in braccio)
float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 q = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
	// le due palpebre: archi che si aprono (quella di sopra di piu)
	float arco = 0.30 * (1.0 - pow(abs(q.x) / (0.5 * asp), 2.0));
	float a = apertura;
	float su = 0.03 - a * (0.62 + arco);
	float giu = 0.03 + a * (0.42 + arco * 0.8);
	float bordo = mix(0.030, 0.16, a);
	float aperto = smoothstep(su - bordo, su + bordo, q.y) * smoothstep(giu + bordo, giu - bordo, q.y) * smoothstep(0.0, 0.05, a);
	// la luce che passa, dietro la pelle
	float cx = mix(0.95, -0.95, fract(tempo / passo)) * asp * 0.75;
	float cy = -0.06 + 0.05 * sin(tempo * 1.7);
	float g = exp(-length((q - vec2(cx, cy)) * vec2(0.9, 1.25)) * 2.2);
	// i capillari: creste sottili a due scale, appena accennati, si vedono solo dove passa la luce
	vec2 v = q * 5.0 + vec2(n2(q * 4.0), n2(q * 4.0 + 9.0)) * 1.6;
	float c1 = 1.0 - abs(n2(v) * 2.0 - 1.0);
	float c2 = 1.0 - abs(n2(v * 2.3 + 5.0) * 2.0 - 1.0);
	float vene = smoothstep(0.93, 1.0, c1) * 0.55 + smoothstep(0.95, 1.0, c2) * 0.35;
	float pelle = 0.80 + 0.28 * n2(q * 3.0 + 4.0) + 0.10 * n2(q * 60.0);
	vec3 col = vec3(0.007, 0.0015, 0.0022) + luce * luce * vec3(1.0, 0.55, 0.60) * g * pelle * 0.36 * forza;
	col *= 1.0 - 0.22 * vene * smoothstep(0.05, 0.4, g);
	COLOR = vec4(col, 1.0 - aperto);
}
