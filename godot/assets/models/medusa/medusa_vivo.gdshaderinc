// Il corpo vivo di lei: quello che pelle, occhio, campana, tentacoli, capelli e bocca hanno in comune.
// CUSTOM0 = posizione di riposo (x, y, z), così le trame 3D restano attaccate alla pelle mentre si muove; w «sottile» (1 lascia passare la luce).
// CUSTOM1 = x «lungo» (0 radice, 1 punta; sulla pelle 1 = busto liscio), y occlusione. Li cuoce tools/blender/medusa_dati_cotti.py.
// Gli «instance uniform» li muove CorpoLei (scripts/creature/corpo_lei.gd): un materiale solo per tutti i corpi di lei.
uniform sampler3D trama : repeat_enable, filter_linear;   // R crepa, G vene, B macchie, A gocce
global uniform vec3 lei_rosa;                             // il rosa di adesso (LuceDiLei)
instance uniform float fase : instance_index(0) = 0.60;                                   // del cuore, 0..1 (LuceDiLei)
instance uniform float bpm : instance_index(1) = 55.0;
instance uniform float cuore : hint_range(0.0, 2.0), instance_index(2) = 1.0;             // forza del battito (0: trattiene il fiato, o bambola)
instance uniform float crepe : hint_range(0.0, 1.0), instance_index(3) = 0.45;
instance uniform float luce : hint_range(0.0, 2.0), instance_index(4) = 0.60;             // la luce di dentro
instance uniform float capillari : hint_range(0.0, 1.0), instance_index(5) = 0.35;
instance uniform float preme : hint_range(0.0, 1.0), instance_index(6) = 0.0;             // i denti che premono da dentro
instance uniform float fame : hint_range(0.0, 1.0), instance_index(7) = 0.0;
instance uniform float bagnato : hint_range(0.0, 1.0), instance_index(8) = 0.88;
instance uniform float galleggia : hint_range(0.0, 1.0), instance_index(9) = 0.0;         // sott'acqua: i capelli si aprono
instance uniform float pupilla : hint_range(0.4, 2.2), instance_index(10) = 1.0;
instance uniform float vene : hint_range(0.0, 1.0), instance_index(11) = 0.0;
instance uniform float sorriso : hint_range(0.0, 1.0), instance_index(12) = 0.0;
instance uniform float faro : hint_range(0.0, 2.0), instance_index(13) = 0.7;             // l'anello dell'iride che si vede da lontano
instance uniform vec3 trascina : instance_index(14) = vec3(0.0);                          // i capelli che arrivano dopo (m, spazio del modello)
uniform float scurisci : hint_range(0.0, 1.0) = 0.0;
const float VELOCITA_ONDA = 3.0;                          // m/s: dalla campana all'occhio in mezzo secondo
const vec3 CUORE = vec3(0.0, 2.30, 0.0);

float colpetto(float t) { return t < 0.0 ? 0.0 : smoothstep(0.0, 0.06, t) * exp(-max(t - 0.06, 0.0) * 9.0); }

// il colpo del cuore a tanti metri dal cuore (la stessa forma di LuceDiLei.onda)
float battito(float metri) {
	float p = fract(fase - metri * bpm / (60.0 * VELOCITA_ONDA));
	return clamp(colpetto(p) + 0.6 * colpetto(p - 0.27), 0.0, 1.0) * cuore;
}

// rilievo da un'altezza in metri, senza UV (Mikkelsen)
vec3 rilievo(vec3 n, vec3 p, float h) {
	vec3 px = dFdx(p), py = dFdy(p);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}

// lo spostamento nello spazio di riposo (q) che corrisponde a uno spostamento t nello spazio della vista, sulla superficie
vec3 sposta(vec3 t, vec3 p, vec3 q) {
	vec3 px = dFdx(p), py = dFdy(p);
	float a = dot(px, px), b = dot(px, py), c = dot(py, py), d = dot(t, px), e = dot(t, py);
	float det = a * c - b * b;
	if (abs(det) < 1e-16) { return vec3(0.0); }
	return (dFdx(q) * (d * c - e * b) + dFdy(q) * (e * a - d * b)) / det;
}

// il rilievo quando la pendenza si conosce già (g: di quanto sale l'altezza per metro nello spazio di riposo): nitido a ogni
// distanza, senza i quadratini delle derivate dello schermo
vec3 rilievo_da(vec3 n, vec3 p, vec3 q, vec3 g) {
	vec3 a = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, a);
	return normalize(n - a * dot(g, sposta(a, p, q)) - b * dot(g, sposta(b, p, q)));
}

vec3 sorte(vec3 c) {
	c = fract(c * vec3(0.1031, 0.1030, 0.0973));
	c += dot(c, c.yxz + 33.33);
	return fract((c.xxy + c.yxx) * c.zyx);
}

// Una misura di gocce: sfere in celle tagliate dalla pelle, quindi tonde; il bordo è storto quanto [storto]. Si somma a quelle di prima.
//   pendenza: verso dove sale la goccia; segno: x dentro, y ombra sotto, z la lente (-1 in alto, 1 in basso)
void una_misura(vec3 r, vec3 cella, float raggio, float quante, vec3 storto, float px, inout vec3 pendenza, inout vec3 segno) {
	vec3 q = r / cella;
	vec3 k = floor(q);
	vec3 s = sorte(k + 17.0);
	float R = raggio * mix(0.60, 1.0, s.x);
	vec3 c = (k + 0.5 + (s.yzx - 0.5) * max(1.0 - 2.3 * raggio / cella, 0.0)) * cella;
	float ce = step(fract(s.x * 7.31 + s.z * 3.7), quante) * (1.0 - smoothstep(0.40, 0.85, px / R));
	vec3 d = (r - c + storto * R * 0.45) / R;
	d.y *= d.y > 0.0 ? 0.82 : 1.05;                      // la gravità: più panciuta sotto
	float l = length(d);
	float bordo = clamp(px / R, 0.04, 0.5);
	float dentro = ce * (1.0 - smoothstep(1.0 - bordo, 1.0 + bordo, l));
	float sotto = ce * (1.0 - smoothstep(0.75, 1.25, length(d + vec3(0.0, 0.38, 0.0)))) * (1.0 - dentro);
	pendenza = mix(pendenza, -d * (0.55 + 1.6 * l * l * l), dentro);
	segno = vec3(max(segno.x, dentro), max(segno.y, sotto), mix(segno.z, -d.y, dentro));
}

// Le gocce sulla pelle bagnata, di tre misure; le grandi ogni tanto scendono a scatti e lasciano la scia.
void gocce(vec3 r, float quante, vec3 storto, float px, out vec3 pendenza, out vec3 segno, out float scia) {
	pendenza = vec3(0.0);
	segno = vec3(0.0);
	una_misura(r, vec3(0.0098), 0.0029, quante * 0.85, storto, px, pendenza, segno);
	una_misura(r + 0.31, vec3(0.0215), 0.0062, quante * 0.60, storto, px, pendenza, segno);
	// quelle che scendono: colonne alte, una goccia per colonna, che sta ferma e poi parte
	vec3 cella = vec3(0.050, 0.34, 0.050);
	vec3 k = floor(vec3(r.x, 0.0, r.z) / cella);
	vec3 s = sorte(k + 71.0);
	float y = r.y / cella.y + s.y;
	vec3 s2 = sorte(vec3(k.x, floor(y), k.z) + 5.0);
	float g = fract(TIME * mix(0.020, 0.045, s2.x) + s2.y);
	float corsa = clamp(g + 0.035 * sin(g * 44.0), 0.0, 1.0);       // a scatti
	vec2 c = (k.xz + 0.5 + (s2.xz - 0.5) * 0.5) * cella.xz;
	float cy = mix(0.94, 0.06, corsa);
	float R = 0.0075 * mix(0.75, 1.0, s2.z);
	float ce = step(fract(s2.x * 5.3 + s2.y), quante * 0.60) * (1.0 - smoothstep(0.40, 0.85, px / R));
	vec3 d = vec3(r.x - c.x + 0.0016 * sin(r.y * 70.0 + s.x * 6.0), (fract(y) - cy) * cella.y, r.z - c.y) / R + storto * 0.35;
	float su = max(d.y, 0.0) * R;                                     // m sopra la goccia: lì c'è la scia
	d.y *= d.y > 0.0 ? 0.62 : 1.05;
	float l = length(d);
	float bordo = clamp(px / R, 0.04, 0.5);
	float dentro = ce * (1.0 - smoothstep(1.0 - bordo, 1.0 + bordo, l));
	pendenza = mix(pendenza, -d * (0.55 + 1.6 * l * l * l), dentro);
	segno = vec3(max(segno.x, dentro), max(segno.y, ce * (1.0 - smoothstep(0.75, 1.25, length(d + vec3(0.0, 0.38, 0.0)))) * (1.0 - dentro)), mix(segno.z, -d.y, dentro));
	float largo = length(d.xz);
	scia = ce * (1.0 - smoothstep(0.30, 0.55, largo)) * step(0.0, su) * exp(-su / 0.07) * (1.0 - segno.x);
	pendenza = mix(pendenza, vec3(-d.x, 0.0, -d.z) * 0.9, scia);
}
