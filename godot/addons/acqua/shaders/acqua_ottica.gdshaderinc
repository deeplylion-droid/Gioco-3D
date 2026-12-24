// L'ottica comune di tutte le acque del gioco: le onde vive, la quiete, gli anelli, la nave che pende, la luce di lei.
// La includono le superfici d'acqua (vasche, corrente, vetro) e chi riceve la loro luce (muri, fondi).
// I due globali di lei li scrive solo LinguaAcqua (addons/acqua/scripts/lingua_acqua.gd).
#ifndef ACQUA_OTTICA_INC
#define ACQUA_OTTICA_INC

#include "res://addons/acqua/shaders/water_common.gdshaderinc"
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"

// Le 48 onde che disegnano le caustiche (R, G pendenza, B altezza, A cresta): l'onda che vedi disegna la luce che vedi.
global uniform sampler3D water_onde_tex;
// Lei (una sola in tutto il gioco): x, z nel mondo, raggio della chiazza ferma (m), presenza 0..1.
global uniform vec4 water_lei;
// Arrivo -1..1 (sopra zero gli anelli si chiudono su di lei, sotto si aprono), fiato trattenuto 0..1 (tutto lo
// specchio), quota del suo pelo (m), fase degli anelli (rad).
global uniform vec4 water_lei_stato;

// 1 se quest'acqua (col pelo a questa quota) è la sua: la vasca al piano di sotto non risponde.
float acqua_sua(float quota) {
	return 1.0 - smoothstep(0.5, 0.7, abs(quota - water_lei_stato.z));
}

// Pendenza (dh/dx, dh/dz), altezza (m) e cresta 0..1: due copie ruotate della stessa superficie, che non si ripete a
// occhio. `scala`: metri per ripetizione, la stessa delle caustiche.
vec4 acqua_onda_una(vec2 p, float t, float scala, float lod) {
	vec4 o = textureLod(water_onde_tex, vec3(p, t), lod);
	return vec4((o.rg * 2.0 - 1.0) * 0.5, (o.b * 2.0 - 1.0) * 0.012 * scala, o.a);
}

vec4 acqua_onde(vec2 xz, float scala, float lod) {
	float t = water_time * 0.22;
	vec4 a = acqua_onda_una(xz / scala, t, scala, lod);
	mat2 m = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	vec4 b = acqua_onda_una(m * (xz / (scala * 2.7)) + vec2(0.31, 0.77), t * 0.61 + 0.5, scala * 2.7, lod);
	b.xy = b.xy * m;    // la pendenza torna nel mondo (m è ortogonale)
	return vec4(a.xy + b.xy, a.z + b.z, max(a.w, b.w * 0.6));
}

// Quanto l'acqua è ferma in un punto (1 = specchio): la chiazza intorno a lei, o tutta mentre trattiene il fiato.
float acqua_quiete(vec2 xz, float quota) {
	float d = length(xz - water_lei.xy);
	float chiazza = water_lei.w * (1.0 - smoothstep(water_lei.z * 0.45, water_lei.z, d));
	// il fiato è di tutto lo specchio, ma non delle vasche dall'altra parte della sala
	float fiato = water_lei_stato.y * (1.0 - smoothstep(10.0, 14.0, d));
	return clamp(max(chiazza, fiato), 0.0, 1.0) * acqua_sua(quota);
}

// Gli anelli che si chiudono (o si aprono) e la gobba: altezza (m) e pendenza verso l'esterno a `r` metri da lei.
vec2 acqua_anelli(float r, float quota) {
	float k = 9.0;
	float ar = water_lei_stato.x;
	float f = r * k + water_lei_stato.w;   // la fase cresce: corrono verso il centro; cala: si aprono
	float lontano = ar >= 0.0 ? 0.55 : 0.28;
	float e = abs(ar) * (1.0 - water_lei_stato.y) * exp(-r * lontano) * smoothstep(0.05, 0.4, r) * acqua_sua(quota);
	float alti = ar >= 0.0 ? 0.026 : 0.05;
	float g = 0.05 * max(ar, 0.0) * exp(-r * r / 0.22) * acqua_sua(quota);
	return vec2(sin(f) * alti * e + g, cos(f) * k * alti * e - g * 2.0 * r / 0.22);
}

// La luce immersa che sta in quella direzione: la distanza (-1 se non ce n'è) e 1 se è quella di lei.
vec2 acqua_luce_immersa(vec3 wp, vec3 verso_luce) {
	for (int i = 0; i < 4; i++) {
		if (i >= water_glow_count) {
			break;
		}
		vec3 dl = texelFetch(water_glow_tex, ivec2(i * 2, 0), 0).xyz - wp;
		float r = length(dl);
		if (r > 1e-3 && dot(dl / r, verso_luce) > 0.9993) {
			return vec2(r, texelFetch(water_glow_tex, ivec2(i * 2 + 1, 0), 0).a < 0.0 ? 1.0 : 0.0);
		}
	}
	return vec2(-1.0, 0.0);
}

// La luce di lei che esce dall'acqua: le onde la strizzano in vene sui muri e sul soffitto. `lp` la luce, `quota` il
// pelo. Quando trattiene il fiato il pelo è piatto e le vene si sciolgono in una macchia ferma.
vec3 acqua_vene_fuori(vec3 wp, vec3 lp, float quota, float scala, vec3 absorption, float turbidity) {
	float hw = max(quota - lp.y, 0.05);
	float ha = max(wp.y - quota, 0.0);
	float k = hw / (hw + 1.333 * ha);          // dove il raggio buca il pelo (Snell per angoli piccoli)
	vec2 dd = wp.xz - lp.xz;
	vec2 q = lp.xz + dd * k;
	float lungo = length(vec3(dd * k, hw));
	float esce = smoothstep(0.02, 0.35, ha / (length(dd) + 0.05));   // oltre l'angolo limite resta sotto
	float lod = clamp(1.2 - ha * 0.15, 0.0, 2.0);
	float t = water_time * 0.22;
	float c1 = water_caustics_raw(q / scala, t, lod);
	float c2 = water_caustics_raw(mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * (q / (scala * 1.37)) + vec2(0.31, 0.77),
			t * 0.83 + 0.5, lod + 0.5);
	float v = mix(0.05 + 0.95 * c1 * mix(1.0, c2, 0.6), 0.6, water_lei_stato.y);
	return exp(-(absorption + vec3(turbidity * 0.35)) * lungo) * v * esce;
}
#endif
