// La cupola lattea del lumino: spenta è plastica ingiallita con un filo d'acqua dentro; accesa scalda da dentro, più forte
// dove c'è l'acqua. Il colore e quanto è accesa li scrive LuminoNotte.
shader_type spatial;

uniform float acceso = 0.0;
uniform vec3 colore : source_color = vec3(1.0, 0.45, 0.75);
uniform vec3 plastica : source_color = vec3(0.62, 0.56, 0.50);
uniform float livello = 0.045;          // il pelo dell'acqua (m, dall'origine)
uniform float pende = 0.0;              // quanto pende la nave (radianti): l'acqua resta in piano
varying vec3 loc;

void vertex() {
	loc = VERTEX;
}

void fragment() {
	float pelo = livello + loc.x * tan(pende) + 0.0008 * sin(TIME * 1.7 + loc.x * 90.0);
	float sotto = 1.0 - smoothstep(-0.0012, 0.0012, loc.y - pelo);
	float riga = 1.0 - smoothstep(0.0, 0.0022, abs(loc.y - pelo));
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(plastica, plastica * mix(vec3(1.0), colore, 0.35) * 0.8, sotto);
	ROUGHNESS = 0.28;
	SPECULAR = 0.5;
	EMISSION = colore * acceso * (0.45 + 0.75 * sotto + 0.5 * riga) * (1.0 - 0.45 * bordo);
}
