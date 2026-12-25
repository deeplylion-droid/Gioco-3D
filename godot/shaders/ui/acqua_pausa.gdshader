// La pausa: l'acqua sale sullo schermo e il gioco resta sotto, fermo. Una passata a tutto schermo (livello 99, sotto le voci
// a 100). Lei sta fra il mondo e le parole: prima una luce rosa coi suoi nastri, poi il suo occhio vero (assets/ui/pausa/
// occhio.webp, il modello del gioco) contro il vetro, fuori fuoco. La muove scripts/ui/menu/pausa.gd.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D occhi : source_color, filter_linear_mipmap, repeat_disable;
uniform float livello : hint_range(0.0, 1.0) = 1.0;       // 0 asciutto, 1 tutto sotto
uniform float tempo = 0.0;                                // da fuori: gira anche in pausa, e negli scatti sta fermo
uniform float rollio = 0.0;                               // radianti: quello della nave
uniform float nera : hint_range(0.0, 1.0) = 0.0;          // 0 vasca chiara, 1 dopo il blackout
uniform vec2 lei = vec2(0.86, 0.26);                      // dove sta la sua luce (UV)
uniform float rosa : hint_range(0.0, 1.0) = 0.0;          // quanto è vicina
uniform float occhio : hint_range(0.0, 1.0) = 0.0;        // 0 niente, 1 contro il vetro
uniform float guarda : hint_range(-1.0, 1.0) = 0.0;       // -1 in alto, 1 in basso: la voce scelta
uniform float palpebra : hint_range(0.0, 1.0) = 0.0;
uniform float gocce : hint_range(0.0, 1.0) = 0.0;         // sul vetro, quando l'acqua se n'è andata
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

float fbm(vec2 p) {
	return n2(p) * 0.55 + n2(p * 2.03 + 7.1) * 0.28 + n2(p * 4.1 + 3.3) * 0.17;
}

// la rete di luce sul fondo di una vasca
float rete(vec2 p, float t) {
	vec2 q = p + vec2(n2(p * 1.3 + t * 0.21), n2(p * 1.3 - t * 0.17 + 5.0)) * 0.9;
	float a = 1.0 - abs(n2(q * 2.0 + t * 0.13) * 2.0 - 1.0);
	float b = 1.0 - abs(n2(q * 2.3 - t * 0.11 + 9.0) * 2.0 - 1.0);
	return smoothstep(0.55, 1.0, a * b) * (0.6 + 0.4 * a);
}

// un riquadro dell'atlante 2x2 (0 su, 1 mezzo, 2 giù, 3 chiuso)
vec3 riquadro(vec2 p, float quale, float sfoca) {
	vec2 o = vec2(mod(quale, 2.0), floor(quale * 0.5)) * 0.5;
	return textureLod(occhi, o + clamp(p, vec2(0.02), vec2(0.98)) * 0.5, sfoca).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 q = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
	float onda = sin(q.x * 7.0 + tempo * 2.1) * 0.010 + sin(q.x * 17.0 - tempo * 3.3) * 0.004 + (fbm(vec2(q.x * 3.0, tempo * 0.7)) - 0.5) * 0.03;
	float pelo = mix(1.16, -0.16, livello) + q.x * tan(rollio) + onda;
	float d = uv.y - pelo;                 // sopra lo zero = sott'acqua
	float sotto = smoothstep(0.0, 0.004, d);

	// fuori dall'acqua: il mondo com'è, con le gocce rimaste sul vetro (ognuna lo mostra capovolto)
	vec2 su = uv;
	float bordo_goccia = 0.0;
	if (gocce > 0.0) {
		vec2 g = vec2(uv.x * asp, uv.y - (1.0 - gocce) * 0.03) * 5.0;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5 - (vec2(h1(id + 2.3), h1(id + 8.9)) - 0.5) * 0.6;
		float r = mix(0.05, 0.17, h1(id + 4.7)) * smoothstep(0.0, 0.25, gocce - h1(id + 1.9) * 0.6);
		f.y *= 0.82;
		float l = length(f);
		float dentro = step(0.45, h1(id)) * (1.0 - smoothstep(r * 0.82, r, l)) * step(0.001, r);
		su = mix(uv, uv - vec2(f.x / asp, f.y) * 0.75, dentro);
		bordo_goccia = dentro * smoothstep(r * 0.45, r, l) * 0.55 - dentro * (1.0 - smoothstep(0.0, r * 0.2, length(f + r * 0.35))) * 0.5;
	}
	vec3 fuori = textureLod(schermo, clamp(su, vec2(0.002), vec2(0.998)), 0.0).rgb * (1.0 - bordo_goccia);
	vec3 col = fuori;
	if (sotto > 0.0) {
		// rifratta, sfocata, assorbita (il rosso muore per primo)
		vec2 w = vec2(sin(uv.y * 23.0 + tempo * 1.3) + 0.5 * sin(uv.y * 47.0 - tempo * 2.1), cos(uv.x * 19.0 + tempo * 1.1)) * 0.0045;
		w += vec2(0.0, 0.03) * exp(-abs(d) * 60.0);
		vec3 im = vec3(0.0);
		for (int k = 0; k < 5; k++) {
			float a = float(k) * 1.2566 + 0.4;
			im += textureLod(schermo, clamp(uv + w + vec2(cos(a) / asp, sin(a)) * 0.006, vec2(0.002), vec2(0.998)), 2.6).rgb;
		}
		im *= 0.2;
		float prof = clamp(d * 1.1, 0.0, 1.0);
		vec3 tr = exp(-mix(vec3(1.5, 0.42, 0.34), vec3(2.6, 0.9, 0.75), nera) * (0.35 + prof * 0.9));
		vec3 chiara = mix(vec3(0.040, 0.260, 0.275), vec3(0.008, 0.085, 0.110), smoothstep(0.0, 0.9, prof));
		vec3 scura = mix(vec3(0.016, 0.060, 0.070), vec3(0.002, 0.008, 0.012), smoothstep(0.0, 0.9, prof));
		col = im * tr * mix(0.95, 0.75, nera) + mix(chiara, scura, nera);
		// luce dall'alto: lame, e nella vasca chiara la rete che balla
		float lame = pow(max(fbm(vec2(q.x * 5.0 - q.y * 1.4 + tempo * 0.10, tempo * 0.13)), 0.0), 3.0);
		col += mix(vec3(0.10, 0.30, 0.31), vec3(0.045, 0.11, 0.12), nera) * lame * smoothstep(0.75, 0.0, uv.y) * 0.9;
		col += vec3(0.12, 0.34, 0.33) * rete(vec2(q.x * 2.2, q.y * 3.4), tempo) * (1.0 - nera) * smoothstep(0.05, 0.8, prof) * 0.5;
		// la colonna delle voci affonda nel buio: si legge sempre
		col *= mix(mix(0.42, 0.30, nera), 1.0, smoothstep(0.08, 0.58, uv.x));

		// lei: un alone che respira, coi nastri che pendono
		vec2 pl = vec2((uv.x - lei.x) * asp, uv.y - lei.y);
		if (rosa > 0.001) {
			float torb = 0.72 + 0.56 * fbm(pl * 6.0 + vec2(tempo * 0.12, -tempo * 0.17));
			float r = length(pl * vec2(1.0, 0.86));
			float alone = exp(-r * mix(10.0, 3.8, rosa)) * torb;
			float cuore = 0.88 + 0.12 * sin(tempo * 1.9);
			float nastri = 0.0;
			for (int k = 0; k < 7; k++) {
				float fk = float(k) - 3.0;
				float giu = max(pl.y, 0.0);
				float x = fk * (0.026 + 0.055 * giu) + (0.022 + 0.05 * giu) * sin(pl.y * 7.0 - tempo * 0.7 + fk * 1.7) * smoothstep(0.0, 0.3, pl.y);
				float largo = 0.004 + 0.007 * h1(vec2(fk, 2.0));
				nastri += smoothstep(largo + 0.014, 0.0, abs(pl.x - x)) * smoothstep(0.04, 0.16, pl.y) * exp(-giu * 3.0);
			}
			vec3 lume = colore_lei * colore_lei;
			col += lume * (alone * 0.80 + nastri * 0.22) * rosa * cuore;
		}
		// l'occhio: esce dal buio piano, sfocato, e si mette a fuoco quel tanto che basta
		if (occhio > 0.001) {
			float meta_lato = mix(0.20, 0.375, occhio);                 // mezzo riquadro: l'iride viene di 150 px a 720
			vec2 p = pl / meta_lato * 0.5 + vec2(0.46, 0.50);
			float maschera = smoothstep(0.54, 0.20, length((p - vec2(0.46, 0.50)) * vec2(1.0, 1.04)) + (fbm(pl * 7.0 + tempo * 0.05) - 0.5) * 0.10);
			if (maschera > 0.0) {
				p += vec2(sin(uv.y * 15.0 + tempo * 0.9), cos(uv.x * 13.0 + tempo * 0.7)) * 0.003;
				float sf = mix(5.0, 2.1, occhio);
				float g = guarda + 1.0;
				vec3 oc = vec3(0.0);
				for (int k = 0; k < 4; k++) {
					float a = float(k) * 1.5708 + 0.78;
					vec2 pp = p + vec2(cos(a), sin(a)) * mix(0.03, 0.007, occhio);
					oc += mix(riquadro(pp, min(floor(g), 1.0), sf), riquadro(pp, min(floor(g), 1.0) + 1.0, sf), g - min(floor(g), 1.0));
				}
				oc *= 0.25;
				oc = mix(oc, riquadro(p, 3.0, sf), palpebra);
				// l'acqua fra lei e te: meno chiaro, meno contrasto, un velo del suo colore
				oc = pow(oc, vec3(1.25)) * vec3(0.52, 0.42, 0.50) + colore_lei * colore_lei * 0.03;
				col = mix(col, oc, maschera * smoothstep(0.0, 0.45, occhio) * 0.94);
			}
		}
		// particelle in sospensione, a due profondità
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			vec2 g = vec2(uv.x * asp + 0.01 * sin(tempo * 0.3 + uv.y * 4.0), uv.y - tempo * (0.004 + 0.005 * fk)) * (26.0 + 22.0 * fk);
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5 - (vec2(h1(id + 3.1), h1(id + 9.7)) - 0.5) * 0.7;
			float vive = step(0.86, h1(id + 17.3 * fk));
			col += vec3(0.07, 0.12, 0.13) * vive * smoothstep(0.075, 0.0, length(f)) * (0.35 + rosa * 0.7) * (0.5 + 0.5 * sin(tempo + 6.0 * h1(id)));
		}
		col = mix(fuori, col, sotto);
	}
	// il menisco: un filo di luce presa dal mondo
	float men = exp(-abs(d) * 420.0);
	col += vec3(0.30, 0.50, 0.55) * men * (0.25 + 1.8 * dot(fuori, vec3(0.33)));
	COLOR = vec4(col, 1.0);
}
