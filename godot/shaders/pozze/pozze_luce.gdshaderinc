// La luce delle venticinque pozze («La vetrata», squadra infermeria): una sola funzione per tutti quelli che la ricevono
// (soffitto, muri, passerella, arredo, aria). Scrive i valori VetrataPozze (scripts/game/vetrata_pozze.gd).
// Coordinate della griglia: origine al centro, y 0 sul bordo delle pozze; la pozza (colonna, riga) è pozze[riga*5+colonna].
#include "res://addons/acqua/shaders/water_common.gdshaderinc"

/** rgb: colore lineare per intensità (0 = vuota); a: quanto si gonfia perché c'è lei (0..1). */
uniform vec4 pozze[25];
/** La somma pesata dei colori, per il rimbalzo del soffitto. */
uniform vec3 media = vec3(0.0);
uniform mat4 mondo_a_griglia = mat4(1.0);
/** Quanto si allargano i quadrati per metro di altezza (3,6 m: 1,34 volte). */
uniform float apertura = 0.095;
uniform float forza = 1.0;

const float POZZE_PASSO = 1.1;

/** La mano di lei sul soffitto (ManoSoffitto): gli ossi, da xy a zw, nella griglia; il raggio all'inizio e alla fine. */
uniform vec4 mano_ossi[17];
uniform vec2 mano_raggi[17];
/** Dove sta (centro e raggio) e quanto è scura: z 0 = non c'è. */
uniform vec4 mano_dove = vec4(0.0);

vec2 pozze_tremolio(vec2 q) {
	float t = water_time;
	vec2 a = vec2(textureLod(water_noise_tex, q * 0.33 + vec2(t * 0.031, t * 0.011), 0.0).r,
			textureLod(water_noise_tex, q * 0.33 + vec2(0.37, 0.61) - vec2(t * 0.017, t * 0.027), 0.0).r) - 0.5;
	vec2 b = vec2(textureLod(water_noise_tex, q * 0.9 + vec2(0.13, t * 0.06), 0.0).r,
			textureLod(water_noise_tex, q * 0.9 + vec2(t * 0.05, 0.77), 0.0).r) - 0.5;
	return a + b * 0.45;
}

vec3 pozze_vivo(vec3 c, float k) {
	return max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, k), vec3(0.0));
}

// Quanto la mano toglie luce nel punto p del soffitto (0..1): un'ombra d'acqua, coi bordi che tremano come le caustiche.
float pozze_mano(vec2 p) {
	if (mano_dove.z < 0.01 || distance(p, mano_dove.xy) > mano_dove.w) {
		return 0.0;
	}
	float t = water_time;
	p += pozze_tremolio(p * 1.4) * 0.16;
	p += (vec2(textureLod(water_noise_tex, p * 1.3 + vec2(t * 0.06, 0.2), 0.0).r,
			textureLod(water_noise_tex, p * 1.3 + vec2(0.6, t * 0.05), 0.0).r) - 0.5) * 0.07;
	float d = 9.0;
	for (int i = 0; i < 17; i++) {
		vec2 a = mano_ossi[i].xy;
		vec2 b = mano_ossi[i].zw - a;
		float k = clamp(dot(p - a, b) / max(dot(b, b), 1e-5), 0.0, 1.0);
		float e = distance(p, a + b * k) - mix(mano_raggi[i].x, mano_raggi[i].y, k);
		// (gli ossi si fondono: pelle, non salsicce)
		float h = clamp(0.5 + 0.5 * (d - e) / 0.05, 0.0, 1.0);
		d = mix(d, e, h) - 0.05 * h * (1.0 - h);
	}
	return (1.0 - smoothstep(-0.055, 0.065, d)) * mano_dove.z;
}

// I venticinque quadrati proiettati a un'altezza h, con i bordi che tremano: i colori restano separati.
vec3 pozze_proiezione(vec2 p, float h) {
	vec2 q = p / (1.0 + apertura * h);
	q += pozze_tremolio(p) * 0.34 * h / 3.6;
	// (l'orlo è fatto di onde anche piccole: vetro colato, non una scacchiera)
	q += (vec2(textureLod(water_noise_tex, p * 1.7 + vec2(water_time * 0.07, 0.0), 0.0).r,
			textureLod(water_noise_tex, p * 1.7 + vec2(0.5, water_time * 0.08), 0.0).r) - 0.5) * 0.10 * h / 3.6;
	vec2 cella = clamp(floor(q / POZZE_PASSO + 2.5), vec2(0.0), vec2(4.0));
	float sfuma = 0.02 + 0.095 * h / 3.6;
	vec3 c = vec3(0.0);
	for (int dz = -1; dz <= 1; dz++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 k = ivec2(cella) + ivec2(dx, dz);
			// (niente continue nei cicli: pianta il Vulkan software, DECISIONI)
			float c_e = (k.x < 0 || k.y < 0 || k.x > 4 || k.y > 4) ? 0.0 : 1.0;
			vec4 z = pozze[clamp(k.y, 0, 4) * 5 + clamp(k.x, 0, 4)] * c_e;
			vec2 d = abs(q - (vec2(k) - 2.0) * POZZE_PASSO) - (0.5 + 0.3 * z.a);
			float e = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
			c += z.rgb * (1.0 - smoothstep(-sfuma, sfuma, e)) * (0.72 + 0.75 * smoothstep(0.0, 0.45, -e));
		}
	}
	return h > 2.5 ? c * (1.0 - 0.96 * pozze_mano(p)) : c;
}

// La somma delle pozze con i due coseni (muri, oggetti).
vec3 pozze_somma(vec3 p, vec3 n) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 25; i++) {
		vec3 l = vec3((float(i % 5) - 2.0) * POZZE_PASSO, 0.0, (float(i / 5) - 2.0) * POZZE_PASSO) - p;
		float d2 = dot(l, l) + 0.12;
		c += pozze[i].rgb * max(-l.y, 0.0) * max(dot(n, l), 0.0) / (d2 * d2);
	}
	return c * 0.32;
}

// Il chiarore sul piano del pavimento: il bordo delle pozze vicine, attraverso le maglie.
vec3 pozze_a_filo(vec2 p) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 25; i++) {
		vec2 d = abs(p - vec2(float(i % 5) - 2.0, float(i / 5) - 2.0) * POZZE_PASSO) - 0.5;
		float e = length(max(d, vec2(0.0)));
		c += pozze[i].rgb * (exp(-e * 6.0) * 0.30 + exp(-e * 1.6) * 0.05);
	}
	return c;
}

// Sui muri: ogni fila di pozze davanti fa la sua tenda di luce, stretta in basso e larga in alto, così i colori restano
// separati (la somma di tutte e venticinque sarebbe un malva uguale dappertutto).
vec3 pozze_tende(vec3 p, vec3 n) {
	bool su_x = abs(n.x) > abs(n.z);
	float lungo = su_x ? p.z : p.x;
	float fuori = su_x ? p.x * -sign(n.x) : p.z * -sign(n.z);
	float t = water_time;
	float trema = textureLod(water_noise_tex, vec2(lungo * 0.21 + t * 0.013, p.y * 0.12 - t * 0.02), 0.0).r - 0.5;
	lungo += trema * (0.25 + 0.5 * p.y);
	float stretta = 2.6 / (1.0 + p.y * 0.55);
	vec3 c = vec3(0.0);
	for (int i = 0; i < 25; i++) {
		vec2 q = vec2(float(i % 5) - 2.0, float(i / 5) - 2.0) * POZZE_PASSO;
		float dl = lungo - (su_x ? q.y : q.x);
		float df = max(fuori - (su_x ? q.x : q.y) * -sign(su_x ? n.x : n.z), 0.0);
		c += pozze[i].rgb * exp(-dl * dl * stretta) * exp(-df * 1.5);
	}
	// nasce dal bordo della passerella, è piena fra 0,3 e 1,5 m, e si perde verso il soffitto
	float y = max(p.y, 0.0);
	c = pozze_vivo(c, 1.5);
	return c * smoothstep(-0.1, 0.7, y) * exp(-y * 0.42) * 5.5;
}

// Dentro una vasca: le piastrelle accese dalla luce che passa nell'acqua, con le caustiche.
vec3 pozze_dentro(vec3 p) {
	vec2 k = clamp(floor(p.xz / POZZE_PASSO + 2.5), vec2(0.0), vec2(4.0));
	vec4 z = pozze[int(k.y) * 5 + int(k.x)];
	vec2 d = abs(p.xz - (k - 2.0) * POZZE_PASSO);
	vec3 caus = water_caustics(p.xz + p.y * 0.3, 0.9, 1.1, 0.0);
	float centro = 1.0 - smoothstep(0.1, 0.62, length(d));
	return z.rgb * (0.35 + 0.65 * caus) * (0.55 + 0.9 * centro);
}

// La luce che arriva nel punto p (griglia) con la normale n.
vec3 pozze_luce(vec3 p, vec3 n) {
	if (p.y < -0.012 && max(abs(p.x), abs(p.z)) < 2.76) {
		return (pozze_dentro(p) * 2.6 + pozze_a_filo(p.xz) * 0.12 + media * 0.02) * forza;
	}
	if (n.y < -0.5) {
		float h = max(p.y, 0.05);
		vec3 caus = water_caustics(p.xz / (1.0 + apertura * h), 1.3, 1.6, 0.0);
		vec3 c = pozze_vivo(pozze_proiezione(p.xz, h), 1.2) * mix(vec3(0.8), caus, 0.5);
		return c * 2.5 * forza;
	}
	if (n.y > 0.5) {
		// sopra: il rimbalzo del soffitto; a filo delle pozze anche il loro bordo
		vec3 c = media * 0.05 / (1.0 + dot(p.xz, p.xz) * 0.03);
		if (p.y < 0.3) {
			// (i bordini fra le pozze restano scuri: sono il piombo della vetrata)
			c += pozze_a_filo(p.xz) * exp(-abs(p.y) * 5.0) * (max(abs(p.x), abs(p.z)) < 2.79 ? 0.28 : 2.2);
		} else {
			c += pozze_somma(p, vec3(0.0, -1.0, 0.0)) * 0.12;
		}
		return c * forza;
	}
	vec3 a = abs(n);
	float lungo = a.x > a.z ? p.z : p.x;
	vec3 caus = water_caustics(vec2(lungo, p.y * 0.28 - water_time * 0.02), 1.0, 1.5, 0.0);
	return (pozze_tende(p, n) * mix(vec3(0.7), caus, 0.45) + media * 0.012) * forza;
}

// Il riflesso della vetrata su una superficie lucida: dal pavimento bagnato si vede il soffitto, dalle piastrelle dei
// muri le pozze. d è la direzione riflessa (griglia).
vec3 pozze_riflesso(vec3 p, vec3 d) {
	if (d.y > 0.02) {
		// la prima fra il soffitto e i quattro muri (a 4 m dal centro)
		float ts = (3.6 - p.y) / d.y;
		vec2 tm = (vec2(4.0) * sign(d.xz) - p.xz) / (d.xz + sign(d.xz) * 1e-4);
		if (ts < min(tm.x, tm.y)) {
			return pozze_vivo(pozze_proiezione(p.xz + d.xz * ts, 3.6), 1.2) * 1.3 * forza;
		}
		bool x = tm.x < tm.y;
		vec3 q = p + d * min(tm.x, tm.y);
		vec3 nq = x ? vec3(-sign(d.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(d.z));
		return pozze_tende(q, nq) * 0.5 * forza;
	}
	if (d.y < -0.03 && p.y > 0.05) {
		vec2 q = p.xz - d.xz * (p.y / d.y);
		return pozze_proiezione(q, 0.6) * forza;
	}
	return vec3(0.0);
}
