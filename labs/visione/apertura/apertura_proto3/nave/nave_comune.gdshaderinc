// La nave viva: la verticale vera (la gravita') nello spazio della nave, uguale per tutti gli shader.
// Le scrive l'autoload Nave una volta per fotogramma.
#ifndef NAVE_COMUNE_INC
#define NAVE_COMUNE_INC
global uniform vec4 nave_giu;       // xyz: il "giu'" vero (unitario) nello spazio della nave; w: forza della tempesta 0..1
global uniform vec4 nave_moto;      // x rollio, y beccheggio (rad), z sussulto (m), w tempo della nave (s)
global uniform vec4 nave_cielo;     // x lampo adesso (0..1+), y azimut del lampo (rad), z pioggia 0..1, w bagnato 0..1
global uniform vec4 nave_richiamo;  // xyz dove tira lei, w quanto (0..1)

float nave_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float nave_rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(nave_hash(i), nave_hash(i + vec2(1.0, 0.0)), f.x),
			mix(nave_hash(i + vec2(0.0, 1.0)), nave_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float nave_fbm3(vec2 p) {
	return 0.55 * nave_rumore(p) + 0.3 * nave_rumore(p * 2.07 + 13.1) + 0.15 * nave_rumore(p * 4.3 + 7.7);
}

// Il pelo di un'acqua dentro la nave: resta orizzontale davvero, quindi nella stanza pende. Quanto sale (m) nel punto xz
// rispetto al centro della sua vasca.
float nave_pendenza_acqua(vec2 da_centro) {
	return dot(da_centro, nave_giu.xz) / max(-nave_giu.y, 0.2);
}

// Un oggetto appeso: quanto si sposta il punto a "l" metri sotto l'attacco (m, orizzontale), con il guadagno "k".
vec3 nave_appeso(float l, float k) {
	return vec3(nave_giu.x, 0.0, nave_giu.z) * l * k;
}
#endif
