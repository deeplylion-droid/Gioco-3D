// Quello che ferro, legno e carta degli interni hanno in comune (docs/visione/reparti/interni.md, intervento 1):
// il rumore nello spazio della zona, la vecchia linea del mare, i bordi in rilievo dal gradiente di un'altezza.

// (senza filtro anisotropo: sono macchie lisce, e lette così una decina di volte per pixel erano il costo più grosso del corridoio)
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
// dove sta lo zero degli interni nel mondo (dentro la sala sono spostati): la mette KitInterni
uniform vec3 origine = vec3(0.0);
// la vecchia linea dell'acqua: quota = x + y * (x della zona), un piano solo per tutte le stanze
uniform vec2 linea_mare = vec2(0.30, 0.07);

varying vec3 pz;      // punto nello spazio della zona
varying vec3 nz;      // normale nel mondo

// Il livello di mip si calcola una volta per pixel, da quanto si sposta il punto fra un pixel e l'altro (per le texture da 1024, come rumore
// e colature), e serve a tutte le letture, anche a quelle dentro un if, dove le derivate non valgono. Di fronte è quello di sempre. Di taglio
// l'impronta di un pixel è stretta e lunga, e si prende mezzo livello più nitido della metà fra i due lati (al più due e mezzo sotto quello
// lungo): col lato lungo da solo le macchie lontane si sfocano, col corto da solo brulicano. Dove comincia il taglio (un lato una volta e mezzo
// l'altro) è misurato: è il punto in cui il filtro anisotropo di prima passava a leggere due volte.
float mip(vec2 dx, vec2 dy) {
	float lungo = log2(max(length(dx), length(dy)) + 1e-6);
	float mezzo = 0.5 * log2(abs(dx.x * dy.y - dx.y * dy.x) + 1e-12);
	return max(mezzo - 0.5 * smoothstep(0.12, 0.35, lungo - mezzo), lungo - 2.5) + 10.0;
}
float ruml(vec2 p, float l) { return textureLod(rumore, p, l).r; }
// due ottave lontane fra loro, allargate a 0..1 pieno
float ruml2(vec2 p, float l) { return clamp((0.68 * ruml(p, l) + 0.32 * ruml(p * 5.3 + 0.37, l + 2.406) - 0.5) * 1.9 + 0.5, 0.0, 1.0); }

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// (per chi legge i rumori una volta sola, senza calcolare il livello)
float rum(vec2 p) { return texture(rumore, p).r; }
float rum2(vec2 p) { return clamp((0.68 * rum(p) + 0.32 * rum(p * 5.3 + 0.37) - 0.5) * 1.9 + 0.5, 0.0, 1.0); }

// rumore fine calcolato: da vicino la texture compressa mostra i suoi quadretti, questo no
float vrum(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// quanto il punto è sotto la vecchia linea: 1 sotto, 0 sopra, col bordo frastagliato
float sotto_linea(vec3 p, out float distanza) {
	distanza = p.y - (linea_mare.x + linea_mare.y * p.x);
	vec2 q = vec2(p.x - p.z, 0.3) * 0.7;
	float l = mip(dFdx(q), dFdy(q));
	// (più su di 25 cm la linea non conta più niente)
	if (distanza < 0.25) { distanza -= (ruml(q, l) - 0.5) * 0.05; }
	return 1.0 - smoothstep(-0.012, 0.012, distanza);
}

// la normale di una superficie con sopra un'altezza (metri): dal gradiente sullo schermo, senza tangenti (Mikkelsen)
vec3 rilievo(vec3 n, vec3 v, float altezza) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(altezza) * r1 + dFdy(altezza) * r2);
	float a = abs(det);
	// lontano i gradienti fra un pixel e l'altro sono rumore: il rilievo si spegne
	float vicino = 1.0 - smoothstep(5.0, 12.0, length(v));
	return normalize(a * n - g * vicino);
}

// goccioline di condensa: x altezza (0..1), y bagnato
vec2 condensa(vec2 uv, float quanta) {
	vec2 q = uv * 95.0;
	vec2 c = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = hash21(c);
	vec2 o = (vec2(hash21(c + 7.1), hash21(c + 3.7)) - 0.5) * 0.5;
	float r = 0.12 + 0.28 * h * h;
	float d = 1.0 - smoothstep(r * 0.2, r, length((f - o) * vec2(1.0, 0.82)));
	d *= step(1.0 - quanta, hash21(c + 19.3));
	return vec2(d, d);
}
