shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// PROVA (reparto materiali, 24 dicembre): la superficie della Jubilee.
// Tre mani passano su ogni muro: il MARE (acqua, ferro, sale), i BAMBINI (la riga delle mani), LEI (i fili).
// Dove passano lo dice la "memoria" della zona: un volume 3D RGBA8 a 10-12 cm (r acqua, g ferro, b mani, a tempo
// d'arrivo di lei). Il disegno fine lo mettono le maschere ad alta risoluzione: macchie coi bordi netti, e con un perche'.

group_uniforms biblioteca;
/** rgb colore, a altezza */
uniform sampler2DArray bib_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
/** rg normale (OpenGL), b ruvidita', a cavita' */
uniform sampler2DArray bib_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D colature : filter_linear_mipmap, repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
/** r profilo, g alone, b grani */
uniform sampler2D fili : filter_linear_mipmap_anisotropic, repeat_enable;

group_uniforms ricetta;
uniform float strato = 0.0;
uniform float strato_sotto = 2.0;
uniform float strato_ferro = 1.0;
uniform vec3 tinta : source_color = vec3(0.6, 0.57, 0.48);
uniform float lucido = 0.0;            // sposta la ruvidita' della vernice
uniform float metri = 1.0;             // lato della texture
uniform float forza_rilievo = 1.0;
uniform bool pannelli = true;
uniform float passo_pannelli = 1.25;
uniform float quota_giunto = 1.85;
uniform float imbozzo = 0.007;         // m: la lamiera "imbozzata" fra una costa e l'altra
uniform float quota_pavimento = 0.0;

group_uniforms degrado;
uniform float usura_spigoli = 0.012;   // m
uniform float forza_ferro = 1.0;
uniform float forza_acqua = 1.0;
uniform float forza_mani = 1.0;
uniform float forza_fili = 0.62;

group_uniforms memoria;
uniform sampler3D memoria : filter_linear, repeat_disable;
uniform vec3 mem_min = vec3(0.0);
uniform vec3 mem_misura = vec3(1.0);
uniform sampler2D viva : filter_linear, repeat_disable, hint_default_black;   // prova del bagnato del getto
uniform vec4 viva_rett = vec4(0.0);

global uniform float lei_presenza;
global uniform float lei_battito;
global uniform float nave_rollio;

varying vec3 v_p;
varying vec3 v_n;
varying vec3 v_bordi;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_bordi = CUSTOM0.xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec3 p = v_p;
	vec3 ng = normalize(v_n);
	vec3 an = abs(ng);
	// --- il piano: proiezione dal mondo sull'asse dominante (una lettura per mappa, niente UV)
	vec2 uv; vec3 T; vec3 B;
	bool piano_oriz = an.y > max(an.x, an.z);
	if (piano_oriz) {
		uv = p.xz; T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, 0.0, -1.0);
	} else if (an.x > an.z) {
		uv = vec2(p.z, -p.y); T = vec3(0.0, 0.0, 1.0); B = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(p.x, -p.y); T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, 1.0, 0.0);
	}
	float vert = piano_oriz ? 0.0 : 1.0;
	float alt = p.y - quota_pavimento;
	float dist = length(VERTEX);

	// --- pannelli: ognuno pesca un altro pezzo della texture, e bombe' fra le coste
	float lungo = uv.x;
	float pn = floor(lungo / passo_pannelli + 0.5);
	float riga = step(quota_giunto, alt);
	float hp = hash(vec2(pn + 17.0, riga * 3.0 + 5.0 + floor(p.x * 0.01)));
	vec2 grad = vec2(0.0);                 // pendenza (dh/du, dh/dsu), si somma
	float gx = 1.0; float gy = 1.0;
	float con_pan = pannelli ? vert : 0.0;
	vec2 sposta = vec2(0.0);
	if (con_pan > 0.0) {
		sposta = vec2(hash(vec2(pn, 3.0 + riga)), hash(vec2(pn, 9.0 + riga))) * 3.0;
		float u01 = fract(lungo / passo_pannelli + 0.5);
		gx = (0.5 - abs(u01 - 0.5)) * passo_pannelli;   // m dal giunto verticale piu' vicino
		gy = abs(alt - quota_giunto);
		float y0 = riga > 0.5 ? quota_giunto : 0.0;
		float y1 = riga > 0.5 ? 2.75 : quota_giunto;
		float v01 = clamp((alt - y0) / (y1 - y0), 0.0, 1.0);
		float ampiezza = imbozzo * mix(-1.0, 1.0, step(0.38, hp)) * mix(0.5, 1.2, hash(vec2(pn, 21.0 + riga)));
		grad += ampiezza * PI * vec2(cos(PI * u01) * sin(PI * v01) / passo_pannelli, sin(PI * u01) * cos(PI * v01) / (y1 - y0));
		// il solco del giunto: 7 mm, con le due labbra
		float s = u01 < 0.5 ? 1.0 : -1.0;
		float fin = 1.0 - smoothstep(0.0025, 0.007, fwidth(lungo));
		grad.x += s * smoothstep(0.007, 0.0, gx) * 0.9 * fin;
		grad.y += (alt > quota_giunto ? 1.0 : -1.0) * smoothstep(0.006, 0.0, gy) * 0.9 * fin;
	}

	// --- vernice (o quello che dice la ricetta): due scale, calma da lontano e viva da vicino
	vec2 uvm = uv / metri + sposta;
	vec4 a0 = texture(bib_a, vec3(uvm, strato));
	vec4 b0 = texture(bib_b, vec3(uvm, strato));
	float vicino = 1.0 - smoothstep(1.2, 4.0, dist);
	vec2 det = texture(bib_b, vec3(uvm * 4.7 + 0.31, strato)).rg * 2.0 - 1.0;
	vec2 n0 = (b0.rg * 2.0 - 1.0) * forza_rilievo;
	n0 += det * 0.55 * vicino * forza_rilievo;
	float macro = texture(rumore, uv * 0.11 + 0.4).r;
	vec3 alb = tinta * (a0.rgb * 4.67) * mix(0.90, 1.07, macro) * mix(0.93, 1.05, hp);
	float rgh = clamp(b0.b + lucido + (macro - 0.5) * 0.10, 0.05, 1.0);
	float cav = b0.a;
	float met = 0.0;

	// --- la memoria della nave in questo punto
	vec4 mem = texture(memoria, (p + ng * 0.03 - mem_min) / mem_misura);
	float n1 = texture(rumore, uv * 0.62 + 0.17).r;
	float n2 = texture(rumore, uv * 2.9 + 0.53).r;

	// --- spigoli: distanza esatta dai bordi della mesh (positivi = vivi, si consumano; negativi = angoli, si sporcano)
	float dv = 9.0; float dc = 9.0;
	for (int k = 0; k < 3; k++) {
		float d = v_bordi[k];
		if (d >= 0.0) { dv = min(dv, d); } else { dc = min(dc, -d); }
	}
	vec3 smusso = vec3(0.0);
	if (dv < 0.05) {
		vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
		float de = dot(dpx, r1);
		vec3 g = (dFdx(dv) * r1 + dFdy(dv) * r2) / (abs(de) + 1e-9) * sign(de);
		smusso = -(INV_VIEW_MATRIX * vec4(g, 0.0)).xyz * (1.0 - smoothstep(0.0, 0.009, dv)) * 0.75;
	}

	// --- IL MARE, 1: il ferro. La vernice si stacca dove c'e' acqua sul ferro, sui giunti e sugli spigoli
	float dove = mem.g * 0.62 * forza_ferro;
	dove += mem.g * forza_ferro * (0.30 * smoothstep(0.10, 0.0, min(gx, gy)) + 0.25 * smoothstep(0.20, 0.0, dc));
	float w = usura_spigoli * (0.35 + 1.6 * max(mem.b, mem.g) + 1.1 * smoothstep(0.5, 0.0, alt) * vert);
	// (da lontano lo spigolo consumato sta sotto un pixel: si spegne invece di sfarfallare)
	float px_m = length(fwidth(p));
	dove = max(dove, 0.95 * (1.0 - smoothstep(0.0, w, dv + (n2 - 0.5) * w * 1.3)) * (1.0 - smoothstep(w * 0.35, w * 1.2, px_m)));
	float q = n1 * 0.55 + n2 * 0.30 + a0.a * 0.25;
	float so = 1.0 - dove;
	float stacco = smoothstep(so, so + 0.025, q);
	float labbro = smoothstep(so - 0.045, so - 0.004, q) * (1.0 - stacco);
	float marcio = smoothstep(so + 0.03, so + 0.13, q);
	float alone = smoothstep(so - 0.16, so, q) * (1.0 - stacco);
	if (dove > 0.02) {
		vec4 a1 = texture(bib_a, vec3(uv * 1.0 + 0.2, strato_sotto));
		vec4 b1 = texture(bib_b, vec3(uv * 1.0 + 0.2, strato_sotto));
		vec4 a2 = texture(bib_a, vec3(uv * 1.1, strato_ferro));
		vec4 b2 = texture(bib_b, vec3(uv * 1.1, strato_ferro));
		vec3 sotto = mix(a1.rgb, a2.rgb, marcio);
		vec2 ns = mix(b1.rg, b2.rg, marcio) * 2.0 - 1.0;
		alb = mix(alb, alb * vec3(0.80, 0.62, 0.45), alone * 0.55);      // la ruggine che suda sotto la vernice
		alb = mix(alb, alb * 1.14, labbro * 0.7);                       // il labbro sollevato prende luce
		alb = mix(alb, sotto, stacco);
		n0 = mix(n0, ns, stacco);
		rgh = mix(rgh, mix(b1.b, b2.b, marcio), stacco);
		cav = mix(cav, b2.a, marcio) * mix(1.0, 0.72, smoothstep(so, so + 0.012, q) * (1.0 - smoothstep(so + 0.012, so + 0.05, q)));
		met = mix(met, 0.25, stacco * (1.0 - marcio));
		n0 += vec2(dFdx(stacco), dFdy(stacco)) * labbro * 0.0;
	}

	// --- IL MARE, 2: l'acqua. Colature che partono dalla loro sorgente, alone di calcare, velo bagnato che corre
	float su = alt + lungo * nave_rollio;      // con la nave che rolla i rivoli cambiano strada
	float c = texture(colature, vec2(lungo * 0.85 + 0.012 * n1 + 0.004 * n2, su * 0.13)).r;
	float getto = 0.0;
	if (viva_rett.z > 0.0 && ng.z > 0.7) {
		vec2 vu = (vec2(p.x, -p.y) - viva_rett.xy) / viva_rett.zw;
		if (all(greaterThan(vu, vec2(0.0))) && all(lessThan(vu, vec2(1.0)))) { getto = texture(viva, vu).r; }
	}
	float acqua = max(mem.r * forza_acqua, getto * 0.9);
	float cola = vert * smoothstep(0.70 - acqua * 0.42, 0.98 - acqua * 0.42, c * 0.75 + n1 * 0.25) * smoothstep(0.03, 0.30, acqua);
	vec3 sporca = mix(vec3(0.62, 0.55, 0.44), vec3(0.60, 0.36, 0.20), clamp(mem.g * 1.3, 0.0, 1.0));
	alb = mix(alb, alb * sporca, cola * 0.62);
	// il calcare: una riga sottile e secca dove l'acqua si e' fermata, rotta in grani; lungo le colature scende a fili
	float riva = acqua + (n1 - 0.5) * 0.10 + (c - 0.5) * 0.22;
	float calcare = smoothstep(0.030, 0.004, abs(riva - 0.27)) * smoothstep(0.42, 0.62, n2 * 0.55 + a0.a * 0.55) * step(0.02, acqua);
	alb = mix(alb, vec3(0.42, 0.41, 0.385), calcare * 0.30);
	rgh = mix(rgh, 0.9, calcare * 0.5);
	float corre = texture(colature, vec2(lungo * 1.9 + 0.37, su * 0.20 + TIME * 0.05)).r;
	float bagnato = smoothstep(0.34, 0.75, acqua + (c - 0.5) * 0.55);
	float rivolo = vert * smoothstep(0.66, 0.80, corre) * smoothstep(0.30, 0.65, acqua);
	alb *= 1.0 - 0.34 * bagnato;
	rgh = mix(rgh, 0.16, bagnato * 0.85);
	rgh = mix(rgh, 0.05, rivolo);
	n0 *= 1.0 - 0.45 * bagnato;
	n0.x += (corre - 0.70) * rivolo * 2.2;

	// --- I BAMBINI: la riga delle mani. Trent'anni di dita al buio: la vernice e' lisa e lucida, solo in controluce
	float mani = mem.b * forza_mani * vert * smoothstep(0.15, 0.55, n1 * 0.5 + 0.5 * texture(rumore, vec2(uv.x * 0.45, uv.y * 3.1)).r);
	rgh = mix(rgh, 0.17, mani * 0.80 * (1.0 - stacco));
	alb = mix(alb, alb * vec3(0.88, 0.82, 0.73), mani * 0.55);
	n0 *= 1.0 - 0.6 * mani;

	// --- polvere e sale: sui piani, negli angoli, ai piedi del muro
	float piano_su = smoothstep(0.55, 0.9, ng.y);
	float ang = smoothstep(0.16, 0.0, dc + (n2 - 0.4) * 0.12);
	float piede = vert * smoothstep(0.28, 0.0, alt + (n1 - 0.5) * 0.22);
	alb = mix(alb, alb * vec3(0.50, 0.46, 0.40), clamp(max(ang * 0.75, piede * 0.8), 0.0, 1.0));
	alb = mix(alb, vec3(0.30, 0.285, 0.26), piano_su * 0.35 * smoothstep(0.35, 0.65, n1) * (1.0 - bagnato));
	rgh = mix(rgh, 0.93, max(ang * 0.5, piano_su * 0.3 * (1.0 - bagnato)));

	// --- giunti e rivetti
	if (con_pan > 0.0) {
		// (antialiasing: il solco largo 8 mm non scende mai sotto un pixel, si schiarisce soltanto)
		float px = max(fwidth(lungo), fwidth(alt));
		float lx = max(0.004, px * 0.75);
		float solco = max(1.0 - smoothstep(lx * 0.4, lx * 1.3, gx), 1.0 - smoothstep(lx * 0.4, lx * 1.3, gy)) * clamp(0.0055 / lx, 0.0, 1.0);
		alb *= 1.0 - 0.75 * solco;
		cav *= 1.0 - 0.7 * solco;
		vec2 rv = vec2(gx - 0.036, (abs(fract(alt / 0.18) - 0.5)) * 0.18);
		float lr = length(rv);
		if (lr < 0.03 && alt > 0.12) {
			float cupola = 1.0 - smoothstep(0.0085, 0.0100, lr);
			vec2 dr = rv / max(lr, 1e-4) * vec2(fract(lungo / passo_pannelli + 0.5) < 0.5 ? 1.0 : -1.0, fract(alt / 0.18) < 0.5 ? -1.0 : 1.0);
			grad += dr * smoothstep(0.0, 0.0095, lr) * cupola * -1.0;
			cav *= 1.0 - 0.55 * smoothstep(0.0165, 0.0095, lr) * (1.0 - cupola);
			float consumato = cupola * smoothstep(0.25, 0.7, mem.g + n2 * 0.35);
			alb = mix(alb, vec3(0.17, 0.085, 0.05), consumato * 0.8);
			rgh = mix(rgh, 0.85, consumato);
		}
	}

	// --- LEI: i fili escono dall'acqua e camminano sulle superfici; il battito corre dalla sorgente in fuori
	vec3 emi = vec3(0.0);
	float arrivo = mem.a;
	float fronte = lei_presenza + (n1 - 0.5) * 0.12;
	float pres = smoothstep(arrivo - 0.02, arrivo + 0.13, fronte) * step(0.001, lei_presenza);
	if (pres > 0.002) {
		// due orientamenti e due scale: la rete non mostra la sua ripetizione
		bool primo = texture(rumore, uv * 0.23 + 0.71).r > 0.5;
		vec2 uf = primo ? mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * uv / 1.55 : mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * uv / 0.95 + 0.37;
		const float PASSO_F = 0.0028;
		vec3 f = texture(fili, uf).rgb;
		float fu = texture(fili, uf + vec2(PASSO_F, 0.0)).r - f.r;
		float fv = texture(fili, uf + vec2(0.0, PASSO_F)).r - f.r;
		float s2 = (1.0 - pres) * 0.62;
		float filo = smoothstep(s2, s2 + 0.10, f.r) * forza_fili;
		float velo = mix(0.55, 1.0, f.g) * smoothstep(0.30, 1.0, pres) * smoothstep(0.25, 0.60, n1 * 0.6 + n2 * 0.4);
		vec3 carne = mix(vec3(0.20, 0.045, 0.13), vec3(0.46, 0.20, 0.36), f.r);
		alb = mix(alb, alb * vec3(0.60, 0.42, 0.62), velo * 0.65);
		rgh = mix(rgh, 0.22, velo * 0.7);
		alb = mix(alb, carne, filo * 0.92);
		rgh = mix(rgh, 0.13, filo);
		cav = mix(cav, 0.55, velo * (1.0 - filo) * 0.8);
		n0 = mix(n0, vec2(0.0), filo * 0.8);
		grad += vec2(fu, -fv) * filo * 2.6;
		met *= 1.0 - filo;
		float onda = pow(0.5 + 0.5 * cos(6.28318 * (arrivo * 7.0 - lei_battito)), 9.0);
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		emi += vec3(1.0, 0.13, 0.55) * pres * (filo * (0.035 + 0.55 * onda) + f.b * forza_fili * (0.12 + 1.6 * onda) + velo * 0.045 * onda);
		emi *= 1.0 + 0.5 * fres;
	}

	vec3 n_w = normalize(T * (n0.x - grad.x) + B * (n0.y - grad.y) + ng * 1.0 + smusso);
	ALBEDO = alb;
	ROUGHNESS = clamp(rgh, 0.03, 1.0);
	METALLIC = met;
	SPECULAR = 0.5;
	AO = cav;
	AO_LIGHT_AFFECT = 0.45;
	EMISSION = emi;
	NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);
}
