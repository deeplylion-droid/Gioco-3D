shader_type spatial;
// L'occhio nel mare (squadra tunnel, lo usano anche torre e sala): la palpebra e' il nero del mare che ha delle pieghe.
// Lo muove OcchioMare (scripts/game/occhio_mare.gd). UV 0..1 sulla calotta.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
/** 0 chiuso, 1 spalancato */
uniform float apre = 0.0;
/** raggio della pupilla: 0.18 stretta (ti ha trovato), 0.42 larga */
uniform float pupilla = 0.36;
/** dove guarda, nello spazio dell'occhio (-0.3..0.3) */
uniform vec2 sguardo = vec2(0.0);
/** 1 dietro il mare (tunnel, condotte), 0 vicino (la cupola della sala) */
uniform float velo = 1.0;
/** quanto mare c'e' davvero in mezzo: 1 tutto, meno se si deve vedere da lontano */
uniform float densita = 0.55;
uniform float luce = 1.0;
/** larghezza diviso altezza della calotta */
uniform float forma = 2.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float fibre(float a, float r, float n, float seme) {
	// a in giri: il rumore si chiude su se stesso
	vec2 c = vec2(cos(a), sin(a)) * n;
	return nave_rumore(c + vec2(seme, r * 1.7)) * 0.6 + nave_rumore(c * 2.3 + vec2(r * 3.1, seme)) * 0.4;
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q.y = -q.y;
	float t = nave_moto.w;
	vec2 p = q * vec2(forma, 1.0);
	float bordo = 1.0 - pow(abs(q.x), 2.3);
	// la palpebra di sopra scende di piu', quella di sotto quasi ferma: un occhio vero
	float su = apre * 0.80 * bordo * (1.0 + 0.10 * q.x);
	float giu = apre * 0.52 * bordo;
	float linea = -0.10 * bordo;
	float y = q.y - linea;
	float da_su = su - y;
	float da_giu = y + giu;
	float px = max(fwidth(q.y), 0.0008);
	float dentro = smoothstep(-px, px * 2.0, min(da_su, da_giu)) * step(0.002, apre);
	float fuori = max(-min(da_su, da_giu), 0.0);

	// la pelle: pieghe concentriche che seguono la palpebra, vene, un nero che non e' vuoto
	float corr = nave_rumore(p * 1.9) * 0.30;
	float pieghe = nave_rumore(vec2(p.x * 1.1 + 3.0, (fuori + corr) * 19.0)) * 0.65 + nave_rumore(vec2(p.x * 3.7, (fuori + corr) * 47.0)) * 0.35;
	pieghe = pow(pieghe, 1.7);
	float cresta = smoothstep(0.0, 0.10, fuori) * exp(-fuori * 1.7);
	vec3 pelle = vec3(0.0070, 0.0100, 0.0135) * (0.25 + 1.9 * pieghe) * (0.5 + cresta);
	float vene = smoothstep(0.80, 0.98, 1.0 - abs(nave_rumore(p * 3.3 + corr * 5.0) - 0.5) * 2.0);
	pelle += vec3(0.10, 0.012, 0.035) * vene * exp(-fuori * 4.0) * (0.10 + 0.9 * apre);
	// l'orlo bagnato, rosa da dietro
	pelle += vec3(0.62, 0.11, 0.25) * apre * exp(-fuori * 30.0) * 0.55 * bordo;
	pelle += vec3(0.30, 0.045, 0.12) * apre * exp(-fuori * 6.0) * 0.22 * bordo * (0.6 + 0.8 * pieghe);

	// il bulbo
	vec2 e = p - vec2(0.0, linea * 0.6) - sguardo;
	float r = length(e);
	float a = atan(e.y, e.x);
	float lim = 0.80;
	// la sclera, scura e viva
	vec3 bulbo = vec3(0.060, 0.016, 0.026) * (0.35 + 0.9 * nave_fbm3(p * 2.3)) * smoothstep(2.1, 0.7, r);
	// (vene sottili che convergono verso l'iride, non disegnate: appena sotto la superficie)
	float ramo = nave_rumore(vec2(a * 9.0 + nave_rumore(p * 3.0) * 1.6, r * 1.6));
	float capillari = smoothstep(0.93, 1.0, 1.0 - abs(ramo - 0.5) * 2.0) * smoothstep(1.9, 0.9, r);
	bulbo += vec3(0.16, 0.006, 0.020) * capillari * 0.5;
	// l'iride: due piani di fibre, uno piu' in fondo (si sposta poco con lo sguardo)
	float rr = clamp((r - pupilla) / max(lim - pupilla, 0.01), 0.0, 1.0);
	float f1 = fibre(a, rr, 13.0, 1.0);
	float f2 = fibre(a + 0.05, rr * 0.8, 29.0, 7.0);
	float f = pow(f1 * 0.55 + f2 * 0.45, 1.6) * 2.2;
	vec3 chiaro = vec3(0.95, 0.20, 0.34);
	vec3 scuro = vec3(0.30, 0.015, 0.10);
	vec3 iride = mix(chiaro, scuro, smoothstep(0.02, 0.70, rr)) * (0.10 + 1.05 * f * f);
	// le cripte: buchi scuri fra le fibre, in fondo
	float cripte = smoothstep(0.62, 0.30, nave_rumore(vec2(cos(a), sin(a)) * 9.0 + rr * 3.0));
	iride *= 1.0 - 0.75 * cripte * smoothstep(0.15, 0.5, rr);
	iride += vec3(1.0, 0.34, 0.40) * exp(-rr * 16.0) * 0.40 * (0.35 + f1);
	float corona = smoothstep(0.03, 0.0, abs(rr - 0.27 - 0.09 * (f1 - 0.5)));
	iride += vec3(0.80, 0.16, 0.26) * corona * 0.16;
	iride *= mix(1.0, 0.12, smoothstep(0.80, 1.0, rr));
	bulbo = mix(iride, bulbo, smoothstep(lim - 0.02, lim + 0.05, r));
	float orlo = pupilla * (1.0 + 0.035 * (nave_rumore(vec2(cos(a), sin(a)) * 5.0 + 3.0) - 0.5));
	bulbo = mix(vec3(0.0012, 0.0006, 0.0014), bulbo, smoothstep(orlo - 0.012, orlo + 0.022, r));
	// l'ombra della palpebra sul bulbo, e il lucido: il pelo del mare riflesso, molto in alto
	bulbo *= 0.10 + 0.90 * smoothstep(0.0, 0.62, da_su) * smoothstep(-0.02, 0.10, da_giu);
	float lucido = smoothstep(0.30, 0.0, length((p - vec2(-0.34, 0.30)) * vec2(1.0, 2.6) + 0.05 * (nave_rumore(p * 6.0 + t * 0.4) - 0.5)));
	bulbo += vec3(0.16, 0.42, 0.46) * lucido * lucido * 0.30;

	vec3 c = mix(pelle, bulbo * luce, dentro);
	// ai margini la pelle e' il mare: nessun bordo del disco
	float sfuma = smoothstep(1.0, 0.62, length(q * vec2(1.0, 0.98)));
	if (velo > 0.5) {
		vec3 o = CAMERA_POSITION_WORLD;
		vec3 v = wp - o;
		float dist = length(v);
		vec3 d = v / dist;
		vec3 mare = mare_dentro(o, d, 95.0, 8, FRAGCOORD.xy);
		vec3 davanti = mare_dentro(o, d, dist, 5, FRAGCOORD.xy) * densita;
		// (il rosso di questa cosa passa nell'acqua: e' suo)
		vec3 resta = mare_resta(dist * densita);
		resta.r = mix(resta.r, 0.78, 0.8);
		ALBEDO = mix(mare, c * resta + davanti * (0.35 + 0.65 * (1.0 - apre)), sfuma);
	} else {
		ALBEDO = c;
	}
}
