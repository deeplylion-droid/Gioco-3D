shader_type spatial;
render_mode cull_disabled;
// La carta da parati incollata sul ferro: disegno a conchiglie, teli da 62,5 cm, aloni, muffa, strappi col bordo di carta
// bianca, il rovescio delle strisce che pendono. Respira piano, come se dietro ci fosse qualcosa.
// Colore dei vertici: R strappo (0,5 = bordo), G muffa, B striscia che pende (1), A quanto respira o dondola.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform sampler2D disegno : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D goffratura : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float modulo = 0.625;
uniform float ingiallita : hint_range(0.0, 1.0) = 0.55;
uniform float respiro = 0.012;     // metri
uniform float dondolo = 0.018;
uniform vec2 spinta = vec2(0.0);   // il rollio (-1..1), dalla nave: la mette KitInterni
// le tre unghiate dello squalo: (x0, y0, x1, y1) lungo il muro nella zona, larghezza zero = spente
uniform vec4 unghia[3];
// un riquadro che non respira (x0, y0, x1, y1): dove è attaccato un disegno
uniform vec4 tesa = vec4(0.0);
uniform float unghia_larga = 0.016;

// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	float fase = p.x * 0.9 + p.z * 0.9;
	float r = sin(adesso() * 0.85 + fase) * 0.6 + sin(adesso() * 0.31 + fase * 0.4) * 0.4;
	float s = COLOR.b * (dondolo * (sin(adesso() * 1.3 + fase * 3.0) * 0.4) + 0.02 * spinta.x);
	// dove la carta si è scollata: chiazze larghe. Solo in fuori: il ferro è a 8 mm, e tirata indietro la carta ci finiva
	// dietro (il quarto canale del colore, che lo diceva punto per punto, l'esportazione di Blender non lo scrive)
	float molle = smoothstep(0.50, 0.72, textureLod(rumore, vec2(p.x - p.z, p.y) * 0.21 + 0.4, 2.0).r);
	molle *= 1.0 - step(tesa.x, p.x) * step(p.x, tesa.z) * step(tesa.y, p.y) * step(p.y, tesa.w);
	VERTEX += NORMAL * molle * respiro * (0.5 + 0.5 * r) * (1.0 - step(0.5, COLOR.b));
	VERTEX.x += s * 0.4;
	pz = p;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float graffio(vec2 q, vec4 u, float r) {
	vec2 a = u.xy;
	vec2 ab = u.zw - a;
	float l = dot(ab, ab);
	if (l < 0.0001) { return 9.0; }
	float t = clamp(dot(q - a, ab) / l, 0.0, 1.0);
	float larg = unghia_larga * (0.35 + 1.3 * sin(3.1416 * pow(t, 0.6))) * (0.7 + r * 0.7);
	return length(q - a - ab * t) / larg;
}

void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y);   // metri lungo il muro e in altezza (il glTF gira la v)
	float lq = mip(dFdx(q), dFdy(q));
	vec4 c = COLOR;
	float medio = ruml2(q * 1.9 + 0.31, lq + 0.926);
	float fine = ruml(q * 9.0, lq + 3.170);
	float grande = ruml2(q * 0.33 + 0.7, lq - 1.599);
	// --- strappo: il bordo segue la fibra
	float orlo = c.r + (medio - 0.5) * 0.10 + (fine - 0.5) * 0.10;
	float taglio = 9.0;
	for (int i = 0; i < 3; i++) { taglio = min(taglio, graffio(q, unghia[i], fine)); }
	if (c.b < 0.5) {
		orlo = max(orlo, 1.0 - 0.5 * taglio);
	}
	if (orlo > 0.5) { discard; }
	float bianco = orlo > 0.415 ? smoothstep(0.425, 0.45, orlo + (ruml(q * 31.0, lq + 4.954) - 0.5) * 0.02) : 0.0;
	// le strisce: B 1 = ripiegata in giù, si vede il rovescio; B 0,75 = pende dall'alto col disegno, e il rovescio è nel ricciolo
	bool rovescio = c.b > 0.9 || (c.b > 0.5 && !FRONT_FACING);
	// --- il disegno, telo per telo: ogni telo ha preso la luce a modo suo
	float telo = floor(q.x / modulo);
	float ft = fract(q.x / modulo);
	vec2 uv = vec2(q.x / modulo, -q.y / modulo + hash21(vec2(telo, 3.0)) * 0.02);
	vec3 alb = texture(disegno, uv).rgb;
	vec3 g = texture(goffratura, uv).rgb;
	alb *= mix(0.86, 1.05, hash21(vec2(telo, 1.0)));
	alb = mix(alb, alb * vec3(0.86, 0.72, 0.47), ingiallita * mix(0.5, 1.2, grande));
	float oro = g.g * (1.0 - smoothstep(0.45, 0.7, medio) * 0.7);
	// --- aloni: l'acqua che è salita e asciugata, un bordo scuro dopo l'altro
	float al = grande * 0.6 + medio * 0.4;
	float anello = smoothstep(0.035, 0.0, abs(al - 0.44)) + 0.6 * smoothstep(0.025, 0.0, abs(al - 0.56));
	alb = mix(alb, alb * vec3(0.60, 0.44, 0.26), clamp(anello * 0.55 + smoothstep(0.52, 0.40, al) * 0.22, 0.0, 0.8));
	float dist;
	float sotto = sotto_linea(pz, dist);
	float scolo = smoothstep(1.2, 2.25, pz.y) * smoothstep(0.35, 0.7, grande);
	vec2 sx = dFdx(q) * vec2(0.5, 0.21);
	vec2 sy = dFdy(q) * vec2(0.5, 0.21);
	if (scolo > 0.0) {
		alb *= 1.0 - 0.38 * scolo * textureLod(colature, vec2(q.x * 0.5, q.y * 0.21), mip(sx, sy)).r;
	}
	// --- muffa: colonie a puntini che si uniscono
	float mm = c.g * 0.75 + (medio - 0.5) * 0.55 + (grande - 0.5) * 0.3 + sotto * 0.22;
	// (la texture del rumore si ripete ogni 7 cm, e da vicino si vedeva la stessa colonia a griglia: a zone la si legge da
	// un'altra parte, e fra una zona e l'altra si sfuma)
	float punti = 0.0;
	if (mm > 0.42 || rovescio) {       // (sul muro pulito non si legge niente)
		float mk = (grande * 0.65 + medio * 0.35) * 11.0;
		vec2 qui = fract(sin(vec2(12.7, 47.3) * (floor(mk) + 1.0)) * 43.7);
		vec2 dopo = fract(sin(vec2(12.7, 47.3) * (floor(mk) + 2.0)) * 43.7);
		float passa = smoothstep(0.2, 0.8, fract(mk));
		float l9 = lq + 3.170;
		float l23 = lq + 4.524;
		float grossi = passa < 1.0 ? ruml(q * 9.0 + qui, l9) : 0.0;
		float piccoli = passa < 1.0 ? ruml(q.yx * 23.0 + dopo, l23) : 0.0;
		if (passa > 0.0) {
			grossi = mix(grossi, ruml(q * 9.0 + dopo, l9), passa);
			piccoli = mix(piccoli, ruml(q.yx * 23.0 + qui.yx, l23), passa);
		}
		punti = smoothstep(0.62, 0.42, grossi * 0.6 + piccoli * 0.4);
	}
	float muf = clamp(smoothstep(0.42, 0.75, mm) * (0.35 + 0.9 * punti), 0.0, 1.0);
	alb = mix(alb, vec3(0.030, 0.038, 0.028), muf * 0.88);
	alb = mix(alb, alb * vec3(0.52, 0.56, 0.44), sotto * 0.75);
	float sale = smoothstep(0.035, 0.0, abs(dist - 0.008)) * smoothstep(0.35, 0.6, medio + fine * 0.3);
	alb = mix(alb, vec3(0.70, 0.68, 0.60), sale * 0.55);
	// --- la giunta fra un telo e l'altro, coi lembi che si alzano
	float gi = min(ft, 1.0 - ft) * modulo;
	float alza = smoothstep(0.022, 0.0, gi) * smoothstep(0.35, 0.75, medio);
	alb *= 1.0 - 0.55 * smoothstep(0.0022, 0.0004, gi);
	float h = g.r * 0.0011 + alza * 0.0022 + (medio * 0.0020 + fine * 0.0006) * 0.7 + muf * punti * 0.0004;
	if (rovescio) {
		// il dietro della carta: grigio caldo, con la colla a pennellate
		float colla = ruml(vec2(q.x * 2.4 + q.y * 1.5, q.y * 3.1), lq + 1.8) * 0.6 + ruml(vec2(q.x * 1.0, q.y * 17.0), lq + 4.087) * 0.4;
		alb = mix(vec3(0.50, 0.43, 0.31), vec3(0.36, 0.29, 0.19), smoothstep(0.35, 0.65, colla)) * mix(0.8, 1.1, fine);
		alb = mix(alb, vec3(0.035, 0.040, 0.030), smoothstep(0.55, 0.8, c.g + (medio - 0.5) * 0.6) * punti * 0.8);
		h = colla * 0.0010 + fine * 0.0004;
		oro = 0.0;
	}
	alb = mix(alb, vec3(0.74, 0.70, 0.60) * mix(0.75, 1.1, fine), bianco * 0.85);
	h += bianco * 0.0012;
	NORMAL = rilievo(NORMAL, VERTEX, h);
	ALBEDO = alb;
	METALLIC = oro * 0.75 * (1.0 - bianco) * (1.0 - muf);
	ROUGHNESS = clamp(mix(0.74 - g.b * 0.12 - sotto * 0.22, 0.38, oro) + bianco * 0.2, 0.2, 1.0);
	SPECULAR = 0.35;
	BACKLIGHT = vec3(0.10, 0.075, 0.045) * c.b;
}
