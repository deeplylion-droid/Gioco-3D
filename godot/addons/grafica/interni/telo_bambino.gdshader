shader_type spatial;
render_mode cull_disabled;
// Un asciugamano col cappuccio, seduto (sei_sulla_panca.gd). gira: il cappuccio ruota da solo, la spugna si torce sotto; cade:
// il telo si affloscia, perché dentro non c'è nessuno. Colore dei vertici: R la riga azzurra, G umido, B solco.
// UV2: x il nero dentro il cappuccio, y quanto il punto segue la testa.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.50, 0.49, 0.455);
uniform vec3 riga : source_color = vec3(0.25, 0.45, 0.62);
uniform float gira = 0.0;                          // rad, attorno alla verticale
uniform float cade : hint_range(0.0, 1.0) = 0.0;
uniform float seme = 0.0;
uniform float alto = 0.64;

void vertex() {
	float a = gira * UV2.y;
	float c = cos(a);
	float s = sin(a);
	mat2 r = mat2(vec2(c, -s), vec2(s, c));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	// la caduta: prima cede il cappuccio, poi il resto si siede su se stesso
	float h = clamp(VERTEX.y / alto, 0.0, 1.0);
	float t = clamp(cade * 1.25 - (1.0 - h) * 0.25, 0.0, 1.0);
	float giu = t * t;
	float onda = sin(VERTEX.x * 33.0 + seme) * sin(VERTEX.z * 29.0 + seme * 2.3);
	vec3 fine = vec3(VERTEX.x * (0.80 + 0.35 * (1.0 - h)) + 0.020 * sin(VERTEX.y * 40.0 + seme), 0.012 + 0.055 * h + 0.022 * (onda + 1.0),
			VERTEX.z * (0.85 + 0.15 * (1.0 - h)) + 0.020 * cos(VERTEX.y * 34.0 + seme));
	VERTEX = mix(VERTEX, fine, giu);
	NORMAL = normalize(mix(NORMAL, vec3(0.35 * cos(VERTEX.x * 33.0 + seme), 1.0, 0.35 * cos(VERTEX.z * 29.0 + seme * 2.3)), giu * 0.8));
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float a = vrum(UV * 165.0) * 0.6 + rum2(UV * 2.3) * 0.4;
	float b = vrum(UV * 480.0 + 3.7);
	float vicino = 1.0 - smoothstep(1.5, 5.0, length(VERTEX));
	float buio = UV2.x * (1.0 - smoothstep(0.55, 0.95, cade));
	vec3 alb = colore * mix(0.86, 1.04, rum2(UV * 1.3 + seme)) * mix(1.0, mix(0.88, 1.03, b), vicino);
	alb = mix(alb, riga * mix(0.8, 1.1, b), smoothstep(0.35, 0.65, COLOR.r));
	float um = smoothstep(0.25, 0.75, COLOR.g + (a - 0.5) * 0.16);
	alb *= mix(1.0, 0.68, um) * (1.0 - 0.72 * COLOR.b);
	NORMAL = rilievo(NORMAL, VERTEX, (a * 0.0016 + b * 0.0010) * vicino);
	AO = 1.0 - 0.8 * COLOR.b;
	AO_LIGHT_AFFECT = 0.5;
	ALBEDO = alb * (1.0 - 0.985 * buio);
	ROUGHNESS = mix(1.0, 0.62, um);
	SPECULAR = 0.2 * (1.0 - buio);
	RIM = 0.16 * (1.0 - um) * (1.0 - buio);
	RIM_TINT = 0.6;
}
