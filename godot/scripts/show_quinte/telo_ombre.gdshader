shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Il telo del teatro d'ombre: lenzuoli dei bambini cuciti insieme, appesi a una corda. La luce che arriva da dietro
// passa attraverso la stoffa, filtrata dalla lastra della lavagna luminosa; bagnato si scurisce, si incolla e, quando il
// gioco lo permette (trasparente), diventa un vetro sporco.

// la lastra (SubViewport): colore = gelatina, nero = cartone
uniform sampler2D proiezione : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D bagnato : hint_default_black, repeat_disable, filter_linear;
uniform float usa_proiezione = 0.0;
// quanto le sagome della lastra tagliano anche la luce davanti
uniform float ombre_davanti = 0.0;
// sfocatura della lastra (px): la rotella della messa a fuoco
uniform float sfocato = 0.0;
uniform vec2 misura = vec2(16.8, 6.2);
uniform float trasmette = 0.85;
uniform float trasparente = 0.0;
// quanto si vede attraverso, al piu' (sotto, la stoffa resta)
uniform float limpido = 0.80;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// palmi e dita che premono da dietro: x, y (m, dall'angolo in basso a sinistra), raggio, spinta verso chi guarda
uniform vec4 palle[26];
uniform int quante_palle = 0;
// una mano che tira la stoffa: x, y, quanto
uniform vec3 strappo = vec3(0.0);
// il sipario che si apre: 0 chiuso, 1 raccolto ai lati
uniform float apertura = 0.0;
// il telo respira e pende con la nave
uniform float respiro = 0.03;
uniform float pende = 0.0;

varying vec3 v_proj;
varying float v_wet;
varying float v_seam;
varying vec2 v_m;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// quanto la stoffa sporge in un punto (m)
float sporge(vec2 p) {
	float giu = smoothstep(misura.y, 0.0, p.y);
	float piega = 0.040 * sin(p.x * 3.1 + sin(p.y * 0.7) * 0.8) + 0.018 * sin(p.x * 7.7 + 1.3 + 0.4 * sin(p.y * 1.9));
	piega += 0.012 * sin(p.x * 14.0 + p.y * 1.3) * giu;
	float aria = respiro * sin(TIME * 0.7 + p.x * 0.35) * giu;
	float h = 0.0;
	for (int i = 0; i < quante_palle; i++) {
		vec2 d = p - palle[i].xy;
		float r = palle[i].z;
		h = max(h, palle[i].w * exp(-dot(d, d) / (r * r)));
	}
	// la tenda intorno alle dita: la stoffa si tira e perde le pieghe
	float tenda = 0.0;
	for (int i = 0; i < quante_palle; i += 6) {
		vec2 d = p - palle[i].xy;
		tenda = max(tenda, palle[i].w * 0.45 * exp(-dot(d, d) / 0.22));
	}
	h = max(h, tenda);
	float tesa = smoothstep(0.0, 0.10, h);
	// lo strappo: una piega che corre dalla mano verso l'alto
	vec2 s = p - strappo.xy;
	float corre = strappo.z * 0.10 * exp(-s.x * s.x * 3.0) * smoothstep(-0.6, 0.4, s.y) * exp(-max(s.y, 0.0) * 0.5) * cos(s.x * 16.0);
	return (piega * (0.35 + 0.65 * giu) + aria) * (1.0 - tesa) + h + corre;
}

void vertex() {
	vec2 p = vec2(UV.x * misura.x, (1.0 - UV.y) * misura.y);
	v_m = p;
	float h = sporge(p);
	const float e = 0.03;
	float hx = sporge(p + vec2(e, 0.0)) - h;
	float hy = sporge(p + vec2(0.0, e)) - h;
	NORMAL = normalize(vec3(-hx / e, -hy / e, 1.0));
	VERTEX.z += h;
	VERTEX.y += pende * (p.x / misura.x - 0.5) * 0.4 * smoothstep(misura.y, 0.0, p.y);
	// aperto: ogni meta' si raccoglie verso il suo lato, con pieghe fitte
	float lato = p.x < misura.x * 0.5 ? -1.0 : 1.0;
	float bordo = misura.x * 0.5 * lato;
	float x = VERTEX.x;
	float a = smoothstep(0.0, 1.0, apertura);
	float raccolto = bordo + (x - bordo) * 0.11;
	VERTEX.x = mix(x, raccolto, a);
	VERTEX.z += a * 0.16 * sin(p.x * 9.0) ;
}

void fragment() {
	vec2 m = UV * misura;
	vec2 q = m / vec2(2.07, 1.55);
	float riga = floor(q.y);
	q.x += 0.35 * step(1.0, mod(riga, 2.0)) + 0.13 * riga;
	vec2 id = floor(q);
	vec2 c = fract(q);
	vec2 dal_bordo = min(c, 1.0 - c) * vec2(2.07, 1.55);   // in metri
	float orlo = min(dal_bordo.x, dal_bordo.y + 0.004 * sin(m.x * 9.0));
	float cucitura = 1.0 - smoothstep(0.012, 0.030, orlo);
	// il filo: punti grandi, storti, fatti da mani piccole
	float lungo = dal_bordo.x < dal_bordo.y ? m.y : m.x;
	float punto = step(0.45, fract(lungo * 11.0 + hash(id) * 3.0)) * (1.0 - smoothstep(0.003, 0.007, abs(orlo - 0.045 - 0.006 * sin(lungo * 23.0))));

	// le stoffe: lenzuoli lavati mille volte
	float k = hash(id + 3.7);
	vec3 base;
	vec2 dentro = c * vec2(2.07, 1.55);
	if (k < 0.30) {
		base = vec3(0.80, 0.76, 0.67);
	} else if (k < 0.48) {            // righe azzurre
		base = mix(vec3(0.80, 0.78, 0.72), vec3(0.50, 0.62, 0.70), smoothstep(0.35, 0.45, abs(fract(dentro.x * 7.0) - 0.5)));
	} else if (k < 0.64) {            // pallini rosa
		vec2 g = fract(dentro * 6.0 + vec2(0.5 * step(1.0, mod(floor(dentro.y * 6.0), 2.0)), 0.0)) - 0.5;
		base = mix(vec3(0.72, 0.50, 0.52), vec3(0.80, 0.75, 0.68), smoothstep(0.17, 0.21, length(g)));
	} else if (k < 0.80) {            // giallo da bucato
		base = vec3(0.79, 0.70, 0.47);
	} else {                          // quadretti verdi
		float s1 = step(0.5, fract(dentro.x * 5.0));
		float s2 = step(0.5, fract(dentro.y * 5.0));
		base = mix(vec3(0.78, 0.76, 0.68), vec3(0.50, 0.62, 0.52), 0.35 * (s1 + s2));
	}
	base *= 0.80 + 0.24 * noise(m * 1.7);
	// dieci anni al buio e all'umido: il colore se n'e' andato, restano aloni larghi e la muffa a grappoli, in alto e negli angoli
	base = mix(base, vec3(dot(base, vec3(0.35, 0.5, 0.15))) * vec3(1.0, 0.94, 0.80), 0.45);
	float macchia = smoothstep(0.42, 0.72, noise(m * 0.62 + 5.1) * 0.65 + noise(m * 1.9 + 1.7) * 0.35);
	base *= mix(vec3(1.0), vec3(0.52, 0.45, 0.34), macchia * 0.85);
	float ang = smoothstep(5.2, 8.2, abs(m.x - misura.x * 0.5)) * 0.35 + smoothstep(2.2, 0.0, m.y) * 0.30;
	float muffa = smoothstep(0.62, 0.86, noise(m * 0.9 + 9.3) + ang) * smoothstep(0.45, 0.75, noise(m * 21.0) * 0.6 + noise(m * 47.0) * 0.4);
	base = mix(base, vec3(0.035, 0.040, 0.032), muffa * 0.80);
	// le maree: l'acqua e' salita e scesa, ogni volta una riga
	float alt = misura.y - m.y + 0.09 * (noise(m * vec2(2.1, 0.8)) - 0.5);
	float marea = 1.0 - smoothstep(0.25, 1.35, alt);
	float righe = 0.0;
	for (int i = 0; i < 3; i++) {
		float y0 = 0.55 + 0.34 * float(i);
		righe = max(righe, (1.0 - smoothstep(0.0, 0.025, abs(alt - y0))) * (0.7 - 0.2 * float(i)));
	}
	base = mix(base, base * vec3(0.46, 0.38, 0.32), clamp(marea * 0.75 + righe * 0.45, 0.0, 0.9));
	base *= mix(1.0, 0.60, cucitura);
	base = mix(base, vec3(0.42, 0.10, 0.12), punto * 0.8);
	float trama = 0.93 + 0.07 * noise(m * vec2(150.0, 150.0));

	float w = texture(bagnato, UV).r;
	float ww = smoothstep(0.05, 0.75, w);
	v_wet = ww;
	v_seam = max(cucitura, punto * 0.7);
	ALBEDO = base * trama * mix(1.0, 0.36, ww);
	ROUGHNESS = mix(0.96, 0.16, ww);
	SPECULAR = mix(0.15, 0.55, ww);
	// l'acqua che cola: la pelle del bagnato non e' liscia
	if (ww > 0.01) {
		float r1 = noise(m * vec2(26.0, 5.0) + vec2(0.0, TIME * 0.55));
		float r2 = noise(m * vec2(26.0, 5.0) + vec2(0.31, TIME * 0.55));
		NORMAL = normalize(NORMAL + vec3((r1 - r2) * 0.9 * ww, 0.0, 0.0));
	}
	vec2 uvp = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y);
	vec3 p;
	if (sfocato > 0.5) {
		p = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 2.399963;
			float r = sqrt((float(i) + 0.5) / 12.0) * sfocato;
			p += textureLod(proiezione, uvp + vec2(cos(a), sin(a)) * r / vec2(1680.0, 620.0), log2(1.0 + sfocato * 0.35)).rgb;
		}
		p /= 12.0;
	} else {
		p = texture(proiezione, uvp).rgb;
	}
	v_proj = mix(vec3(1.0), p, usa_proiezione);
	// bagnato: un vetro sporco. Quello che c'e' dietro passa sfocato, piegato dall'acqua che cola, tinto dal cotone;
	// dove e' appena umido si intravede e basta
	float passa = smoothstep(0.25, 0.95, ww) * trasparente * limpido * (1.0 - 0.75 * v_seam) * (0.82 + 0.18 * noise(m * 7.0));
	if (passa > 0.003) {
		vec2 piega = NORMAL.xy * 0.010 + vec2(noise(m * vec2(30.0, 6.0) + vec2(0.0, TIME * 0.5)) - 0.5, 0.0) * 0.007;
		vec3 dietro = textureLod(schermo, SCREEN_UV + piega, mix(4.2, 1.1, smoothstep(0.3, 1.0, ww))).rgb;
		dietro = mix(vec3(dot(dietro, vec3(0.3, 0.55, 0.15))), dietro, 0.80);
		EMISSION = dietro * vec3(0.92, 0.80, 0.74) * passa;
		ALBEDO *= 1.0 - passa * 0.85;
	}
	// aperto: la colonna di stoffa in mezzo non si tende fra i due lati
	if (apertura > 0.01 && abs(UV.x - 0.5) < 0.5 / 280.0) { discard; }
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (nl > 0.0) {
		float buio = mix(1.0, smoothstep(0.0, 0.5, max(v_proj.r, max(v_proj.g, v_proj.b))), ombre_davanti);
		DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR * buio / PI;
		float h = max(dot(normalize(LIGHT + VIEW), NORMAL), 0.0);
		SPECULAR_LIGHT += pow(h, mix(4.0, 90.0, v_wet)) * v_wet * 0.35 * ATTENUATION * LIGHT_COLOR * buio;
	} else {
		float t = trasmette * mix(1.0, 1.9, v_wet) * mix(1.0, 0.42, v_seam);
		DIFFUSE_LIGHT += pow(-nl, 0.6) * ATTENUATION * LIGHT_COLOR * v_proj * t / PI;
	}
}
