// Il cielo dipinto delle rapide: una funzione sola per la tela, per il riflesso nelle pozze e per le scaglie cadute.
// Quello che si vede e quello che si specchia non possono litigare. Coordinate R della pianta (assets/rapide/pianta.json).
// Nel tramonto il rosa non c'è: nessun colore fra 300 e 350 gradi di tinta (test_rapide_cielo).
// È un tramonto che muore (scelta dell'autore, 30 dicembre): la vernice non fa luce sua. La accende la lampada dietro, in una fascia larga
// e bassa attorno al disco; sopra e lontano è stoffa al buio, appena petrolio. Il disco è una brace consumata, con pezzi già spenti.
uniform vec3 rap_origine = vec3(0.0);        // l'origine R nel mondo
uniform vec4 rap_sole = vec4(-0.0886, 4.2, 2.5, 1.0);   // angolo (rad), quota, raggio, forza della lampada
uniform float rap_ora = 0.0;                 // 0 tramonto alto, 1 sole all'orizzonte
uniform float rap_notte = 0.0;               // 1: il sole è caduto
uniform float rap_luna = 0.0;                // 0-1: spento il sole, la notte che entra dal boccaporto dietro la tela
uniform float rap_lampo = 0.0;               // il fulmine dietro la tela
uniform float rap_prova = 0.0;               // il faro caduto che prova a ripartire (0-1): dentro il disco c'è chi lo tira su
uniform vec4 rap_tela = vec4(0.42, 0.22, 2.8, 0.55);      // quanto luce: la fascia attorno al disco, il filo lungo l'orizzonte, la stoffa al buio, il disco
uniform float rap_pende = 0.0;               // il sole appeso si sposta (m, lungo la tela)
uniform vec4 rap_sagoma = vec4(0.0, 0.0, 0.0, 0.0);     // x,y del bambino rispetto al sole, z: 0 niente 1 tira 2 in piedi, w: lato
const vec2 RAP_C = vec2(22.0, 11.0);
const float RAP_R = 21.5;
const float RAP_ALTO = 9.2;
const float RAP_OMBRA = 1.7;
const float RAP_PASSERELLA_BASSA = 0.85;   // le stesse quote in sole_finto.gd
const float RAP_PASSERELLA_ALTA = 4.6;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
// (due ottave: per le macchie larghe bastano, e costano la metà)
float fbm2(vec2 p) { return 0.5625 * vn(p) + 0.375 * vn(mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.1); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.1; a *= 0.5; } return s; }

// lo strappo di traverso sotto il sole: una bocca sotto un occhio
float rap_strappo(vec2 q, float largo) {
	float w = 5.4 * largo; float k = max(1.0 - (q.x * q.x) / (w * w), 0.0);
	float c = 0.95 + 0.055 * q.x + 0.030 * q.x * q.x;
	float fr = (vn(vec2(q.x * 1.3, 3.0)) - 0.5) * 0.35 + (vn(vec2(q.x * 13.0, 7.0)) - 0.5) * 0.10;
	float su = c + 0.40 * largo * sqrt(k) + fr * k, giu = c - 0.55 * largo * sqrt(k) - fr * 0.7 * k;
	return step(abs(q.x), w) * smoothstep(0.0, 0.03, su - q.y) * smoothstep(0.0, 0.03, q.y - giu);
}
float rap_seg(vec2 p, vec2 a, vec2 b, float r) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r; }
// il bambino con la testa a cubo: 1,05 m, i piedi a y 0; tira la catena con tutto il peso, o sta fermo con la catena rotta in mano
float rap_bimbo(vec2 p, float posa) {
	float d; vec2 t;
	if (posa < 1.5) {
		// in piedi, i due piedi puntati sulla passerella, buttato indietro col peso: tira lui. Le mani davanti al petto, la testa lontana dalla catena
		d = rap_seg(p, vec2(0.23, 0.38), vec2(0.36, 0.66), 0.125);                 // busto
		d = min(d, rap_seg(p, vec2(0.20, 0.38), vec2(0.06, 0.23), 0.065)); d = min(d, rap_seg(p, vec2(0.06, 0.23), vec2(-0.10, 0.065), 0.055));
		d = min(d, rap_seg(p, vec2(-0.10, 0.045), vec2(-0.17, 0.045), 0.045));     // piede avanti
		d = min(d, rap_seg(p, vec2(0.25, 0.38), vec2(0.20, 0.20), 0.065)); d = min(d, rap_seg(p, vec2(0.20, 0.20), vec2(0.17, 0.065), 0.055));
		d = min(d, rap_seg(p, vec2(0.17, 0.045), vec2(0.09, 0.045), 0.045));       // piede dietro
		d = min(d, rap_seg(p, vec2(0.33, 0.68), vec2(0.17, 0.52), 0.048)); d = min(d, rap_seg(p, vec2(0.17, 0.52), vec2(0.0, 0.57), 0.045));
		d = min(d, rap_seg(p, vec2(0.36, 0.62), vec2(0.20, 0.49), 0.048)); d = min(d, rap_seg(p, vec2(0.20, 0.49), vec2(0.07, 0.55), 0.045));
		t = p - vec2(0.44, 0.93); t = mat2(vec2(0.95, 0.31), vec2(-0.31, 0.95)) * t;
	} else {
		d = rap_seg(p, vec2(0.0, 0.42), vec2(0.0, 0.70), 0.13);
		d = min(d, rap_seg(p, vec2(-0.07, 0.40), vec2(-0.10, 0.04), 0.06)); d = min(d, rap_seg(p, vec2(0.07, 0.40), vec2(0.10, 0.04), 0.06));
		d = min(d, rap_seg(p, vec2(-0.12, 0.72), vec2(-0.24, 0.40), 0.05)); d = min(d, rap_seg(p, vec2(0.12, 0.72), vec2(0.25, 0.42), 0.05));
		t = p - vec2(0.0, 1.02);
	}
	vec2 b = abs(t) - vec2(0.19); d = min(d, length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.02);
	return smoothstep(0.012, -0.012, d);
}
// il rosso della lampada, più scuro mentre scende
vec3 rap_brace() { return mix(vec3(0.85, 0.075, 0.006), vec3(0.80, 0.045, 0.004), smoothstep(0.0, 0.85, rap_ora)); }
// quanto della tela prende luce: 1 attorno al disco, zero in alto e di lato (d di fianco e in su, in metri)
float rap_fascia(float xs, float su) { float k = xs / 10.5, h = max(su - 0.6, 0.0) / 3.1; return exp(-k * k) * exp(-h * h); }
// il filo di tramonto lungo tutto l'orizzonte dipinto: è basso e largo, e ci si stagliano palme, tiki e fenicotteri anche lontano dal disco
float rap_orizzonte(float xs, float y) { float k = xs / 21.0, h = max(y - 0.8, 0.0) / 1.9; return exp(-k * k) * exp(-h * h); }
// la brace vista in uno specchio che sta in p e guarda verso r: il disco e la sua fascia, senza pittura (per la roccia bagnata costa poco)
vec3 rap_specchio(vec3 p, vec3 r) {
	vec2 o = p.xz - RAP_C; float A = dot(r.xz, r.xz), B = dot(o, r.xz), C = dot(o, o) - RAP_R * RAP_R;
	vec3 q = p + r * ((-B + sqrt(max(B * B - A * C, 0.0))) / max(A, 1e-5));
	float xs = (atan(q.z - RAP_C.y, q.x - RAP_C.x) - rap_sole.x) * RAP_R - rap_pende, d = length(vec2(xs, q.y - rap_sole.y));
	return rap_brace() * rap_sole.w * (1.10 * rap_tela.w * smoothstep(rap_sole.z + 0.5, rap_sole.z - 0.9, d) + 0.40 * rap_tela.x * rap_fascia(xs, q.y - rap_sole.y) + 0.40 * rap_tela.y * rap_orizzonte(xs, q.y)) * smoothstep(-1.5, 0.4, q.y);
}
vec3 rap_scala(vec3 a, vec3 b, vec3 c, vec3 d, float v) {
	return v < 0.22 ? mix(a, b, smoothstep(0.0, 0.22, v)) : v < 0.55 ? mix(b, c, smoothstep(0.22, 0.55, v)) : mix(c, d, smoothstep(0.55, 1.0, v));
}
// a = angolo attorno al vulcano (rad), y = quota R (m). fine = 0 per i riflessi. Ritorna il colore (HDR).
vec3 cielo_rapide(float a, float y, float fine) {
	float x = a * RAP_R, xs = (a - rap_sole.x) * RAP_R - rap_pende;
	float v = clamp((y + 0.6) / 9.6, 0.0, 1.0), o = rap_ora, n = rap_notte;
	float lato = exp(-xs * xs / 260.0);                    // la meta del cielo verso il sole è più calda
	vec3 alto = mix(vec3(0.007, 0.017, 0.022), vec3(0.004, 0.010, 0.014), o);
	vec3 g = rap_scala(vec3(0.92, 0.36, 0.055), vec3(0.62, 0.17, 0.022), vec3(0.22, 0.062, 0.022), alto, v);
	vec3 b = rap_scala(vec3(0.80, 0.16, 0.012), vec3(0.36, 0.062, 0.010), vec3(0.085, 0.026, 0.018), alto, v);
	vec3 col = mix(g, b, o);
	vec3 fred = rap_scala(vec3(0.21, 0.072, 0.016), vec3(0.10, 0.038, 0.014), vec3(0.030, 0.022, 0.016), alto, v);
	col = mix(mix(fred, fred * 0.55, o), col, 0.20 + 0.80 * lato) * mix(vec3(1.35, 1.25, 1.15), vec3(1.70, 1.30, 0.75), lato);
	// nuvole a pennellate larghe, coricate, accese da sotto dalla parte del sole
	vec2 pn = vec2(x * 0.115 + 0.04 * y, y * 0.62 - 0.05 * x);
	float w = fbm2(pn * 1.3 + 3.0); float nu = fbm(pn + vec2(w * 1.1, w * 0.5) + 1.7), nu2 = fine > 0.5 ? fbm(pn + vec2(w * 1.1, w * 0.5) + vec2(1.7, 1.93)) : nu;
	float banco = smoothstep(0.42, 0.60, nu) * smoothstep(0.05, 0.22, v) * (1.0 - 0.45 * smoothstep(0.75, 1.0, v));
	float acc = clamp((nu2 - nu) * 5.0 + 0.45, 0.0, 1.0);
	vec3 scura = mix(vec3(0.085, 0.026, 0.012), vec3(0.012, 0.010, 0.009), smoothstep(0.25, 0.95, v)) * (1.0 - 0.45 * o);
	vec3 accesa = mix(vec3(0.26, 0.070, 0.012), mix(vec3(1.10, 0.36, 0.045), vec3(0.95, 0.15, 0.012), o), lato);
	col = mix(col, mix(scura, accesa, acc * acc * (1.0 - 0.55 * v)), banco * 0.88);
	// mare dipinto in fondo, con la strada di luce
	float oriz = 0.62; float m = smoothstep(0.05, -0.05, y - oriz + 0.05 * sin(x * 0.7));
	float onda = vn(vec2(x * 0.9, y * 8.0)) * 0.6 + vn(vec2(x * 2.3, y * 19.0)) * 0.4;
	vec3 mare = mix(vec3(0.050, 0.040, 0.045), vec3(0.45, 0.19, 0.06), onda * onda * (0.35 + lato)) * (1.0 - 0.4 * o);
	mare += mix(vec3(1.5, 0.75, 0.25), vec3(1.4, 0.36, 0.07), o) * exp(-xs * xs / (3.0 + 2.5 * max(oriz - y, 0.0))) * smoothstep(0.42, 0.62, onda);
	col = mix(col, mare, m);
	// la luce che c'è dietro: una fascia attorno al disco, e il rosso della lampada passa nella vernice. Dove non arriva, stoffa petrolio
	float fascia = rap_fascia(xs, y - rap_sole.y);
	float gr = dot(col, vec3(0.30, 0.59, 0.11));
	col = mix(vec3(gr), col, 0.55) * vec3(0.82, 0.40, 0.30) * (0.012 + rap_tela.x * fascia + rap_tela.y * rap_orizzonte(xs, y)) * rap_sole.w;
	col += vec3(0.0016, 0.0030, 0.0046) * rap_tela.z * (0.45 + 1.1 * nu) * (1.0 - 0.6 * fascia);
	// la notte: petrolio, quasi nero
	vec3 nott = rap_scala(vec3(0.010, 0.017, 0.028), vec3(0.007, 0.012, 0.022), vec3(0.004, 0.007, 0.014), vec3(0.002, 0.003, 0.008), v) * (0.7 + 0.6 * nu) * (1.0 + 3.2 * rap_luna);
	col = mix(col, nott, n);
	// la lampada dietro la tela: disco, orlo, alone nella trama
	float d = length(vec2(xs, y - rap_sole.y)), rs = rap_sole.z, f = rap_sole.w;
	vec3 cs = rap_brace();
	float disco = smoothstep(rs + 0.05, rs - 0.10, d);
	float cuore = 1.0 - 0.30 * smoothstep(0.0, rs, d);
	// il disco è seta su un telaio: raggi appena più scuri, un orlo
	float rag = abs(fract(atan(y - rap_sole.y, xs) * 8.0 / TAU) - 0.5) * 2.0; float telaio = 1.0 - 0.10 * smoothstep(0.94, 1.0, rag) * smoothstep(0.3, 1.0, d / rs);
	// (consumato: la seta è bruciata a macchie, e dietro mancano file intere di lampadine)
	float usura = d < rs + 0.1 ? smoothstep(0.30, 0.68, fbm(vec2(xs * 0.42 + 5.0, (y - rap_sole.y) * 0.50 + 2.0))) : 1.0;
	float alone = 0.20 * exp(-max(d - rs, 0.0) * 0.75) + 0.045 * exp(-max(d - rs, 0.0) * 0.22);
	col += cs * f * rap_tela.w * alone * (1.0 - 0.45 * banco);
	col = mix(col, cs * (0.05 + 0.92 * f) * rap_tela.w * mix(0.26, 1.0, usura) * cuore * telaio, disco * smoothstep(0.0, 0.25, f) * (1.0 - 0.9 * n));
	// centine e catene, 1,2 m dietro: si intuiscono dove la luce le stampa sulla tela
	float cost = abs(fract(a / 0.12566) - 0.5) * 0.12566 * RAP_R; float ombra_c = smoothstep(0.16, 0.02, cost);
	if (fine > 0.5) {
		col *= 1.0 - 0.22 * ombra_c * (0.35 + 0.65 * lato) * (1.0 - n) * (1.0 - disco * 0.6);
		// pennello, trama, cuciture, pieghe, colature
		col *= 0.86 + 0.28 * vn(vec2(x * 1.1 + y * 0.8, y * 11.0 + sin(x * 0.7)));
		col *= 0.93 + 0.14 * vn(vec2(x * 38.0, y * 38.0));
		float cu = abs(fract(x / 3.05) - 0.5) * 3.05; col *= mix(0.55, 1.0, smoothstep(0.0, 0.03, cu)) * (1.0 + 0.10 * exp(-cu * 9.0));
		col *= 0.93 + 0.10 * sin(x * 2.05 + sin(y * 0.8) * 0.9);
		float cr = smoothstep(0.62, 0.86, vn(vec2(x * 2.3, 1.0))) * vn(vec2(x * 7.0, y * 0.6)); col *= mix(vec3(1.0), vec3(0.50, 0.36, 0.26), cr * smoothstep(0.1, 0.8, v));
	}
	// dietro la tela: il ferro della nave. Si vede dagli strappi e, per un decimo di secondo, dappertutto
	float corr = step(abs(fract((y + 0.4) / 2.3) - 0.5) * 2.3, 0.06); float ossa = max(step(cost, 0.085), corr);
	// (l'ombra sulla tela è più grande di chi la fa: il boccaporto è dietro di lui)
	float catena = step(rap_seg(vec2(xs, y - rap_sole.y), vec2(0.0, rs), vec2(rap_sagoma.x - 0.02 * RAP_OMBRA * abs(rap_sagoma.w), rap_sagoma.y + 0.57 * RAP_OMBRA), 0.055), 0.0) * step(0.5, rap_sagoma.z) * step(rap_sagoma.z, 1.5);
	catena = max(catena, step(abs(xs), 0.035) * step(rap_sole.y + rs, y)) * step(0.35, fract(y * 9.0));
	float bimbo = rap_sagoma.z > 0.75 ? rap_bimbo(vec2((xs - rap_sagoma.x) * rap_sagoma.w, y - rap_sole.y - rap_sagoma.y) / RAP_OMBRA, rap_sagoma.z) : 0.0;
	// (in piedi: dalla mano pende la catena rotta)
	bimbo = max(bimbo, step(1.5, rap_sagoma.z) * step(abs(xs - rap_sagoma.x - 0.25 * RAP_OMBRA * rap_sagoma.w), 0.05) * step(rap_sole.y + rap_sagoma.y + 0.06, y) * step(y, rap_sole.y + rap_sagoma.y + 0.42 * RAP_OMBRA) * step(0.3, fract(y * 7.0)));
	// (le due passerelle dietro la tela, larghe quanto lei: il piano, il corrimano, i montanti. I piedi del bambino stanno lì)
	float pass = 0.0;
	for (int i = 0; i < (rap_lampo > 0.0 ? 2 : 0); i++) {
		float h = y - (i == 0 ? RAP_PASSERELLA_BASSA : RAP_PASSERELLA_ALTA);
		pass = max(pass, step(-0.16, h) * step(h, 0.035));
		pass = max(pass, step(abs(h - 1.0), 0.025) * 0.8); pass = max(pass, step(0.0, h) * step(h, 1.0) * step(abs(fract(x / 1.6) - 0.5) * 1.6, 0.02) * 0.8);
	}
	float opaco = clamp(ossa * 0.9 + catena + bimbo + pass, 0.0, 1.0);
	vec3 lam = vec3(0.60, 0.76, 1.0) * rap_lampo * 0.34 * (0.7 + 0.6 * vn(vec2(x * 0.25, y * 0.3)));
	vec3 dietro = vec3(0.0045, 0.0040, 0.0045) * (0.5 + vn(vec2(x * 1.1, y * 1.6))) * (1.0 - 0.7 * ossa) + lam * 2.0 * (1.0 - opaco);
	dietro += cs * f * 0.035 * exp(-max(d - rs, 0.0) * 0.5) * (1.0 - ossa * 0.5);
	// (nello strappo il disco è nudo: ferro e lampadine)
	vec2 gq = vec2(xs, y - rap_sole.y) / 0.62; gq.x += 0.5 * mod(floor(gq.y), 2.0); vec2 fg = fract(gq) - 0.5;
	float viva = step(0.18 + 0.45 * n, h21(floor(gq) + 3.0)); float den = step(d, rs);
	dietro += den * (viva * step(0.42, vn(floor(gq) * 0.37 + 9.0)) * exp(-dot(fg, fg) * 38.0) * vec3(1.0, 0.42, 0.13) * 0.85 * f + vec3(0.035, 0.009, 0.002) * f);
	dietro *= 1.0 - 0.85 * clamp(step(abs(d - rs), 0.06) + den * (step(abs(xs), 0.03) + step(abs(y - rap_sole.y), 0.03)), 0.0, 1.0);
	col = mix(col, col * 0.4 + lam * 1.3 * (1.0 - opaco), clamp(rap_lampo, 0.0, 1.0) * 0.88);
	float cu2 = abs(fract(x / 3.05) - 0.5) * 3.05;
	float buco = fbm(vec2(x * 1.15 + 7.0, y * 0.42 + 3.0)) + 0.13 * smoothstep(0.45, 0.0, cu2) + 0.05 * smoothstep(0.6, 1.0, v) - 0.05 - 0.4 * disco;
	float buchi = smoothstep(0.665, 0.69, buco);
	vec2 qs = vec2(xs + rap_pende, y); float st = rap_strappo(qs, 1.0);
	float ap = max(buchi, st);
	float lembo = clamp(rap_strappo(qs + vec2(0.0, 0.02), 1.07) - st, 0.0, 1.0) + smoothstep(0.64, 0.665, buco) * (1.0 - buchi);
	if (fine > 0.5) col = mix(col, col * 0.45 + vec3(0.018, 0.006, 0.003) * lato * fascia * f * (1.0 - n), clamp(lembo, 0.0, 1.0) * 0.75);
	col = mix(col, dietro, ap);
	return max(col * (1.0 - 0.93 * max(bimbo, pass * 0.9 * step(0.01, rap_lampo)) * step(0.01, rap_lampo + rap_prova)), vec3(0.0));
}
