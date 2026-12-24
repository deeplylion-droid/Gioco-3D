// Il vetro della cupola: pioggia (com'era), il mare che ci passa sopra, e lei che passa nel mare.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 centro = vec3(0.0, 12.5, -5.0);
uniform float raggio = 13.0;
uniform bool guscio = false;              // il guscio d'acqua 30 cm fuori dal vetro: riempie le lastre rotte
uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform float opacita = 0.14;
uniform float lampo = 0.0;
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);
group_uniforms mare;
uniform float mare = 0.0;                 // 0 aria, 1 tutta sott'acqua: il fronte dell'onda che attraversa il vetro
uniform float scola = 0.0;                // 0..1: l'acqua se ne va dal colmo verso il tamburo
uniform vec2 verso_onda = vec2(0.93, 0.36);
uniform vec3 colore_mare : source_color = vec3(0.012, 0.075, 0.08);
uniform vec3 luce_mare : source_color = vec3(0.10, 0.42, 0.40);
group_uniforms lei;
uniform float lei_c = -60.0;              // il centro della sua campana lungo la traversata, in metri dal centro della cupola
uniform vec2 lei_verso = vec2(0.96, -0.28);
uniform float lei_raggio = 17.0;          // piu' grande della cupola (13): intera non si vede mai
uniform float lei_forza = 0.0;
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);

float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.03 + 7.1) * 0.27 + vn(p * 4.1 + 3.7) * 0.15 + vn(p * 8.3) * 0.08; }

// La sua campana, 4 m sopra il vetro: velo, sedici canali, anello, i quattro ferri di cavallo nel mezzo, l'orlo a festoni.
vec4 campana(vec2 m) {
	vec2 e = normalize(lei_verso);
	float u = dot(m, e) - lei_c;
	float v = dot(m, vec2(-e.y, e.x));
	float r = length(vec2(u, v)) / lei_raggio;
	float an = atan(v, u);
	float orlo = 1.0 + 0.03 * cos(an * 16.0);
	float dentro = smoothstep(orlo, orlo - 0.03, r);
	float per_canale = abs(fract(an * 16.0 / TAU + 0.5 + 0.03 * sin(r * 17.0 + an * 3.0)) - 0.5) * TAU / 16.0 * r * lei_raggio;
	float canali = exp(-per_canale / 0.20) * smoothstep(0.10, 0.34, r);
	float rami = exp(-abs(per_canale - 0.9 * smoothstep(0.35, 0.9, r) * (0.6 + 0.8 * vn(vec2(r * 22.0, floor(an * 16.0 / TAU))))) / 0.09) * smoothstep(0.3, 0.6, r) * 0.45;
	float anello = exp(-pow((r - 0.94 * orlo) / 0.014, 2.0));
	float quarto = cos(an * 4.0);
	float lobi = exp(-pow((r - 0.25 - 0.035 * quarto) / 0.040, 2.0)) * smoothstep(-0.75, 0.05, quarto);
	float velo = 0.13 + 0.42 * exp(-r * r * 6.0) + 0.16 * fbm(m * 0.30 + vec2(TIME * 0.12, 0.0));
	float frangia = smoothstep(orlo + 0.075, orlo, r) * (1.0 - dentro) * smoothstep(0.35, 0.8, vn(vec2(an * 70.0, r * 3.0)));
	vec3 c = colore_lei * dentro * (velo + canali * 0.85 + rami + anello * 1.5) + mix(colore_lei, vec3(1.0, 0.62, 0.80), 0.7) * lobi * dentro * 2.0 + colore_lei * frangia * 0.7;
	return vec4(c, dentro * 0.75 + frangia * 0.4);
}

// Nove nastri larghi un metro che strisciano sul vetro dietro di lei.
vec4 nastri(vec2 m) {
	vec2 e = normalize(lei_verso);
	float u = dot(m, e) - lei_c;
	float v = dot(m, vec2(-e.y, e.x));
	vec3 c = vec3(0.0);
	float a = 0.0;
	for (int k = 0; k < 9; k++) {
		float fk = float(k);
		float coda = -36.0 - 8.0 * h2(vec2(fk, 3.0));
		float apre = 0.45 + 0.55 * smoothstep(-6.0, -20.0, u);
		float vk = mix(-11.0, 11.0, fk / 8.0) * apre + sin(u * 0.21 + fk * 1.9 + TIME * 0.45) * 1.7 + sin(u * 0.53 + fk * 0.7) * 0.55;
		float largo = 0.62 * smoothstep(coda, coda + 16.0, u);
		float d = abs(v - vk);
		float copre = smoothstep(largo, largo - 0.09, d) * smoothstep(-5.0, -9.0, u) * step(coda, u);
		float piega = 0.5 + 0.5 * sin((v - vk) * 13.0 + sin(u * 1.3 + fk) * 1.4);
		float filo = exp(-pow((d - largo + 0.08) / 0.055, 2.0)) * step(coda, u) * smoothstep(-5.0, -9.0, u);
		vec3 cn = colore_lei * (0.22 + 0.34 * piega + 0.30 * vn(vec2(u * 1.5, fk * 9.0))) * copre + mix(colore_lei, vec3(1.0, 0.55, 0.78), 0.5) * filo * 0.9;
		c = mix(c, cn, clamp(copre + filo, 0.0, 1.0));
		a = max(a, copre * 0.92);
	}
	return vec4(c, a);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 m = wp.xz - centro.xz;
	vec2 q = m / raggio;
	float rr = length(q);
	float ang = atan(q.x, q.y);
	vec3 vista = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);

	// il mare: il fronte bianco che sale da un lato e copre tutto, poi scola dal colmo
	vec2 d = normalize(verso_onda);
	float s = dot(q, d);
	float t = dot(q, vec2(-d.y, d.x));
	float bordo = (fbm(vec2(t * 3.0, TIME * 0.5)) - 0.5) * 0.35 + (fbm(vec2(t * 11.0, s * 4.0 - TIME * 1.7)) - 0.5) * 0.12;
	float fronte = mix(-1.35, 1.35, mare) + bordo;
	float coperto = smoothstep(fronte + 0.015, fronte - 0.03, s);
	float scolo = mix(-0.25, 1.35, scola) + (fbm(vec2(ang * 9.0, rr * 2.0 - TIME * 0.8)) - 0.5) * 0.45;
	coperto *= smoothstep(scolo - 0.05, scolo + 0.05, rr);
	float dietro = fronte - s;
	float grana = fbm(q * 9.0 + d * TIME * -1.6) * 0.65 + fbm(q * 26.0 + d * TIME * -2.6) * 0.35;
	float schiuma = coperto * smoothstep(0.62 - 0.42 * exp(-max(dietro, 0.0) * 3.2), 0.86, grana + 0.42 * exp(-max(dietro, 0.0) * 5.0));
	float onde = 1.0 - abs(fbm(q * 3.2 + vec2(TIME * 0.22, TIME * 0.13)) * 2.0 - 1.0);
	onde = pow(onde, 5.0) + 0.5 * pow(1.0 - abs(fbm(q * 6.5 - vec2(TIME * 0.31, 0.0)) * 2.0 - 1.0), 7.0);
	float alto = pow(clamp(vista.y, 0.0, 1.0), 1.4);
	vec3 acqua = colore_mare * (0.35 + 0.5 * alto) + luce_mare * onde * (0.05 + 0.30 * alto);
	acqua += vec3(0.55, 0.72, 0.72) * schiuma * 0.30;

	// lei, su due piani: la campana piu' in alto (con la parallasse), i nastri appoggiati al vetro
	vec3 lei = vec3(0.0);
	float copre = 0.0;
	if (lei_forza > 0.0) {
		vec2 scorre = vista.xz / max(vista.y, 0.16);
		vec4 c1 = campana(m + scorre * 4.0);
		vec4 c2 = nastri(m + scorre * 0.3);
		lei = mix(c1.rgb * 0.85, c2.rgb, c2.a);
		copre = max(c1.a, c2.a);
	}
	float a = mix(clamp(opacita + lampo * 0.05, 0.0, 1.0), 0.985, coperto);
	ALBEDO = mix(colore, vec3(0.0), coperto);
	ALPHA = guscio ? coperto * 0.985 : a;
	ROUGHNESS = mix(0.08, 0.3, coperto);
	SPECULAR = 0.5 * (1.0 - coperto);
	EMISSION = colore_lampo * lampo * 0.02 * (1.0 - coperto) + (acqua * (1.0 - 0.8 * copre * lei_forza) * (1.0 + lampo * 2.5) + lei * lei_forza) * coperto;
}
