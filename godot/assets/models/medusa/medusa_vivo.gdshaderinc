// Quello che si muove in lei: il battito della campana e l'occhio. I colori sono quelli dei materiali; qui ci sono solo i numeri che
// li fanno vivere, uno per corpo («instance uniform»), e li muove CorpoLei (scripts/creature/corpo_lei.gd). Coi valori di partenza è
// ferma com'era nella 0.6.1: la statua del titolo e lo spot non hanno CorpoLei.
instance uniform float fase : instance_index(0) = 0.60;                                   // del cuore, 0..1 (LuceDiLei)
instance uniform float bpm : instance_index(1) = 55.0;
instance uniform float cuore : hint_range(0.0, 2.0), instance_index(2) = 0.0;             // forza del battito (0: bambola, o trattiene il fiato)
instance uniform float luce : hint_range(0.0, 2.0), instance_index(3) = 0.60;             // la luce della campana (0,60: la sua di sempre)
instance uniform float pupilla : hint_range(0.5, 2.0), instance_index(4) = 1.0;
instance uniform float vene : hint_range(0.0, 1.0), instance_index(5) = 0.0;
instance uniform float sorriso : hint_range(0.0, 1.0), instance_index(6) = 0.0;
const float VELOCITA_ONDA = 3.0;                          // m/s: dalla vita all'orlo in un terzo di secondo
const float BATTITO_MEDIO = 0.225;                        // la media di battito() in un giro

float colpetto(float t) { return t < 0.0 ? 0.0 : smoothstep(0.0, 0.06, t) * exp(-max(t - 0.06, 0.0) * 9.0); }

// il colpo del cuore (0..1) a tanti metri dal cuore, la stessa forma di LuceDiLei.onda
float battito(float metri) {
	float p = fract(fase - metri * bpm / (60.0 * VELOCITA_ONDA));
	return clamp(colpetto(p) + 0.6 * colpetto(p - 0.27), 0.0, 1.0);
}
