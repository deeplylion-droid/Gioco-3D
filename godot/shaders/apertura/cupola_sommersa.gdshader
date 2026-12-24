// Il vetro della cupola durante la traversata: il muro d'acqua che arriva da ovest, il fronte che copre il vetro, il
// mare visto da sotto (la luce che scende, la rete delle onde, le bolle) e l'acqua che scola via.
// Il tempo è uno solo, "tempo", e lo scrive Traversata.vai_a(): uguale ogni volta, si ferma e si scatta.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 centro = vec3(0.0, 12.5, -5.0);
uniform float raggio = 13.0;
uniform bool guscio = false;              // il guscio appena fuori dalle costole: è lui che disegna il mare, lastre rotte comprese
uniform bool semplice = false;            // preset basso: rumore a due ottave, niente raggi né bolle
uniform float tempo = 0.0;
uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform float opacita = 0.14;
uniform float lampo = 0.0;
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);
group_uniforms mare;
uniform float fronte = -200.0;            // dov'è il muro d'acqua lungo verso_onda, in metri dal centro della cupola
uniform float cresta = 0.0;               // quanto è alta la cresta sopra la base della cupola (m)
uniform float scola = 0.0;                // 0..1: l'acqua se ne va dal colmo verso il tamburo
uniform float torbido = 0.0;              // 1 subito dopo il colpo: schiuma e bolle dappertutto; poi si schiarisce
uniform float luce = 1.0;                 // la luce che scende dal pelo
uniform vec2 verso_onda = vec2(0.93, 0.36);
uniform vec3 colore_fondo : source_color = vec3(0.015, 0.16, 0.21);
uniform vec3 colore_luce : source_color = vec3(0.36, 0.90, 0.88);

group_uniforms lei;
uniform float lei_c = -60.0;              // il centro della sua campana lungo la traversata, in metri dal centro della cupola
uniform vec2 lei_verso = vec2(0.96, -0.28);
uniform float lei_raggio = 17.0;          // più grande della cupola (13): intera non si vede mai
uniform float lei_forza = 0.0;
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);

float quad(float x) { return x * x; }
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
const mat2 GIRA = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
float fbm(vec2 p) {
	float v = 0.5 * vn(p);
	p = GIRA * p * 2.03;
	v += 0.27 * vn(p);
	if (!semplice) {
		p = GIRA * p * 2.05;
		v += 0.15 * vn(p);
		p = GIRA * p * 2.1;
		v += 0.08 * vn(p);
	} else {
		v += 0.115;
	}
	return v;
}
// La rete di luce del pelo visto da sotto: creste sottili che si incrociano, deformate da un'onda più lunga.
float rete(vec2 p, float t) {
	p += 0.9 * vec2(vn(p * 0.45 + t * 0.21), vn(p * 0.45 + 9.0 - t * 0.17));
	float a = 1.0 - abs(vn(p + vec2(t * 0.33, -t * 0.11)) * 2.0 - 1.0);
	float b = 1.0 - abs(vn(GIRA * p * 1.37 + vec2(-t * 0.27, t * 0.23)) * 2.0 - 1.0);
	float r = pow(a * b, 5.0) * 1.7;
	if (!semplice) {
		float c = 1.0 - abs(vn(GIRA * GIRA * p * 2.6 + vec2(t * 0.4, t * 0.3)) * 2.0 - 1.0);
		r += pow(c * a, 7.0) * 0.8;
	}
	return r;
}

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
	float anello = exp(-quad((r - 0.94 * orlo) / 0.014));
	float quarto = cos(an * 4.0);
	float lobi = exp(-quad((r - 0.25 - 0.035 * quarto) / 0.040)) * smoothstep(-0.75, 0.05, quarto);
	float velo = 0.13 + 0.42 * exp(-r * r * 6.0) + 0.16 * fbm(m * 0.30 + vec2(tempo * 0.12, 0.0));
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
		float vk = mix(-11.0, 11.0, fk / 8.0) * apre + sin(u * 0.21 + fk * 1.9 + tempo * 0.45) * 1.7 + sin(u * 0.53 + fk * 0.7) * 0.55;
		float largo = 0.62 * smoothstep(coda, coda + 16.0, u);
		float d = abs(v - vk);
		float copre = smoothstep(largo, largo - 0.09, d) * smoothstep(-5.0, -9.0, u) * step(coda, u);
		float piega = 0.5 + 0.5 * sin((v - vk) * 13.0 + sin(u * 1.3 + fk) * 1.4);
		float filo = exp(-quad((d - largo + 0.08) / 0.055)) * step(coda, u) * smoothstep(-5.0, -9.0, u);
		vec3 cn = colore_lei * (0.22 + 0.34 * piega + 0.30 * vn(vec2(u * 1.5, fk * 9.0))) * copre + mix(colore_lei, vec3(1.0, 0.55, 0.78), 0.5) * filo * 0.9;
		c = mix(c, cn, clamp(copre + filo, 0.0, 1.0));
		a = max(a, copre * 0.92);
	}
	return vec4(c, a);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (guscio && wp.y < centro.y + 0.02) {
		discard;                                // la mezza sfera di Godot ha anche il fondo piatto
	}
	vec3 vista = normalize(wp - CAMERA_POSITION_WORLD);
	vec2 m = wp.xz - centro.xz;
	vec2 q = m / raggio;
	float rr = length(q);
	float ang = atan(q.x, q.y);
	float t = tempo;
	vec2 d = normalize(verso_onda);
	vec2 lato = vec2(-d.y, d.x);
	float s = dot(m, d);
	float v = dot(m, lato);

	// --- il muro d'acqua, prima che arrivi: un piano verticale che avanza, con la cresta che cambia
	vec3 col = vec3(0.0);
	float a_muro = 0.0;
	float verso = dot(vista.xz, d);
	if (cresta > 0.0 && verso < -0.02 && fronte < 0.0) {
		float k = (fronte - s) / verso;                  // quanti metri dal vetro al muro lungo lo sguardo
		if (k > 0.0) {
			vec3 p = wp + vista * k;
			float vv = dot(p.xz - centro.xz, lato);
			float alt = p.y - centro.y;
			float orlo = cresta * (1.0 - 0.000045 * vv * vv) + (fbm(vec2(vv * 0.055, t * 0.35)) - 0.5) * cresta * 0.42
					+ (fbm(vec2(vv * 0.35, t * 1.3)) - 0.5) * 3.2;
			float sotto = orlo - alt;                      // metri sotto la cresta
			a_muro = smoothstep(-0.25, 0.35, sotto);
			float vene = fbm(vec2(vv * 0.10 + 0.05 * alt, (alt - t * 9.0) * 0.045));
			float fili = fbm(vec2(vv * 0.20 + 1.6 * sin(alt * 0.09 + vv * 0.03), (alt + t * 11.0) * 0.10));
			float sottile = exp(-max(sotto, 0.0) / (cresta * 0.20));      // vicino alla cresta è sottile: ci passa la luce
			col = colore_fondo * (0.10 + 0.55 * vene) + colore_luce * sottile * (0.07 + 0.30 * vene);
			float schiuma = smoothstep(0.50, 0.95, fili + 0.60 * exp(-max(sotto, 0.0) / 3.0)) * (0.12 + 0.88 * exp(-max(sotto, 0.0) / (cresta * 0.22)));
			col += vec3(0.50, 0.64, 0.68) * schiuma * 0.42;
			// la spuma che il vento strappa dalla cresta
			float spuma = smoothstep(-5.5, 0.0, sotto) * (1.0 - a_muro) * smoothstep(0.42, 0.85, fbm(vec2(vv * 0.4 - t * 3.0, alt * 0.35)));
			col = mix(col, vec3(0.30, 0.38, 0.42), spuma * 0.8);
			a_muro = max(a_muro, spuma * 0.55);
			col *= 1.0 + lampo * 2.0;
		}
	}

	// --- il vetro coperto: il fronte che lo attraversa, poi lo scolo dal colmo
	float bordo = (fbm(vec2(v * 0.22, t * 0.5)) - 0.5) * 5.0 + (fbm(vec2(v * 0.9, s * 0.35 - t * 2.4)) - 0.5) * 2.2;
	float dietro = fronte + bordo - s;                  // metri dietro il fronte
	float coperto = smoothstep(-0.12, 0.25, dietro);
	float scolo = mix(-0.3, 1.4, scola) + (fbm(vec2(ang * 9.0, rr * 2.0 - t * 0.8)) - 0.5) * 0.5;
	coperto *= smoothstep(scolo - 0.04, scolo + 0.05, rr);

	if (coperto > 0.0) {
		// il pelo del mare, dieci metri sopra il vetro: dove lo sguardo lo incontra
		vec2 pelo = m + vista.xz / max(vista.y, 0.22) * 10.0;
		vec2 lume = pelo - vec2(-3.0, -16.0);              // la luce entra dal largo, oltre la cupola
		float dl = length(lume);
		float finestra = exp(-dl * dl / 190.0);
		float onde = rete(pelo * 0.26, t);
		float larghe = fbm(pelo * 0.07 + vec2(t * 0.16, t * 0.05));
		vec3 acqua = colore_fondo * (0.10 + 1.1 * larghe * larghe);
		acqua += colore_luce * luce * (finestra * (0.06 + 0.45 * larghe * larghe + 1.9 * onde) + 0.10 * onde);
		acqua += vec3(0.75, 1.0, 0.95) * luce * finestra * finestra * onde * 1.8;
		if (!semplice) {
			// i raggi: partono dalla luce e scendono verso chi guarda
			float ar = atan(lume.x, lume.y);
			float raggi = vn(vec2(ar * 9.0, t * 0.22)) * vn(vec2(ar * 23.0 + 5.0, -t * 0.31));
			acqua += colore_luce * luce * raggi * raggi * exp(-dl * 0.055) * 0.85;
			// le bolle: tre strati di grani che salgono verso il largo, più fitti dopo il colpo
			for (int k = 0; k < 3; k++) {
				float fk = float(k);
				vec2 pb = (m + vista.xz / max(vista.y, 0.22) * (1.0 + 2.5 * fk)) * (1.9 - 0.4 * fk) + vec2(0.25 * sin(t * 0.9 + fk), t * (1.1 + 0.4 * fk));
				vec2 ib = floor(pb);
				vec2 fb = fract(pb) - 0.5 - 0.30 * (vec2(h2(ib + 3.1), h2(ib + 8.7)) - 0.5);
				float r0 = 0.025 + 0.085 * pow(h2(ib + 1.7), 3.0);
				float db = length(fb);
				float px = max(fwidth(pb.x), fwidth(pb.y));
				float anello = smoothstep(r0 + px, r0, db) * (0.35 + 0.65 * smoothstep(r0 * 0.4, r0, db));
				acqua += vec3(0.45, 0.80, 0.78) * anello * step(1.0 - (0.10 * smoothstep(0.55, 0.85, vn(ib * 0.17 + fk * 7.0)) + 0.5 * torbido), h2(ib + 5.3)) * smoothstep(0.7, 0.2, px) * 0.35 * luce;
			}
		}
		// lei, su due piani: la campana più in alto (con la parallasse), i nastri appoggiati al vetro
		if (lei_forza > 0.0) {
			vec2 scorre = vista.xz / max(vista.y, 0.22);
			vec4 c1 = campana(m + scorre * 4.0);
			vec4 c2 = nastri(m + scorre * 0.3);
			vec3 cl = mix(c1.rgb * 0.85, c2.rgb, c2.a);
			acqua = acqua * (1.0 - 0.90 * max(c1.a, c2.a) * lei_forza) + cl * lei_forza * 1.5;
		}
		// la schiuma: bianca e fitta sul fronte, poi un pizzo che si strappa e scivola via
		float gr = fbm(vec2(s * 0.28 - t * 2.6, v * 0.42)) * 0.62 + fbm(vec2(s * 1.1 - t * 4.2, v * 1.3)) * 0.38;
		float quanta = max(exp(-max(dietro, 0.0) / 5.0), torbido * 0.62);
		float pizzo = smoothstep(0.80 - 0.62 * quanta, 0.98 - 0.42 * quanta, gr + 0.10);
		pizzo = max(pizzo, exp(-max(dietro, 0.0) / 0.9));
		acqua = mix(acqua, vec3(0.42, 0.62, 0.64) * (0.35 + 0.75 * gr), pizzo * 0.85);
		acqua *= 1.0 + lampo * 2.2;
		col = mix(col * a_muro, acqua, coperto);
	} else {
		col *= a_muro;
	}
	float a_mare = max(coperto, a_muro);
	if (!guscio) {
		// il vetro vero resta vetro: il mare lo disegna il guscio, fuori dalle costole, che così restano ferro nero
		a_mare = 0.0;
		col = vec3(0.0);
	}
	float a_vetro = clamp(opacita + lampo * 0.05, 0.0, 1.0);
	ALBEDO = mix(colore, vec3(0.0), a_mare);
	ALPHA = guscio ? a_mare : mix(a_vetro, 1.0, a_mare);
	ROUGHNESS = mix(0.08, 0.35, a_mare);
	SPECULAR = 0.5 * (1.0 - a_mare);
	EMISSION = colore_lampo * lampo * 0.02 * (1.0 - a_mare) + col;
}
