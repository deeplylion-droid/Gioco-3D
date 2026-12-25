// Il vetro degli oblo' che danno sul mare: dietro non c'e' niente, si calcola col raggio dalla camera (come
// oblo_abisso.gdshader). Il mare sta orizzontale davvero (nave_giu): e' la nave che pende, quindi l'orizzonte s'inclina,
// sale e scende, e quando l'onda e' piu' alta del vetro si vede sott'acqua. Pioggia sul vetro, condensa, lampi.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

#include "res://addons/grafica/nave/nave_comune.gdshaderinc"

uniform float quota_mare = -0.55;          // il mare fermo, rispetto al pavimento (m)
uniform float altezza_onde = 0.9;          // a tempesta piena (m)
uniform vec3 buio : source_color = vec3(0.012, 0.02, 0.03);
uniform vec3 orizzonte : source_color = vec3(0.2, 0.25, 0.32);
uniform vec3 cielo_alto : source_color = vec3(0.045, 0.06, 0.095);
uniform vec3 sotto : source_color = vec3(0.012, 0.07, 0.075);
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);
uniform float luce = 1.0;
uniform float condensa : hint_range(0.0, 1.0) = 0.16;
// il disegno col dito dall'altra parte: 0 niente, 1 finito
uniform float disegno : hint_range(0.0, 1.0) = 0.0;
uniform vec3 disegno_dove = vec3(1e6);     // il centro dell'oblo' col disegno
// il palmo o il getto che puliscono (vetri_appannati.gd): la maschera, su quale oblo', quanto e' ancora aperta
uniform sampler2D pulito_tex : hint_default_black, repeat_disable;
uniform vec3 pulito_c = vec3(1e6);
uniform float pulito : hint_range(0.0, 1.0) = 0.0;

// gli oblo' che non danno sul mare (in sala i sette a est contro la torre): x > cieco.x e z < cieco.y restano appannati e neri
uniform vec2 cieco = vec2(1e6, -1e6);
uniform float guadagno = 1.6;              // l'orizzonte pende un po' piu' del vero: si legge anche da lontano

varying vec3 v_w;

vec3 insu() {
	return normalize(vec3(-nave_giu.x * guadagno, -nave_giu.y, -nave_giu.z * guadagno));
}

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// le onde grosse, lunghe e ripide (m)
float onde(vec2 p, float t) {
	float a = altezza_onde * (0.25 + 0.75 * nave_giu.w);
	float o = 0.0;
	vec2 d1 = vec2(0.94, 0.34);
	vec2 d2 = vec2(0.6, -0.8);
	float f1 = dot(p, d1) * 0.16 - t * 0.95;
	float f2 = dot(p, d2) * 0.31 - t * 1.3 + 1.7;
	o += (pow(0.5 + 0.5 * sin(f1), 2.2) - 0.35) * 1.25;
	o += (pow(0.5 + 0.5 * sin(f2), 1.8) - 0.4) * 0.5;
	o += (nave_fbm3(p * 0.45 + d1 * t * 0.5) - 0.5) * 0.55;
	return o * a;
}

// quanto sta il punto sopra (+) o sotto (-) il mare
float sul_mare(vec3 p, float t) {
	return dot(p, insu()) + nave_moto.z - quota_mare - onde(p.xz, t);
}

vec3 cielo(vec3 d, float t) {
	float h = max(dot(d, insu()), 0.0);
	vec2 p = d.xz / (h + 0.14) * 1.4 + t * 0.03;
	float n = smoothstep(0.25, 0.85, nave_fbm3(p));
	vec3 c = mix(orizzonte, cielo_alto, pow(clamp(h * 1.6, 0.0, 1.0), 0.45)) * (0.4 + 1.2 * n);
	float vicino = pow(max(dot(d, nave_lampo_dir), 0.0), 4.0);
	return c + colore_lampo * nave_lampo * (0.25 + 1.6 * vicino) * (0.35 + n);
}

// gocce ferme e gocce che colano sul vetro (x, y in metri): quanta acqua
float gocce(vec2 p, float t) {
	vec2 g = p * 26.0;
	vec2 c = floor(g);
	vec2 o = vec2(nave_hash(c), nave_hash(c + 7.7)) * 0.6 + 0.2;
	float r = 0.08 + 0.2 * nave_hash(c + 3.3);
	float viva = step(0.6, nave_hash(c + floor(t * 0.07 + nave_hash(c + 1.1) * 9.0) * 1.3));
	float acqua = smoothstep(r, r * 0.15, length(fract(g) - o)) * viva * 0.6;
	for (int k = 0; k < 2; k++) {
		float fitte = 11.0 + 8.0 * float(k);
		float x = p.x * fitte + float(k) * 0.37;
		float col = floor(x);
		float h = nave_hash(vec2(col, 3.0 + float(k)));
		float y = p.y * 2.2 + t * (0.2 + h * 0.8) + h * 17.0;
		float dx = fract(x) - 0.5 - 0.22 * sin(p.y * 11.0 + h * 20.0) - 0.08 * sin(p.y * 31.0 + h * 50.0);
		float fy = fract(y);
		float c_e = step(0.55, nave_hash(vec2(col, floor(y))));
		float testa = smoothstep(0.17, 0.03, length(vec2(dx, (fy - 0.15) * 5.0)));
		float scia = smoothstep(0.075, 0.0, abs(dx)) * smoothstep(0.15, 0.25, fy) * smoothstep(1.0, 0.25, fy) * 0.35;
		acqua = max(acqua, (testa + scia) * c_e);
	}
	return acqua;
}

// un visino disegnato col dito: cerchio, due occhi, la bocca. Torna 1 dove il dito ha pulito.
float dito(vec2 q, float k) {
	float a = atan(q.x, -q.y) / TAU + 0.5;                       // 0..1, dal basso
	float g = smoothstep(0.085, 0.05, abs(length(q) - 0.62)) * step(a, clamp(k * 2.0, 0.0, 1.0));
	float o1 = smoothstep(0.1, 0.06, length(q - vec2(-0.22, 0.16))) * step(0.55, k);
	float o2 = smoothstep(0.1, 0.06, length(q - vec2(0.22, 0.16))) * step(0.65, k);
	vec2 b = q - vec2(0.0, 0.02);
	float ang = atan(b.x, -b.y);
	float m = smoothstep(0.075, 0.045, abs(length(b) - 0.34)) * step(abs(ang), 1.05) * step((ang + 1.05) / 2.1, clamp((k - 0.7) / 0.3, 0.0, 1.0));
	return clamp(max(max(g, m), max(o1, o2)), 0.0, 1.0);
}

void fragment() {
	float t = nave_moto.w;
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(v_w - cam);
	// l'acqua sul vetro piega il raggio
	vec2 pv = vec2(v_w.z, v_w.y);
	float g0 = gocce(pv, t) * nave_acqua.x;
	float e = 0.004;
	vec2 gn = vec2(gocce(pv + vec2(e, 0.0), t) - g0, gocce(pv + vec2(0.0, e), t) - g0) * nave_acqua.x;
	rd = normalize(rd + vec3(0.0, gn.y, gn.x) * 0.45);

	vec3 col;
	bool e_cieco = v_w.x > cieco.x && v_w.z < cieco.y;
	float su = e_cieco ? 1.0 : sul_mare(v_w, t);          // l'acqua contro il vetro: sotto zero siamo sott'acqua
	float bava = 0.0;
	if (e_cieco) {
		col = buio * 0.25;
	} else if (su > 0.0) {
		// il raggio verso il mare: passi sempre piu' lunghi, poi si stringe
		float d = 0.0;
		float passo = 0.5;
		float prima = su;
		float dp = 0.0;
		bool preso = false;
		for (int i = 0; i < 14; i++) {
			if (!preso) {
				dp = d;
				d += passo;
				passo *= 1.45;
				float f = sul_mare(v_w + rd * d, t);
				if (f < 0.0) {
					d = mix(dp, d, prima / max(prima - f, 1e-4));
					preso = true;
				}
				prima = f;
			}
		}
		vec3 c_cielo = cielo(rd, t);
		if (preso) {
			vec3 p = v_w + rd * d;
			float h0 = onde(p.xz, t);
			float s = 0.25 + d * 0.02;
			vec2 gr = vec2(onde(p.xz + vec2(s, 0.0), t) - h0, onde(p.xz + vec2(0.0, s), t) - h0) / s;
			vec3 n = normalize(vec3(-gr.x, 1.0, -gr.y));
			float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, -rd), 0.0, 1.0), 5.0);
			vec3 rf = reflect(rd, n);
			rf.y = abs(rf.y);
			col = buio + cielo(rf, t) * fr * 0.32;
			// la schiuma sulle creste e nelle strisce del vento
			float cresta = smoothstep(0.35, 0.95, h0 / max(altezza_onde * (0.25 + 0.75 * nave_giu.w), 0.05));
			float grana = nave_fbm3(p.xz * vec2(1.6, 3.4) + t * 0.4);
			float sch = smoothstep(0.42, 0.75, grana) * cresta + smoothstep(0.7, 0.9, nave_fbm3(p.xz * vec2(0.5, 4.0) - t * 0.3)) * 0.25;
			col += vec3(0.2, 0.24, 0.27) * sch * (0.55 + 5.0 * nave_lampo);
			col = mix(col, c_cielo * 0.55, 1.0 - exp(-d * 0.006));
		} else {
			col = c_cielo;
		}
		// il pelo dell'acqua che sbatte sul vetro
		bava = smoothstep(0.05, 0.0, su);
	} else {
		// sott'acqua: verde nero, schiuma e bolle che salgono in fretta
		float prof = -su;
		vec2 b = pv * vec2(9.0, 5.0) + vec2(sin(t * 2.0) * 0.4, -t * 3.2);
		float schiuma = smoothstep(0.5, 0.85, nave_fbm3(b) * (1.0 + 0.5 * exp(-prof * 4.0)));
		float bolle = smoothstep(0.86, 0.95, nave_rumore(pv * 60.0 + vec2(0.0, -t * 14.0)));
		col = sotto * (0.35 + 0.65 * exp(-prof * 1.6));
		col += vec3(0.1, 0.17, 0.17) * schiuma * exp(-prof * 1.5) + vec3(0.14, 0.2, 0.2) * bolle * 0.5;
		col += colore_lampo * nave_lampo * vec3(0.12, 0.3, 0.3) * exp(-prof);
		bava = smoothstep(0.045, 0.0, prof);
	}
	col += vec3(0.26, 0.31, 0.33) * bava * (0.5 + 0.5 * nave_rumore(pv * 40.0 + t)) * (0.5 + 3.0 * nave_lampo);
	col += (orizzonte * 0.6 + colore_lampo * nave_lampo * 0.5) * g0 * 0.35;

	// la condensa: piu' fitta in basso e sul bordo, colate, e il dito
	float c = condensa * (0.55 + 0.45 * nave_fbm3(pv * 7.0)) * (0.75 + 0.5 * smoothstep(0.3, 1.0, r) - 0.25 * q.y);
	float colata = smoothstep(0.55, 0.9, nave_rumore(vec2(pv.x * 45.0, pv.y * 1.3 + 4.0)));
	c *= 1.0 - 0.6 * colata * smoothstep(0.6, -0.2, q.y);
	float segno = 0.0;
	bool col_dito = distance(v_w, disegno_dove) < 0.45;
	if (pulito > 0.0 && distance(v_w, pulito_c) < 0.45) {
		vec2 pu = vec2(v_w.z - pulito_c.z, pulito_c.y - v_w.y) / 0.8 + 0.5;
		c *= 1.0 - 0.95 * smoothstep(1.0 - pulito, 1.05 - pulito * 0.7, texture(pulito_tex, pu).r);
	}
	if (col_dito) {
		// (dal mondo, non dalle UV: ogni oblo' ha le sue, girate a modo loro; un filo tremato, l'ha fatto un dito)
		vec2 qd = vec2(v_w.z - disegno_dove.z, v_w.y - disegno_dove.y) / 0.3;
		qd += 0.17 * (vec2(nave_rumore(qd * 2.3 + 3.0), nave_rumore(qd * 2.3 + 9.0)) - 0.5);
		segno = dito(qd, disegno);
		c = max(c, 0.8 * smoothstep(0.0, 0.12, disegno));
		c *= 1.0 - 0.95 * segno;
	}
	c = clamp(c, 0.0, 0.95);
	vec3 media = e_cieco ? buio * 0.5 : mix(orizzonte * 0.5, sotto * 0.5, step(su, 0.0)) + colore_lampo * nave_lampo * 0.35;
	col = mix(col, media * (0.55 + 0.6 * (col_dito ? smoothstep(0.0, 0.12, disegno) : 0.0)), c);
	col *= 1.0 - 0.72 * segno;          // dove il dito ha pulito si vede il buio di fuori
	col *= mix(1.0, 0.3, smoothstep(0.75, 1.0, r));
	ALBEDO = mix(vec3(0.004), vec3(0.32, 0.36, 0.37), c * 0.55);
	ROUGHNESS = mix(0.05, 0.65, c);
	SPECULAR = 0.5;
	EMISSION = col * luce;
}
