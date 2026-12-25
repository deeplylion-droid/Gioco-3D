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
global uniform vec4 nave_onda;      // la grande onda: x quanta acqua versano i buchi 0..1, y dov'è sopra la cupola 0..1 (-1: non c'è), z lato, w 1 se c'è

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

// I muri che piangono: rivoli in colonne che scendono lungo la verticale vera, solo sulle pareti. wp e n nel mondo,
// "quanto" di regola nave_acqua.y, "px" i metri per pixel (length(fwidth(wp))). Restituisce x quanto è bagnato (0..1), y le
// teste delle gocce che corrono (0..1). Da usare: albedo *= 1 - 0.45 * x; roughness = mix(roughness, 0.07, x).
vec2 nave_velo(vec3 wp, vec3 n, float quanto, float px) {
	float parete = smoothstep(0.55, 0.3, abs(n.y));
	if (quanto * parete < 0.01) {
		return vec2(0.0);
	}
	// l'asse del mondo più vicino, non la tangente: su una colonna la tangente gira e schiaccia i rivoli in righe fitte
	vec3 lato = abs(n.x) > abs(n.z) * 1.07 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float u = dot(wp, lato) + wp.y * dot(nave_giu.xyz, lato) / max(-nave_giu.y, 0.2);
	float acqua = 0.0;
	float teste = 0.0;
	for (int k = 0; k < 2; k++) {
		float fitte = 3.1 + 4.6 * float(k);
		float x = u * fitte + 0.9 * (nave_rumore(vec2(u * 0.9, wp.y * 0.55 + float(k) * 7.0)) - 0.5) + 0.22 * (nave_rumore(vec2(u * 2.7 + 5.0, wp.y * 2.1)) - 0.5) + float(k) * 11.3;
		float c = floor(x);
		float h = nave_hash(vec2(c, 5.0 + float(k)));
		float dx = abs(fract(x) - 0.5) / fitte;                     // metri dal centro del rivolo
		float vivo = smoothstep(1.0 - quanto, 1.15 - quanto, h);    // ne nascono sempre di più
		float largo = (0.006 + 0.03 * h * quanto) * (0.6 + 0.8 * nave_rumore(vec2(wp.y * 1.6 + h * 40.0, c)));
		float r = smoothstep(largo + 0.012 + px, largo * 0.4, dx) * vivo;
		float y = wp.y * 0.55 + nave_moto.w * (0.10 + 0.25 * h) + h * 23.0;
		float corsa = smoothstep(0.0, 0.03, fract(y)) * smoothstep(0.16, 0.03, fract(y));
		acqua = max(acqua, r);
		teste = max(teste, corsa * smoothstep(0.008, 0.002, dx) * vivo);
	}
	// una macchia larga sotto i rivoli, più in alto che in basso
	acqua = max(acqua, 0.55 * quanto * smoothstep(0.62 - 0.35 * quanto, 0.8, nave_fbm3(vec2(u * 0.7, wp.y * 0.35))));
	teste *= smoothstep(0.006, 0.002, px);                          // sotto i tre pixel niente scintille
	return vec2(acqua, teste) * parete;
}
#endif
