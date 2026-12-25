shader_type spatial;
// Le lampadine delle insegne della sala pompe (CuorePompe): una MultiMesh per insegna. INSTANCE_CUSTOM: x = posto lungo
// la fila (0..1), y = seme. Metà sono bruciate: si accendono solo nella festa (tutte = 1).
uniform float accese : hint_range(0.0, 1.0) = 0.0;
uniform float tutte : hint_range(0.0, 1.0) = 0.0;
uniform float battito = 0.0;        // in battute (cresce di 1 a ogni battito)
uniform float colpo = 0.0;          // 1 sul battito, poi cala
uniform vec3 colore : source_color = vec3(1.0, 0.60, 0.24);
uniform float energia = 1.9;

varying flat vec4 dati;

void vertex() {
	dati = INSTANCE_CUSTOM;
}

void fragment() {
	float viva = max(step(0.5, dati.y), tutte);
	// la rincorsa da giostra: due luci accese e una no, avanti di un posto a ogni mezzo battito
	float giro = fract(dati.x * 10.0 - floor(battito * 2.0) / 3.0);
	float corsa = mix(1.0, 0.22, step(giro, 0.34));
	// quelle vecchie tremano appena
	float trema = 1.0 - 0.25 * step(0.82, fract(dati.y * 7.3)) * step(0.6, fract(sin(floor(TIME * 18.0) + dati.y * 91.0) * 437.5));
	float e = accese * viva * corsa * trema * (0.75 + 0.5 * colpo);
	float orlo = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	ALBEDO = mix(vec3(0.20, 0.17, 0.13) * mix(0.3, 1.0, viva), vec3(0.03), e);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = colore * e * energia * mix(0.35, 1.0, orlo) + vec3(1.0, 0.62, 0.25) * e * energia * 0.3 * pow(orlo, 9.0);
}
