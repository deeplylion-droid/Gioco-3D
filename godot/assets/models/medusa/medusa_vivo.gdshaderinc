// Il corpo vivo di lei: quello che pelle, occhio, campana, tentacoli, capelli e bocca hanno in comune.
// CUSTOM0 = posizione di riposo (x, y, z), così le trame 3D restano attaccate alla pelle mentre si muove; w «sottile» (1 lascia passare la luce).
// CUSTOM1 = x «lungo» (0 radice, 1 punta; sulla pelle 1 = busto liscio), y occlusione. Li cuoce tools/blender/medusa_dati_cotti.py.
// Gli «instance uniform» li muove CorpoVivo (scripts/creature/corpo_vivo.gd): un materiale solo per tutti i corpi di lei.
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
