// La cupola della sala è la campana di lei: la luce rosa che respira nei trentadue costoloni e, una volta sola, l'iride.
// Tutto dalla posizione nel mondo (centro in pianta 0, -5; raggio 13), senza UV. I numeri li muove scripts/game/campana.gd.
uniform vec3 rosa : source_color = vec3(1.0, 0.20, 0.58);
uniform vec3 cuore : source_color = vec3(1.0, 0.60, 0.80);
uniform vec2 centro = vec2(0.0, -5.0);
uniform float raggio = 13.0;
uniform float apre = 0.0;        // quanto è scesa la luce: 0 all'oculo, 1 al bordo
uniform float forza = 0.0;       // quanto è accesa (0 spenta: la cupola di sempre)
uniform float fronte = 0.0;      // dov'è l'onda che scende (0 oculo, 1 bordo)
uniform float scorre = 0.0;      // l'acqua che corre nelle canaline (s)
uniform vec2 verso_lei = vec2(1.0, 0.0);  // da che parte è lei, in pianta (unitario)
uniform float attenta = 0.0;     // 1: sta per uscire, si accendono solo i costoloni dalla sua parte
uniform float iride = 0.0;       // 1: la cupola è un occhio
uniform vec2 pupilla = vec2(0.0);    // dove guarda (m dal centro)
uniform float pupilla_r = 3.0;       // m
uniform vec2 asse = vec2(1.0, 0.0);  // in pianta, dal centro verso chi guarda: le palpebre si chiudono lungo l'asse
uniform float palpebra = -1.0;       // -1 aperta, 0,8 una mezzaluna, 1 chiusa

const float COSTOLONI = 32.0;

float cm_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cm_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cm_h(i), cm_h(i + vec2(1.0, 0.0)), f.x), mix(cm_h(i + vec2(0.0, 1.0)), cm_h(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Rumore attorno al centro, senza la cucitura a mezzogiro.
float cm_giro(float az, float n, float y) {
	return mix(cm_n(vec2((az / TAU + 0.5) * n, y)), cm_n(vec2((az / TAU + 0.5) * n - n, y)), smoothstep(0.92, 1.0, az / TAU + 0.5));
}

struct Campana {
	float r;        // 0 oculo, 1 bordo
	float costola;  // 1 sul costolone
	float lastra;   // 0 sul costolone, 1 a metà lastra
	float luce;     // quanta luce, qui
	float onda;     // l'onda che scende
	float occhio;   // quanta iride, qui
	float buio;     // pupilla e palpebre
	float dentro;   // 0 sull'orlo della pupilla, 1 al bordo dell'iride
};

Campana campana(vec3 wp) {
	Campana c;
	vec2 q = wp.xz - centro;
	float m = length(q);
	c.r = clamp(m / raggio, 0.0, 1.0);
	float az = atan(q.y, q.x);
	float k = az * COSTOLONI / TAU;
	float d = abs(fract(k + 0.5) - 0.5);
	c.lastra = d * 2.0;
	c.costola = 1.0 - smoothstep(0.05, 0.17, d / COSTOLONI * TAU * m);
	float quale = floor(k + 0.5);
	quale -= COSTOLONI * step(COSTOLONI * 0.5, quale);
	// ogni costolone ha la sua fretta: la luce scende a dita, non a cerchio
	float fretta = (cm_h(vec2(quale, 3.7)) - 0.5) * 0.16;
	float dentro = 1.0 - smoothstep(-0.10, 0.02, c.r - apre * 1.18 - fretta * apre);
	c.onda = exp(-(((c.r - fronte - fretta) * 4.5) * ((c.r - fronte - fretta) * 4.5)));
	// l'acqua nella canalina: grumi di luce che scendono, il ferro sporco in mezzo
	float acqua = 0.35 + 0.65 * smoothstep(0.25, 0.8, cm_n(vec2(c.r * 22.0 - scorre * (1.3 + fretta * 4.0), quale * 7.3)));
	float sporco = 0.55 + 0.45 * cm_n(q * 1.9);
	float dalla_sua = pow(max(dot(q / max(m, 0.01), verso_lei), 0.0), 9.0);
	c.luce = forza * dentro * mix(1.0, 0.12 + 2.4 * dalla_sua, attenta) * (0.34 + 1.1 * c.onda) * acqua * sporco
			* (1.0 - smoothstep(0.955, 0.99, c.r));   // l'anello di base resta ferro: la luce ci finisce contro

	// l'iride: le palpebre sono la curva fra due archi, chiudono lungo l'asse di chi guarda e lasciano per ultima la mezzaluna
	vec2 lato = vec2(-asse.y, asse.x);
	float a = dot(q, asse);
	float b = dot(q, lato);
	float arco = sqrt(max(raggio * raggio - b * b, 0.0));
	float palp = arco * -palpebra;                 // sopra questa riga è palpebra
	float aperta = 1.0 - smoothstep(-0.35, 0.10, a - palp);
	vec2 v = q - pupilla;
	float dp = length(v);
	float azp = atan(v.y, v.x);
	c.dentro = clamp((dp - pupilla_r) / max(raggio - pupilla_r, 0.1), 0.0, 1.0);
	float mosso = 3.0 * cm_giro(azp, 9.0, c.dentro * 3.0);
	float fibre = pow(cm_giro(azp, 170.0, c.dentro * 2.4 + mosso), 1.5);
	float grosse = cm_giro(azp, 46.0, c.dentro * 1.6 + mosso);
	float cripte = smoothstep(0.24, 0.55, cm_giro(azp, 30.0, c.dentro * 5.0));
	float collare = exp(-(((c.dentro - 0.24) * 9.0) * ((c.dentro - 0.24) * 9.0)));   // l'anello frastagliato attorno alla pupilla
	// il bordo scuro dell'iride; quando resta solo la mezzaluna si accende anche lui
	float ultima = smoothstep(0.1, 0.75, palpebra);
	float orlo = mix(1.0 - 0.85 * smoothstep(0.80, 0.97, c.dentro), 1.9, ultima);
	c.occhio = iride * smoothstep(pupilla_r, pupilla_r + 0.45, dp + 0.25 * (grosse - 0.5))
			* (0.16 + 0.85 * fibre + 0.5 * grosse * grosse + 0.55 * collare) * mix(0.42, 1.0, cripte)
			* mix(1.3, 0.62, c.dentro) * orlo * aperta;
	c.buio = iride * clamp((1.0 - smoothstep(pupilla_r - 0.15, pupilla_r + 0.2, dp)) + (1.0 - aperta), 0.0, 1.0);
	return c;
}
