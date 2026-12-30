shader_type spatial;
render_mode cull_back;
// La lama d'acqua che viene avanti sotto la porta e si ritira col rollio: opaca, nera, a specchio (così prende gli SSR), con
// il filo di schiuma sul bordo. Il piano è inclinato dentro il pavimento: dove scende sotto non si vede più.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"
uniform float fronte = 1.5;      // fin dove arriva, in metri dalla paratia ovest
uniform float alto = 0.03;       // quanto è alta contro la paratia (mai più di 7 cm)
uniform float viva = 0.0;        // quanto si sta muovendo

varying float prof;

// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	float orlo = 0.35 * sin(p.z * 2.1 + adesso() * 0.35) + 0.16 * sin(p.z * 5.3 - adesso() * 0.6);
	prof = alto * (1.0 - p.x / max(fronte + orlo * smoothstep(1.0, 4.0, fronte), 0.3));
	float onda = 0.0025 * viva * sin(p.x * 5.0 - adesso() * 4.0) + 0.0012 * sin(p.x * 3.1 + p.z * 4.0 + adesso() * 1.3);
	VERTEX.y += max(prof, -0.03) + onda * smoothstep(0.0, 0.01, prof);
	pz = p;
	nz = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	if (prof < 0.0004) { discard; }
	vec2 q = pz.xz;
	float h = rum(q * 0.55 + vec2(adesso() * 0.02, 0.0)) * 0.010 + rum(q * 1.9 - vec2(adesso() * 0.045, adesso() * 0.02)) * (0.003 + 0.004 * viva);
	NORMAL = rilievo(NORMAL, VERTEX, h);
	// l'orlo: schiuma sottile e grumi, e una pellicola che lascia vedere la piastrella bagnata
	float orlo = smoothstep(0.0055, 0.0, prof);
	float bolle = smoothstep(0.55, 0.75, vrum(q * 38.0) * 0.6 + rum(q * 1.4 + adesso() * 0.01) * 0.5);
	float schiuma = orlo * (0.35 + 0.65 * bolle) * (0.35 + 0.65 * viva);
	ALBEDO = mix(vec3(0.010, 0.016, 0.017), vec3(0.42, 0.47, 0.46), schiuma * 0.8);
	ROUGHNESS = mix(0.035, 0.55, schiuma);
	METALLIC = 0.0;
	SPECULAR = 0.65;
}
