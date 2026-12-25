shader_type spatial;
// Mattoni di vetro con una luce dietro: da un lato (le docce) sono accesi di latte, dall'altro solo lucidi.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"
uniform vec3 luce : source_color = vec3(0.80, 0.93, 1.0);
uniform float forza = 1.0;
// dove sta la lampada dall'altra parte (nella zona): il mattone più vicino è il più chiaro
uniform vec3 lampada = vec3(9.7, 2.17, -13.4);

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	vec2 cella = floor(pz.zy * 5.0);
	float h = hash21(cella);
	// la luce rotta dalle onde del vetro: due riflessi per mattone, e il bordo scuro della malta
	float bordo = smoothstep(1.0, 0.72, max(abs(q.x), abs(q.y)));
	float lente = 0.55 + 0.45 * sin(q.x * 6.0 + h * 5.0 + (rum(q * 0.23 + h) - 0.5) * 5.0);
	float macchia = smoothstep(0.75, 0.1, length(q - vec2(0.35 - h * 0.6, 0.25)));
	float sporco = smoothstep(0.30, 0.75, rum2(pz.zy * 0.9 + 0.3)) * 0.55 + smoothstep(0.8, 0.3, pz.y) * 0.35;
	float vicino = 1.0 / (1.0 + 0.9 * dot(pz - lampada, pz - lampada) * 0.35);
	float lato = nz.x < 0.0 ? 1.0 : 0.10;      // le docce stanno a ovest
	float acceso = mix(0.25, 1.0, bordo) * (0.40 + 0.35 * lente + 0.7 * macchia) * (1.0 - sporco * 0.7) * vicino;
	EMISSION = luce * acceso * forza * lato;
	ALBEDO = mix(vec3(0.16, 0.20, 0.20), vec3(0.10, 0.10, 0.07), sporco);
	ROUGHNESS = 0.07 + sporco * 0.5;
	SPECULAR = 0.6;
}
