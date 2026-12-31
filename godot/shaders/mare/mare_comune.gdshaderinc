// Il mare fuori dalla nave: una luce sola per tutto quello che sta oltre il vetro (cupola, scafo, gusci, ancora, occhio).
// Squadra tunnel. La luce scende dal pelo del mare in fasci, lo scafo le fa ombra, l'acqua la mangia: niente luci del motore.
//   mare_dentro(o, d, dist, passi, px)  la luce raccolta guardando da "o" verso "d" per "dist" metri
//   mare_resta(dist)                     quanto passa di quello che sta a "dist" metri
//   mare_arriva(p)                       la luce che arriva dall'alto nel punto p
//   mare_vela(col, p, o, passi, px, davanti)    il colore "col" nel punto p, visto da o attraverso il mare
// Il tempo e i lampi sono di Nave (nave_moto.w, nave_lampo).
#ifndef MARE_COMUNE_INC
#define MARE_COMUNE_INC
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"

const float MARE_PELO = 8.0;                       // la quota del pelo del mare
const vec3 MARE_VERSO = vec3(0.40, 0.90, 0.17);    // da dove scende la luce
const vec4 MARE_NAVE = vec4(0.0, 25.0, -130.0, 210.0); // centro x, mezza larghezza, z da, z a
const vec3 MARE_MANGIA = vec3(0.072, 0.031, 0.028);
// Quanto e' chiaro il mare fra un lampo e l'altro (1 fino alla 0.8.2): i vetri non devono schiarire il tunnel, che e' il posto
// piu' buio del gioco. I lampi restano pieni.
const float MARE_CALMO = 0.60;

float mare_ombra(vec3 p) {
	float su = max(-9.0 - p.y, 0.0);
	vec2 q = p.xz + MARE_VERSO.xz / MARE_VERSO.y * su;
	float mor = 1.2 + 0.10 * su;
	float dentro = smoothstep(MARE_NAVE.y + mor, MARE_NAVE.y - mor, abs(q.x - MARE_NAVE.x));
	dentro *= smoothstep(MARE_NAVE.z - mor, MARE_NAVE.z + mor, q.y) * smoothstep(MARE_NAVE.w + mor, MARE_NAVE.w - mor, q.y);
	return 1.0 - 0.965 * dentro;
}

// I fasci: pochi e larghi, il disegno del pelo del mare trascinato lungo la luce.
float mare_fasci(vec3 p) {
	vec2 q = p.xz + MARE_VERSO.xz / MARE_VERSO.y * (MARE_PELO - p.y);
	float t = nave_moto.w;
	float a = nave_rumore(q * vec2(0.13, 0.19) + vec2(t * 0.035, -t * 0.05));
	float b = nave_rumore(q * 0.38 + vec2(-t * 0.09, t * 0.07) + a * 2.0);
	float f = smoothstep(0.50, 0.90, a * 0.80 + b * 0.20);
	return 0.09 + 6.0 * f * f;
}

// "lontano" 0-1: lontano i fasci si fondono in un chiarore solo (i passi della luce li' sono piu' larghi dei fasci)
vec3 mare_arriva_a(vec3 p, float lontano) {
	float giu = max(MARE_PELO - p.y, 0.0);
	vec3 c = vec3(0.30, 0.95, 1.0) * exp(-giu * vec3(0.105, 0.033, 0.036));
	float l = min(nave_lampo, 1.6);
	float f = mix(mare_fasci(p), 0.55, lontano);
	vec3 bianco = mix(vec3(1.0), vec3(2.3, 1.05, 0.86), min(l, 1.0));
	return c * bianco * mare_ombra(p) * (f * MARE_CALMO + l * (1.1 + 1.1 * f));
}

vec3 mare_arriva(vec3 p) {
	return mare_arriva_a(p, 0.0);
}

vec3 mare_resta(float dist) {
	return exp(-dist * MARE_MANGIA);
}

vec3 mare_dentro(vec3 o, vec3 d, float dist, int passi, vec2 px) {
	const float M = 0.036;
	float tutto = 1.0 - exp(-M * dist);
	// (con pochi passi niente sgranatura: si vedeva una trama a puntini; i fasci si fondono piu' vicino)
	float dado = 0.5 + (passi >= 24 ? 0.5 : 0.0) * (fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))) - 0.5);
	float corto = min(float(passi) / 28.0, 1.0);
	vec3 somma = vec3(0.0);
	for (int i = 0; i < passi; i++) {
		float u = (float(i) + dado) / float(passi) * tutto;
		float t = -log(max(1.0 - u, 1e-5)) / M;
		// (il peso: quello che resta diviso la densita' con cui si pesca)
		somma += mare_arriva_a(o + d * t, smoothstep(24.0 * corto, 52.0 * corto, t)) * exp(-t * (MARE_MANGIA - vec3(M)));
	}
	somma *= tutto / (M * float(passi));
	float verso = max(dot(d, normalize(MARE_VERSO)), 0.0);
	float fase = 0.55 + 0.9 * verso * verso + 1.6 * pow(verso, 10.0);
	// un fondo appena blu, perche' il nero non sia un buco
	vec3 fondo = vec3(0.00035, 0.0016, 0.0026) * (0.4 + 0.6 * smoothstep(-0.7, 0.3, d.y)) * tutto;
	return somma * 0.0085 * fase + fondo;
}

// (quello che sta davanti a una cosa si accende meno del mare aperto: le sagome restano nere)
vec3 mare_vela(vec3 col, vec3 p, vec3 o, int passi, vec2 px, float davanti) {
	vec3 v = p - o;
	float dist = length(v);
	return col * mare_resta(dist) + mare_dentro(o, v / max(dist, 1e-3), dist, passi, px) * davanti;
}
#endif
