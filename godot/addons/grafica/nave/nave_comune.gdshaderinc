// La nave viva: la verticale vera (la gravità) nello spazio della nave, uguale per tutti gli shader.
// La scrive l'autoload Nave una volta per fotogramma. Per il tempo: nave_moto.w, mai TIME (è l'orologio che si ferma
// quando il mare trattiene il fiato).
#ifndef NAVE_COMUNE_INC
#define NAVE_COMUNE_INC
global uniform vec4 nave_giu;       // xyz: il "giù" vero (unitario) nello spazio della nave; w: forza della tempesta 0..1
global uniform vec4 nave_moto;      // x rollio, y beccheggio (rad), z sussulto (m), w tempo della nave (s)
global uniform float nave_lampo;    // il lampo adesso (0..1 e oltre)
global uniform vec3 nave_lampo_dir; // verso il fulmine (unitario)
global uniform vec4 nave_acqua;     // x pioggia 0..1, y muri bagnati 0..1, z vento 0..1, w il mare trattiene il fiato 0..1
global uniform vec4 nave_richiamo;  // xyz dove tira lei, w quanto (0..1)
global uniform vec4 nave_onda;      // la grande onda: x quanto copre la nave 0..1, y secondi dal vuoto, z lato, w 1 se c'è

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

// Il pelo di un'acqua dentro la nave resta orizzontale davvero, quindi nella stanza pende: quanto sale (m) nel punto xz,
// contato dal centro della sua vasca.
float nave_pendenza_acqua(vec2 da_centro) {
	return dot(da_centro, nave_giu.xz) / max(-nave_giu.y, 0.2);
}

// Un oggetto appeso senza script (cavi, teli, alghe): quanto si sposta il punto a "l" metri sotto l'attacco, con il
// guadagno "k" (m, nel mondo).
vec3 nave_appeso(float l, float k) {
	vec2 g = nave_giu.xz * k;
	return vec3(g.x, 1.0 - sqrt(max(1.0 - dot(g, g), 0.0)), g.y) * l;
}
#endif
