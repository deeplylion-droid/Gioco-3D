shader_type spatial;
// Lo specchio appannato in fondo agli spogliatoi: dietro la condensa è sera, è pulito, è tutto acceso. Sulla panca sei
// bambini con l'asciugamano in testa, di schiena; poi si sono girati. Tu non ci sei. (docs/visione/reparti/interni.md, 7)
// UV 0..1 sul vetro, x da sinistra a destra per chi guarda; il vetro è largo 2,46 m e alto 0,85.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"
uniform float girati : hint_range(0.0, 1.0) = 0.0;
uniform float presenti : hint_range(0.0, 1.0) = 1.0;
uniform float forza = 1.0;
// la passata della mano: centro e mezza misura (UV), quanto è ancora pulita (1 appena passata, 0 riappannata)
uniform vec4 passata = vec4(0.5, 0.5, 0.30, 0.22);
uniform float pulito : hint_range(0.0, 1.0) = 0.0;

const float ASP = 2.9;

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float sag(float d, float m) { return smoothstep(m, -m, d); }

float ovale(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }

vec3 stanza(vec2 p, float m) {
	// p: x 0..ASP, y 0..1. Muro verde acqua chiaro, armadietti, la luce calda che scende
	float alto = smoothstep(0.0, 1.0, p.y);
	vec3 c = mix(vec3(0.30, 0.17, 0.07), vec3(0.95, 0.62, 0.30), alto * alto);
	c += vec3(1.0, 0.72, 0.38) * exp(-pow(length((p - vec2(ASP * 0.32, 1.12)) * vec2(0.8, 1.6)), 2.0) * 3.0) * 1.1;
	c += vec3(1.0, 0.72, 0.38) * exp(-pow(length((p - vec2(ASP * 0.78, 1.12)) * vec2(0.8, 1.6)), 2.0) * 3.0) * 0.9;
	// gli armadietti: bande verticali, uno giallo e uno rosso
	float arm = sag(abs(p.y - 0.50) - 0.34, m);
	float n = floor(p.x / 0.165);
	float f = abs(fract(p.x / 0.165) - 0.5) * 0.165;
	vec3 tinta = vec3(0.20, 0.42, 0.34);
	if (mod(n, 7.0) == 2.0) { tinta = vec3(0.70, 0.46, 0.08); }
	if (mod(n, 9.0) == 5.0) { tinta = vec3(0.55, 0.10, 0.07); }
	tinta *= mix(0.45, 1.25, smoothstep(0.1, 0.9, p.y)) * (1.0 - 0.45 * sag(0.076 - f, m * 0.5));
	c = mix(c, tinta, arm * 0.9);
	// la panca
	c = mix(c, vec3(0.24, 0.11, 0.045), sag(abs(p.y - 0.17) - 0.028, m));
	c = mix(c, vec3(0.10, 0.05, 0.025), sag(p.y - 0.14, m) * 0.7);
	return c;
}

void fragment() {
	vec2 p = vec2(UV.x * ASP, 1.0 - UV.y);
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	// la mano: una striscia ad arco coi bordi di gocce
	vec2 e = (uv - passata.xy) / passata.zw;
	e.y += e.x * e.x * 0.35 - 0.12;
	float dita = 0.05 * sin(e.y * 26.0) * smoothstep(0.6, 1.0, abs(e.x));
	float striscia = smoothstep(1.02, 0.86, length(vec2(pow(abs(e.x), 1.6), e.y)) + dita + (rum(uv * 1.7) - 0.5) * 0.12);
	float netto = clamp(striscia * smoothstep(0.0, 0.85, pulito), 0.0, 1.0);
	float m = mix(0.105, 0.012, netto);
	vec3 c = stanza(p, m);
	// sei figure sulla panca, ognuna col suo asciugamano in testa; di schiena, poi girate
	vec3 tinte[6] = { vec3(0.16, 0.62, 0.58), vec3(0.78, 0.74, 0.66), vec3(0.66, 0.12, 0.09), vec3(0.20, 0.50, 0.20), vec3(0.42, 0.22, 0.58), vec3(0.14, 0.26, 0.62) };
	float alt[6] = { 0.02, -0.05, 0.00, 0.04, -0.02, 0.03 };
	for (int i = 0; i < 6; i++) {
		float x = ASP * (0.235 + 0.106 * float(i));
		float a = alt[i];
		float testa = ovale(p, vec2(x, 0.545 + a), vec2(0.080, 0.105));
		float spalle = ovale(p, vec2(x, 0.33 + a * 0.5), vec2(0.115, 0.185));
		float d = min(testa, spalle);
		d = min(d, max(abs(p.x - x) - 0.075, abs(p.y - (0.44 + a)) - 0.09));
		float corpo = sag(d, m) * presenti;
		vec3 t = tinte[i] * mix(0.55, 1.15, smoothstep(0.2, 0.65, p.y)) * (0.86 + 0.14 * sin((p.x - x) * 90.0 + p.y * 14.0));
		c = mix(c, t, corpo * 0.95);
		// girati: dove c'era la stoffa adesso c'è il buio del cappuccio
		float viso = sag(ovale(p, vec2(x, 0.530 + a), vec2(0.052, 0.072)), m * 0.8) * presenti;
		c = mix(c, vec3(0.018, 0.010, 0.008), viso * girati * 0.96);
	}
	// la condensa: latte caldo, gocce che hanno aperto una riga
	float righe = smoothstep(0.62, 0.72, rum(vec2(uv.x * 2.6, uv.y * 0.05 + 0.3))) * smoothstep(1.0, 0.3, uv.y);
	float velo = (1.0 - netto) * (0.62 - 0.40 * righe);
	float grana = rum(uv * vec2(9.0, 3.2)) * 0.25 + 0.85;
	c = mix(c, vec3(0.62, 0.44, 0.26) * grana * mix(0.75, 1.1, uv.y), velo);
	float bordo = smoothstep(0.0, 0.03, uv.x) * smoothstep(1.0, 0.97, uv.x) * smoothstep(0.0, 0.08, uv.y) * smoothstep(1.0, 0.92, uv.y);
	c *= mix(0.25, 1.0, bordo);
	EMISSION = c * c * forza;
	ALBEDO = vec3(0.05);
	ROUGHNESS = mix(0.55, 0.05, netto);
	SPECULAR = 0.5;
}
