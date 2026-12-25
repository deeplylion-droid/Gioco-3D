// Il corpo di Jilly: quello che pelle, occhio, campana, tentacoli, capelli e bocca hanno in comune.
// CUSTOM0 = posa di riposo (x, y, y, z): le trame 3D restano attaccate alla pelle mentre lei si muove.
// CUSTOM1 = dati cotti: x sottile (0 spesso, 1 lascia passare la luce), y lungo (0 radice, 1 punta), z petto (liscio, niente dettagli), w libero.
uniform sampler3D trama : repeat_enable, filter_linear;   // R crepa, G vene, B macchie, A gocce
uniform vec3 rosa : source_color = vec3(1.0, 0.36, 0.62);  // il suo sangue: un solo rosa per tutto il gioco
uniform float fase_battito = 0.0;                          // battiti fatti finora (la fa avanzare il codice: bpm / 60 * delta)
uniform float bpm = 42.0;
uniform float forza_battito : hint_range(0.0, 2.0) = 1.0;
uniform float tempo = 0.0;
uniform float scurisci : hint_range(0.0, 1.0) = 0.0;
const float VELOCITA_ONDA = 3.0;                           // m/s: dalla campana all'occhio in mezzo secondo

float battito(float metri) {
	float p = fract(fase_battito - metri * bpm / (60.0 * VELOCITA_ONDA));
	float a = (p - 0.10) / 0.050;
	float b = (p - 0.33) / 0.070;
	return (exp(-a * a) + 0.55 * exp(-b * b)) * forza_battito;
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
