// La Gola: vetroresina bagnata e traslucida vista da dentro. UV.x = angolo/giro (0 = fondo), UV.y = metri lungo il tubo.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 colore_a : source_color = vec3(0.85, 0.16, 0.05);
uniform vec3 colore_b : source_color = vec3(0.95, 0.52, 0.06);
uniform float anello = 2.4;              // m fra due giunti
uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55);
uniform float lei_s = -1000.0;           // dove sta lei lungo il tubo (m)
uniform float lei_forza = 1.0;
uniform float rosa_avanti = 7.0;         // quanto corre la sua luce sulle pareti davanti a lei (m)
uniform float gonfia = 0.09;             // il tubo che si gonfia dove passa lei (m)
uniform float lampo = 0.0;
uniform float fine_s = 100000.0;          // la bocca in fondo al tubo, dove lei aspetta (m)
uniform float fine_forza = 0.0;
uniform float v_acqua = 11.0;            // m/s
uniform float acqua = 1.0;               // 0 = tubo asciutto
uniform float fuori = 1.0;               // le lampade dello scafo viste attraverso la vetroresina
uniform float fuori_ogni = 13.0;         // una pozza di luce ogni tanti metri
uniform vec3 fuori_a : source_color = vec3(1.0, 0.45, 0.16);
uniform vec3 fuori_b : source_color = vec3(1.0, 0.06, 0.03);
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap_anisotropic;

varying float vs;
varying float va;

void vertex() {
	vs = UV.y;
	va = UV.x * TAU;
	float d = vs - lei_s;
	VERTEX += NORMAL * gonfia * lei_forza * (exp(-d * d / 0.9) + 0.25 * exp(-d * d / 14.0) * sin(d * 3.1 - TIME * 9.0));
}

float linea(float x, float largo) { return 1.0 - smoothstep(largo * 0.5, largo, abs(x)); }

void fragment() {
	float k = floor(vs / anello);
	float u = fract(vs / anello);
	vec3 base = mod(k, 2.0) < 1.0 ? colore_a : colore_b;
	// graffi lunghi di vent'anni di scivolate, calcare e muffa sotto la linea dell'acqua
	float graffi = texture(rumore, vec2(UV.x * 9.0, vs * 0.045)).r;
	float macchie = texture(rumore, vec2(UV.x * 1.7 + 0.3, vs * 0.11)).r;
	base *= mix(0.80, 1.06, graffi) * mix(0.55, 1.05, smoothstep(0.25, 0.7, macchie));
	float fondo = cos(va);                                  // 1 sul fondo, -1 in cima
	float riga = smoothstep(0.62, 0.70, fondo) * (1.0 - smoothstep(0.74, 0.86, fondo));
	base = mix(base, vec3(0.42, 0.44, 0.36), riga * 0.35 * macchie);
	// i giunti: fuga scura, labbro in rilievo, bulloni
	float g = min(u, 1.0 - u) * anello;
	float fuga = 1.0 - smoothstep(0.010, 0.026, g);
	float labbro = smoothstep(0.02, 0.05, g) * (1.0 - smoothstep(0.05, 0.11, g));
	float bull = fract(UV.x * 14.0) - 0.5;
	float bulloni = 1.0 - smoothstep(0.018, 0.028, length(vec2(bull * 0.35, g - 0.075)));
	// il velo d'acqua: due rumori stirati che corrono piu svelti di te
	float t = TIME * v_acqua;
	float f1 = texture(rumore, vec2(UV.x * 5.0, (vs - t * 1.15) * 0.035)).r;
	float f2 = texture(rumore, vec2(UV.x * 11.0 + 0.4, (vs - t * 1.4) * 0.06)).r;
	float letto = smoothstep(0.55, 0.86, fondo) * acqua;
	float schiuma = letto * smoothstep(0.62, 0.86, f1 * 0.6 + f2 * 0.55);
	// gocce che scappano indietro sul soffitto
	float riv = texture(rumore, vec2(UV.x * 23.0, (vs + TIME * 1.3) * 0.02)).r;
	float gocce = acqua * smoothstep(0.66, 0.80, riv) * (1.0 - letto);
	ALBEDO = mix(base, vec3(0.80, 0.90, 0.92), schiuma * 0.75);
	ALBEDO *= 1.0 - 0.85 * fuga;
	ALBEDO = mix(ALBEDO, vec3(0.30, 0.29, 0.27), bulloni);
	METALLIC = bulloni * 0.8;
	ROUGHNESS = mix(mix(0.34, 0.5, graffi), 0.05, clamp(letto + gocce, 0.0, 1.0));
	SPECULAR = 0.55;
	vec3 nn = vec3(0.5 + (f1 - 0.5) * 0.55 * letto + (riv - 0.5) * 0.35 * gocce, 0.5 + (f2 - 0.5) * 0.4 * letto + labbro * 0.10 * sign(u - 0.5), 1.0);
	NORMAL_MAP = nn;
	NORMAL_MAP_DEPTH = 1.0;
	// la luce che passa la vetroresina: pozze regolari (il ritmo della velocita), costole scure fuori
	float sk = (floor(vs / fuori_ogni) + 0.5) * fuori_ogni;
	float dk = vs - sk;
	float lato = mod(floor(vs / fuori_ogni), 2.0) < 1.0 ? 2.3 : -2.0;
	float pozza = exp(-dk * dk / 5.5) * pow(0.5 + 0.5 * cos(va - lato), 2.0);
	vec3 lampada = mod(floor(vs / fuori_ogni), 3.0) < 2.0 ? fuori_a : fuori_b;
	float costola = 1.0 - 0.75 * linea(abs(u - 0.5) * anello - 0.55, 0.12);
	vec3 passa = base * base * 1.6;                         // la vetroresina colora due volte la luce che la attraversa
	EMISSION = passa * lampada * pozza * costola * fuori * 1.5;
	// lei: la luce rosa corre sulle pareti davanti a lei e gira le curve prima di lei
	float d = vs - lei_s;
	float r = d > 0.0 ? exp(-d / rosa_avanti) : exp(d / 2.5);
	EMISSION += rosa * mix(vec3(1.0), base * 1.6, 0.35) * r * r * lei_forza * 0.30 * costola * (1.0 - fuga);
	// il lampo fuori: dall'alto, coi giunti e le costole in ombra
	EMISSION += passa * vec3(0.72, 0.82, 1.0) * lampo * (0.12 + 0.88 * pow(max(-fondo, 0.0), 1.5)) * costola * (1.0 - fuga) * mix(0.35, 1.0, macchie) * 1.5;
	// lei in fondo a braccia aperte: la sua luce entra dalla bocca e si stende sul velo d'acqua fino a te
	float df = max(fine_s - vs, 0.0);
	float striscia = exp(-pow((va > PI ? va - TAU : va) / 0.42, 2.0)) * (0.55 + 0.45 * f1) * acqua;
	EMISSION += rosa * fine_forza * (exp(-df / 3.0) * 0.55 + exp(-df / 13.0) * (0.10 + 0.65 * striscia)) * costola * (1.0 - fuga);
	EMISSION *= 1.0 - bulloni;
}
