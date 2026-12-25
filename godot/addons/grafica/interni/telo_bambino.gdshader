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
uniform float lembo : hint_range(0.0, 1.0) = 0.0;       // un angolo del telo pende dal bordo della panca
uniform float in_piedi : hint_range(0.0, 1.0) = 0.0;    // il cappuccio non è caduto del tutto
uniform float bordo = 0.20;                             // mezza panca, dal centro del telo

float cresta(float x) { float c = 1.0 - abs(sin(x)); return c * c * c; }

// 0 nel solco, 1 in cresta: due famiglie di pieghe larghe e storte, più le grinze
float piega(vec2 q) {
	vec2 w = q + 0.030 * vec2(sin(q.y * 23.0 + seme * 2.1), sin(q.x * 19.0 - seme * 1.4));
	float g = seme * 0.9;
	vec2 d = vec2(cos(g) * w.x + sin(g) * w.y, -sin(g) * w.x + cos(g) * w.y);
	float a = cresta(d.x * 21.0 + 1.3 * sin(d.y * 9.0) + seme);
	float b = cresta(d.y * 17.0 + 1.1 * sin(d.x * 12.0) + seme * 1.9);
	float c = cresta(dot(w, vec2(43.0, 29.0)) + 2.0 * sin(w.y * 27.0));
	return clamp(max(a, 0.85 * b) + 0.22 * c, 0.0, 1.0);
}

float mucchio(vec2 q) {
	float r = clamp(length(q / vec2(0.225, 0.165)), 0.0, 1.0);
	return 0.009 + (0.026 * (1.0 - r * r) + 0.062 * piega(q)) * smoothstep(1.05, 0.60, r);
}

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
	// a terra è un mucchietto: la quota del telo diventa la distanza dal centro (cima dentro, orlo fuori), così gli strati non
	// si attraversano, e le pieghe sono un'altezza sola
	float ang = atan(VERTEX.x, VERTEX.z);
	float fuori = pow(1.0 - h, 0.62) * (1.0 + 0.11 * sin(ang * 3.0 + seme) + 0.08 * cresta(ang * 2.5 - seme * 1.7) + 0.05 * sin(ang * 9.0 + seme));
	float da = (ang - 0.25 * sin(seme)) / 0.42;
	fuori *= 1.0 + 1.15 * lembo * exp(-da * da);      // (pow con base negativa non è definito: spariva mezzo telo)
	vec2 q = vec2(sin(ang) * 0.225, cos(ang) * 0.165) * fuori;
	vec3 fine = vec3(q.x, mucchio(q), q.y);
	vec2 e = vec2(0.006, 0.0);
	vec3 n = normalize(vec3(mucchio(q - e.xy) - mucchio(q + e.xy), 0.012, mucchio(q - e.yx) - mucchio(q + e.yx)));
	// oltre il bordo il telo scende
	float oltre = max(0.0, q.y - bordo);
	if (oltre > 0.0) {
		fine = vec3(q.x, 0.009 - oltre, bordo + 0.004 + 0.010 * piega(vec2(q.x * 1.6, 0.1)));
		n = normalize(vec3(0.5 * cos(q.x * 34.0 + seme), 0.25, 1.0));
	}
	// il cappuccio ancora un po' in piedi: piegato in avanti, col buco nero girato verso di te
	float su = in_piedi * smoothstep(0.34, 0.46, h);
	vec3 stanco = vec3(VERTEX.x * 0.86, (VERTEX.y - 0.218) * 0.60 + 0.030 - 0.12 * VERTEX.z * h, VERTEX.z * 0.90 + 0.05 * h);
	fine = mix(fine, stanco, su);
	n = normalize(mix(n, NORMAL, su));
	VERTEX = mix(VERTEX, fine, giu);
	NORMAL = normalize(mix(NORMAL, n, giu));
	COLOR.b = mix(COLOR.b, 0.62 * (1.0 - piega(q)) * (1.0 - su), giu);
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float a = vrum(UV * 165.0) * 0.6 + rum2(UV * 2.3) * 0.4;
	float b = vrum(UV * 480.0 + 3.7);
	float vicino = 1.0 - smoothstep(1.5, 5.0, length(VERTEX));
	float buio = UV2.x * (1.0 - smoothstep(0.55, 0.95, cade) * (1.0 - in_piedi));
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
