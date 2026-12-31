shader_type spatial;
// Roccia di vetroresina dipinta: gesso sotto la vernice, giunti di stampo, buchi con la rete dentro. Il bagnato è la stessa
// misura della presa di lei: fin dove la roccia è scura lei arriva, poi una riga di sale, poi è asciutto.
// Al buio la regola si legge da sola: il bagnato è nero e lucido e ci si specchia la brace, il sale è opaco e non riflette niente.
render_mode diffuse_burley;
#include "res://assets/rapide/shader/cielo_rapide.gdshaderinc"
uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orh_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tinta : source_color = vec3(0.86, 0.90, 0.86);
uniform float scala = 0.34;
uniform vec4 pozze[8];        // centro x z, semiassi (tonde), quota del pelo in pozze_y
uniform vec4 pozze_dati[8];   // pelo, 1 = quadrata, attiva, -
uniform int n_pozze = 0;
uniform float bagnato_fin = 1.35;
uniform float anello = 1.0;
uniform vec3 laguna = vec3(-2.862, -1.588, -0.750);     // angoli: da, soglia, fino
uniform vec3 laguna_y = vec3(-0.95, -1.15, 0.5);        // i due peli, quanto sale la mano
uniform vec3 lei = vec3(0.0, -90.0, 0.0);
uniform float lei_luce = 0.0;
uniform float lava = 0.0;     // il vulcano di notte
uniform float chiara = 1.5;   // quanta luce rende la vernice asciutta
uniform float filo = 0.20;    // il filo di brace sugli spigoli contro il telo (tre volte tanto dalla pedana a R5, dove il faro non arriva, e quando il faro caduto riparte)
uniform float batte = 0.0;    // il cuore del vulcano, nella notte: 0 fermo, 1 il colpo
uniform float piena = -90.0;  // il pelo della piena (dopo l'onda)
varying vec3 v_r; varying vec3 v_n;
void vertex() { v_r = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - rap_origine; v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float dal_bordo(vec2 p, int i) {
	vec4 q = pozze[i];
	if (pozze_dati[i].y > 0.5) { vec2 b = abs(p - q.xy) - q.zw; return length(max(b, 0.0)) + min(max(b.x, b.y), 0.0); }
	vec2 e = (p - q.xy) / q.zw; float l = length(e); vec2 bordo = q.xy + e / max(l, 0.001) * q.zw; return (l - 1.0 > 0.0 ? 1.0 : -1.0) * distance(p, bordo);
}
// le tre proiezioni dal mondo: si leggono solo quelle che pesano, quasi sempre una o due (prima erano nove letture a pixel, più sei da vicino)
void pelle(vec3 p, vec3 dx, vec3 dy, vec3 w, out vec3 a, out vec3 o, out vec3 t) {
	a = vec3(0.0); o = vec3(0.0); t = vec3(0.0);
	if (w.x > 0.0) { a += textureGrad(col_tex, p.zy, dx.zy, dy.zy).rgb * w.x; o += textureGrad(orh_tex, p.zy, dx.zy, dy.zy).rgb * w.x; t += textureGrad(nrm_tex, p.zy, dx.zy, dy.zy).rgb * w.x; }
	if (w.y > 0.0) { a += textureGrad(col_tex, p.xz, dx.xz, dy.xz).rgb * w.y; o += textureGrad(orh_tex, p.xz, dx.xz, dy.xz).rgb * w.y; t += textureGrad(nrm_tex, p.xz, dx.xz, dy.xz).rgb * w.y; }
	if (w.z > 0.0) { a += textureGrad(col_tex, p.xy, dx.xy, dy.xy).rgb * w.z; o += textureGrad(orh_tex, p.xy, dx.xy, dy.xy).rgb * w.z; t += textureGrad(nrm_tex, p.xy, dx.xy, dy.xy).rgb * w.z; }
}
void fragment() {
	vec3 n = normalize(v_n), w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z; w = max(w - 0.07, vec3(0.0)); w /= w.x + w.y + w.z;
	float dist = length(VERTEX); vec3 p = v_r * scala + vec3(0.13, 0.41, 0.77), dpx = dFdx(p), dpy = dFdy(p), a, o, t;
	pelle(p, dpx, dpy, w, a, o, t); t = t * 2.0 - 1.0;
	float vicino = smoothstep(7.0, 1.5, dist);
	if (vicino > 0.0) {
		vec3 p2 = v_r * scala * 3.7, ex = dpx * 3.7, ey = dpy * 3.7, a2 = vec3(0.0), t2 = vec3(0.0);
		if (w.x > 0.0) { a2 += textureGrad(col_tex, p2.zy, ex.zy, ey.zy).rgb * w.x; t2 += textureGrad(nrm_tex, p2.zy, ex.zy, ey.zy).rgb * w.x; }
		if (w.y > 0.0) { a2 += textureGrad(col_tex, p2.xz, ex.xz, ey.xz).rgb * w.y; t2 += textureGrad(nrm_tex, p2.xz, ex.xz, ey.xz).rgb * w.y; }
		if (w.z > 0.0) { a2 += textureGrad(col_tex, p2.xy, ex.xy, ey.xy).rgb * w.z; t2 += textureGrad(nrm_tex, p2.xy, ex.xy, ey.xy).rgb * w.z; }
		t.xy += (t2.xy * 2.0 - 1.0) * 0.55 * vicino; a *= mix(1.0, 0.72 + dot(a2, vec3(0.33)) * 1.5, vicino * 0.7);
	}
	float ao = COLOR.r, cav = COLOR.g, cammina = COLOR.b, su = smoothstep(0.35, 0.8, n.y);
	// il colore: ocra, ma dipinto a macchie, più rosso nelle cavità, più chiaro sugli spigoli
	float mac = fbm2(v_r.xz * 0.31 + v_r.y * 0.22), strato = vn(vec2(v_r.y * 3.3 + v_r.x * 0.5 + mac, 2.0));
	a *= tinta * mix(vec3(0.62, 0.50, 0.44), vec3(1.12, 1.02, 0.90), smoothstep(0.25, 0.7, mac)) * mix(0.72, 1.1, strato);
	a = mix(a, a * vec3(0.46, 0.37, 0.32), cav * 0.85); a = mix(a, a * 1.5 + 0.02, smoothstep(0.35, 0.0, cav) * 0.30);
	// trent'anni di sale e di fumo: la vernice ha perso metà del colore, e in basso e nelle cavità è quasi nera
	a = mix(vec3(dot(a, vec3(0.30, 0.59, 0.11))), a, 0.50) * vec3(0.66, 0.63, 0.62) * mix(1.0, 0.62, smoothstep(0.25, 0.75, vn(v_r.xz * 0.75 + vec2(0.0, v_r.y * 1.9) + 21.0))) * chiara;
	float rug = clamp(o.g * 0.95 + 0.06, 0.45, 1.0);
	// vernice venuta via: gesso chiaro, col bordo; dentro, dove è venuto via anche quello, la rete di ferro
	float sc = fbm(v_r.xz * 1.25 + vec2(v_r.y * 1.1, -v_r.y * 0.7) + 3.0) + 0.10 * (0.5 - cav);
	float gesso = smoothstep(0.655, 0.67, sc) * (1.0 - 0.75 * cammina); a = mix(a, vec3(0.185, 0.170, 0.150) * (0.55 + 0.6 * vn(v_r.xz * 9.0 + v_r.y * 7.0)), gesso * 0.70);
	a *= 1.0 - 0.45 * smoothstep(0.635, 0.655, sc) * (1.0 - smoothstep(0.655, 0.665, sc));
	// giunti di stampo: ogni 2,6 m, a filo, con lo stucco spaccato
	vec3 gj = abs(fract((v_r + vec3(0.25 * sin(v_r.y * 1.3), 0.2 * sin(v_r.x * 0.9), 0.25 * sin(v_r.x * 1.1 + v_r.y))) / vec3(2.63, 3.10, 2.63)) - 0.5) * 2.63;
	float gi = min(mix(9.0, gj.x, step(0.35, 1.0 - w.x)), mix(9.0, gj.z, step(0.35, 1.0 - w.z))); float fw = fwidth(gi) + 0.006;
	float giunto = smoothstep(0.012 + fw, 0.012, abs(gi - 0.03)) * step(0.4, vn(v_r.zx * 0.9 + 4.0)); a *= 1.0 - 0.6 * giunto * (1.0 - 0.6 * smoothstep(6.0, 14.0, dist));
	// quanto è lontano dall'acqua di lei: lo stesso numero della presa
	float bagn = 0.0, sale = 0.0, riva = 0.0;
	float mosso = (vn(v_r.xz * 3.3) - 0.5) * 0.10 + (vn(v_r.xz * 11.0) - 0.5) * 0.04;
	float grana = vn(v_r.xz * 22.0);
	for (int i = 0; i < n_pozze; i++) {
		float d = dal_bordo(v_r.xz, i) + mosso;
		if (d > bagnato_fin + 0.4) continue;
		float vale = pozze_dati[i].z * smoothstep(0.02, -0.03, v_r.y - pozze_dati[i].x - 1.0 + mosso);
		bagn = max(bagn, vale * smoothstep(bagnato_fin + 0.02, bagnato_fin - 0.05, d));
		sale = max(sale, vale * exp(-pow((d - bagnato_fin - 0.035) / 0.028, 2.0)) + 0.35 * vale * exp(-pow((d - bagnato_fin - 0.13) / 0.05, 2.0)) * grana);
	}
	bagn *= anello; sale *= anello * smoothstep(0.25, 0.7, n.y) * (0.65 + 0.5 * vn(v_r.xz * 17.0));
	// la laguna: la sua mano arriva a mezzo metro sopra il pelo, tutto attorno a ogni scoglio (PiantaRapide.bagnato)
	float ang = atan(v_r.z - RAP_C.y, v_r.x - RAP_C.x);
	if (ang > laguna.x && ang < laguna.z) {
		float pelo = ang < laguna.y ? laguna_y.x : laguna_y.y, h = v_r.y - pelo - laguna_y.z + mosso * 0.8;
		bagn = max(bagn, smoothstep(0.02, -0.03, h) * anello);
		sale = max(sale, (exp(-pow((h - 0.03) / 0.022, 2.0)) + 0.4 * exp(-pow((h - 0.09) / 0.03, 2.0)) * grana) * anello * (0.65 + 0.5 * vn(v_r.xz * 17.0 + v_r.y * 9.0)) * smoothstep(9.0, 9.6, length(v_r.xz - RAP_C)));
	}
	float ristagno = su * cammina * step(v_r.y, -0.45);
	if (ristagno > 0.01) ristagno *= smoothstep(0.54, 0.62, fbm(v_r.xz * 0.9 + 11.0) + 0.12 * cav);
	riva = max(riva, smoothstep(0.35, 0.0, v_r.y - piena));
	float umido = max(max(bagn, riva), ristagno * 0.85);
	a = mix(a, a * vec3(0.17, 0.18, 0.20), umido * 0.95); a = mix(a, vec3(0.62, 0.60, 0.55), clamp(sale, 0.0, 1.0) * 0.72 * (1.0 - riva));
	rug = mix(rug, mix(0.16, 0.05, ristagno), umido); float piatto = mix(1.0, 0.45, umido) * (1.0 - 0.92 * ristagno);
	vec3 nn = normalize(n + (t.x * (abs(n.y) > 0.6 ? vec3(1, 0, 0) : normalize(cross(vec3(0, 1, 0), n))) + t.y * (abs(n.y) > 0.6 ? vec3(0, 0, 1) : vec3(0, 1, 0))) * 0.95 * piatto);
	ALBEDO = clamp(a, 0.0, 0.85); ROUGHNESS = rug; SPECULAR = mix(0.28, 0.5, umido); float occ = ao * mix(1.0, o.r, 0.7); AO = occ; AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	vec3 em = vec3(0.0);
	// il filo della brace sul bagnato: è un riflesso, non una luce. Dove è asciutto, dove c'è il sale e dietro uno spigolo non c'è
	float specchia = umido * (1.0 - clamp(sale, 0.0, 1.0));
	vec3 v = normalize(v_r - (INV_VIEW_MATRIX[3].xyz - rap_origine));
	// contro il telo acceso lo spigolo di ogni roccia prende un filo di brace, anche dove la lampada non arriva: dice dove finisce la pietra
	// e dove comincia l'acqua. Dietro il vulcano no: lì il telo non si vede
	if (rap_sole.w > 0.01) {
		vec2 vd = vec2(cos(rap_sole.x), sin(rap_sole.x)), pc = v_r.xz - RAP_C; float lungo = dot(pc, vd), lato = abs(pc.x * vd.y - pc.y * vd.x);
		vec3 L = normalize(vec3(RAP_C.x + vd.x * RAP_R, rap_sole.y + 0.6, RAP_C.y + vd.y * RAP_R) - v_r);
		float bordo = pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 3.0) * smoothstep(0.02, 0.5, dot(nn, L)) * occ * occ;
		em += rap_brace() * rap_sole.w * filo * (1.0 + 2.2 * max(smoothstep(27.0, 22.0, v_r.x) * smoothstep(6.0, 8.5, v_r.x), rap_prova)) * bordo * mix(1.0, smoothstep(6.0, 9.0, lato), smoothstep(1.0, -2.0, lungo));
	}
	if (specchia > 0.02 && rap_sole.w > 0.01) {
		vec3 rf = reflect(v, nn);
		float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 4.0);
		em += rap_specchio(v_r, rf) * fr * specchia * smoothstep(-0.02, 0.10, rf.y) * smoothstep(0.25, 0.75, occ) * mix(0.35, 1.0, ristagno);
	}
	// la rete di luce che lei fa ballare sulla roccia attorno alla sua pozza
	if (lei_luce > 0.0) {
		float dl = length(v_r - lei); vec2 cq = v_r.xz * 1.9 + v_r.y * 1.1;
		float ca = pow(clamp(1.0 - abs(vn(cq + TIME * 0.45) - vn(cq * 1.27 - TIME * 0.36 + 5.0)) * 1.7, 0.0, 1.0), 7.0);
		em += vec3(1.0, 0.24, 0.60) * lei_luce * ca * exp(-dl * 0.55) * 0.55 * a * 6.0;
	}
	if (lava > 0.0) {
		float r = length(v_r.xz - RAP_C); float ang = atan(v_r.z - RAP_C.y, v_r.x - RAP_C.x);
		float sulv = smoothstep(9.8, 8.6, r) * smoothstep(-1.2, 1.0, v_r.y);
		float c = abs(vn(vec2(ang * 7.0 + sin(v_r.y * 1.1) * 0.7, v_r.y * 0.35)) - 0.5);
		em += vec3(1.0, 0.11, 0.015) * lava * (1.0 + 0.9 * batte) * sulv * (smoothstep(0.028, 0.0, c) * 0.62 * step(0.42, vn(vec2(ang * 5.0, v_r.y * 0.8))) + 0.035 * cav);
		// nel colpo si legge la strada: il filo rosso sugli spigoli che guardano il cratere, e la riga del sale lungo la riva
		if (batte > 0.01) {
			vec3 Lc = vec3(RAP_C.x, 5.2, RAP_C.y) - v_r; float dc = length(Lc); Lc /= dc;
			float bc = pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 3.0) * smoothstep(0.02, 0.5, dot(nn, Lc)) * occ * occ;
			em += vec3(1.0, 0.10, 0.012) * lava * batte * exp(-dc * 0.035) * (0.80 * bc + 0.45 * clamp(sale, 0.0, 1.0));
		}
	}
	EMISSION = em;
}
