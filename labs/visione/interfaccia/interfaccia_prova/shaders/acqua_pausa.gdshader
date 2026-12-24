// La pausa: l'acqua sale sullo schermo e il gioco resta sotto. Una sola passata a tutto schermo (CanvasLayer 99, sotto le
// voci del menu a 100). Lei non e un modello: luce, nastri e occhio sono disegnati qui, quindi costa come il glitch.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float livello : hint_range(0.0, 1.0) = 1.0;      // 0 asciutto, 1 tutto sotto
uniform float tempo = 0.0;                                // si passa da fuori: gira anche in pausa e nei test e fisso
uniform float rollio = 0.0;                               // radianti: lo stesso rollio della nave
uniform vec2 lei = vec2(0.86, 0.26);                      // dove sta la sua luce (UV)
uniform float rosa : hint_range(0.0, 1.0) = 0.0;          // quanto e vicina
uniform float occhio : hint_range(0.0, 1.0) = 0.0;        // 0 niente, 1 contro il vetro
uniform vec2 guarda = vec2(0.0);                          // dove guarda (-1..1), la voce scelta
uniform float palpebra : hint_range(0.0, 1.0) = 0.0;
uniform vec3 colore_lei : source_color = vec3(1.0, 0.30, 0.66);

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
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.03 + 7.1) * 0.28 + n2(p * 4.1 + 3.3) * 0.17; }

void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 q = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
	// il pelo: sale col livello, s'inclina col rollio, e mosso
	float onda = sin(q.x * 7.0 + tempo * 2.1) * 0.010 + sin(q.x * 17.0 - tempo * 3.3) * 0.004 + (fbm(vec2(q.x * 3.0, tempo * 0.7)) - 0.5) * 0.03;
	float pelo = mix(1.06, -0.10, livello) + q.x * tan(rollio) + onda * smoothstep(1.0, 0.85, livello);
	float d = uv.y - pelo;                 // >0 = sott'acqua
	float sotto = smoothstep(0.0, 0.004, d);
	// fuori dall'acqua l'immagine com'e
	vec3 fuori = textureLod(schermo, uv, 0.0).rgb;
	// sotto: rifratta, sfocata, assorbita (il rosso muore per primo)
	vec2 w = vec2(sin(uv.y * 23.0 + tempo * 1.3) + 0.5 * sin(uv.y * 47.0 - tempo * 2.1), cos(uv.x * 19.0 + tempo * 1.1)) * 0.0045;
	w += vec2(0.0, 0.03) * exp(-abs(d) * 60.0);
	vec3 im = textureLod(schermo, clamp(uv + w, vec2(0.002), vec2(0.998)), 2.6).rgb;
	float prof = clamp(d * 1.1, 0.0, 1.0);
	vec3 tr = exp(-vec3(2.6, 0.9, 0.75) * (0.35 + prof * 0.9));
	vec3 acqua = mix(vec3(0.020, 0.075, 0.088), vec3(0.002, 0.008, 0.013), smoothstep(0.0, 0.9, prof));
	vec3 col = im * tr * 0.75 + acqua;
	// la colonna delle voci a sinistra affonda nel buio (si legge sempre)
	col *= mix(0.30, 1.0, smoothstep(0.05, 0.62, uv.x));
	// lame di luce dall'alto
	float lame = pow(max(fbm(vec2(q.x * 5.0 - q.y * 1.4 + tempo * 0.10, tempo * 0.13)), 0.0), 3.0);
	col += vec3(0.05, 0.13, 0.14) * lame * smoothstep(0.75, 0.0, uv.y) * 0.9;
	// lei: un alone che respira, coi nastri che pendono
	vec2 pl = vec2((uv.x - lei.x) * asp, uv.y - lei.y);
	float torb = 0.75 + 0.5 * fbm(pl * 6.0 + vec2(tempo * 0.12, -tempo * 0.17));
	float r = length(pl * vec2(1.0, 0.86));
	float alone = exp(-r * mix(11.0, 3.6, rosa)) * torb;
	float cuore = 0.86 + 0.14 * sin(tempo * 1.9);
	float nastri = 0.0;
	for (int k = 0; k < 7; k++) {
		float fk = float(k) - 3.0;
		float x = fk * (0.028 + 0.05 * max(pl.y, 0.0)) + 0.030 * sin(pl.y * 9.0 - tempo * 0.8 + fk * 1.7) * smoothstep(0.0, 0.3, pl.y);
		float largo = 0.005 + 0.006 * h1(vec2(fk, 2.0));
		nastri += smoothstep(largo + 0.010, largo * 0.4, abs(pl.x - x)) * smoothstep(0.02, 0.12, pl.y) * exp(-max(pl.y, 0.0) * 2.6);
	}
	col += colore_lei * colore_lei * (alone * 0.85 + nastri * 0.30) * rosa * cuore;
	// l'occhio contro il vetro, fuori fuoco finche e lontano
	if (occhio > 0.001) {
		float sf = mix(0.10, 0.012, occhio);
		float R = mix(0.05, 0.20, occhio);
		float ro = length(pl);
		vec2 gi = guarda * R * 0.34;
		float ri = length(pl - gi);
		float ang = atan(pl.y - gi.y, pl.x - gi.x);
		float sclera = smoothstep(R + sf, R - sf, ro);
		float iride = smoothstep(R * 0.62 + sf * 0.6, R * 0.62 - sf * 0.6, ri);
		float fibre = 0.72 + 0.28 * sin(ang * 46.0 + 3.0 * n2(vec2(ang * 6.0, ri * 30.0)));
		float pupilla = smoothstep(R * 0.25 + sf * 0.5, R * 0.25 - sf * 0.5, ri);
		float bordo = smoothstep(sf * 0.9 + 0.006, 0.0, abs(ri - R * 0.62)) * 0.7;
		vec3 oc = vec3(0.46, 0.36, 0.40) * (1.0 - 0.75 * smoothstep(R * 0.55, R, ro));
		oc = mix(oc, mix(vec3(0.62, 0.17, 0.36), vec3(0.95, 0.50, 0.68), smoothstep(0.0, R * 0.62, ri)) * fibre, iride);
		oc = mix(oc, vec3(0.05, 0.008, 0.02), max(pupilla, bordo));
		// la palpebra scende dall'alto, come negli occhi delle bambole
		float pal = smoothstep(-0.012, 0.012, (-R + 2.0 * R * palpebra) - pl.y + 0.10 * R * cos(pl.x / R * 1.4));
		oc = mix(oc, vec3(0.055, 0.050, 0.115), pal);
		oc += vec3(0.8, 0.9, 1.0) * smoothstep(0.016, 0.0, length(pl - vec2(-R * 0.36, -R * 0.40))) * 0.5 * (1.0 - pal);
		col = mix(col, oc * 0.62, sclera * smoothstep(0.0, 0.35, occhio) * 0.92);
	}
	// la grana dell'acqua: particelle in sospensione, tonde, a due profondita
	for (int k = 0; k < 2; k++) {
		vec2 g = vec2(uv.x * asp, uv.y - tempo * (0.004 + 0.005 * float(k))) * (26.0 + 22.0 * float(k));
		vec2 id = floor(g), f = fract(g) - 0.5;
		vec2 o = (vec2(h1(id + 3.1), h1(id + 9.7)) - 0.5) * 0.7;
		float vive = step(0.86, h1(id + 17.3 * float(k)));
		col += vec3(0.07, 0.12, 0.13) * vive * smoothstep(0.075, 0.0, length(f - o)) * (0.35 + rosa * 0.9) * (0.5 + 0.5 * sin(tempo + 6.0 * h1(id)));
	}
	// il menisco
	float men = exp(-abs(d) * 420.0) * smoothstep(1.0, 0.98, livello);
	vec3 c = mix(fuori, col, sotto) + vec3(0.35, 0.55, 0.60) * men * (0.4 + 0.6 * dot(fuori, vec3(0.33)) * 3.0);
	COLOR = vec4(c, 1.0);
}
