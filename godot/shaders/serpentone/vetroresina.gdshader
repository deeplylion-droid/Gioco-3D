// La pelle dei tubi del Serpentone: vetroresina bagnata e traslucida. UV.x = angolo/giro (0 = fondo), UV.y = metri.
// Lei (lei_*) accende le pareti davanti a sé, gira le curve prima di arrivare e gonfia il tubo dove passa.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 colore_a : source_color = vec3(0.80, 0.78, 0.68);
uniform vec3 colore_b : source_color = vec3(0.10, 0.52, 0.55);
uniform float uguali = 0.0;              // 1 = anelli di un colore solo («riduci i lampi»)
uniform float anello = 2.4;              // m fra due giunti
uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55);
uniform float lei_s = -1000.0;           // dove sta lei lungo il tubo (m)
uniform float lei_forza = 0.0;
uniform float rosa_avanti = 2.4;         // quanto corre la sua luce sulle pareti davanti a lei (m)
uniform float gonfia = 0.09;             // il tubo che si gonfia dove passa lei (m)
uniform float lampo = 0.0;
uniform float fine_s = 100000.0;         // la bocca in fondo al tubo, dove lei aspetta (m)
uniform float fine_forza = 0.0;
uniform float corsa_acqua = 0.0;         // i metri fatti dall'acqua (avanti e, nel risucchio, indietro)
uniform float acqua = 1.0;               // 0 = tubo asciutto
uniform float fuori = 1.0;               // le lampade dello scafo viste attraverso la plastica
uniform float fuori_ogni = 13.0;
uniform vec3 fuori_a : source_color = vec3(1.0, 0.45, 0.16);
uniform vec3 fuori_b : source_color = vec3(1.0, 0.06, 0.03);
uniform float fianco_forza = 0.0;
uniform float lei_verso = 1.0;           // -1: lei e' davanti e guarda te
uniform sampler2D grana_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// un altro tubo che entra in questo (la botola): quello che sta dentro di lui non c'e'; l'orlo e' d'acciaio col led verde
uniform int buco_n = 0;
uniform vec3 buco[12];
uniform float buco_r = 0.0;
uniform float buco_apre = 0.0;           // quanto si allarga il buco verso la fine (l'imbuto)
uniform float buco_led = 0.0;
uniform float rotto_s = 100000.0;       // dove il tubo e' spezzato (il moncone)
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap_anisotropic;

varying float vs;
varying float va;
varying vec3 pw;

// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	vs = UV.y;
	va = UV.x * TAU;
	float d = vs - lei_s;
	VERTEX += NORMAL * gonfia * min(lei_forza, 1.3) * (exp(-d * d / 0.9) + 0.25 * exp(-d * d / 14.0) * sin(d * 3.1 - adesso() * 9.0));
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float linea(float x, float largo) { return 1.0 - smoothstep(largo * 0.5, largo, abs(x)); }
void fragment() {
	float orlo = 0.0;
	if (vs > rotto_s - 0.55 * texture(rumore, vec2(UV.x * 2.0, 0.37)).r - 0.18 * texture(rumore, vec2(UV.x * 9.0, 0.71)).r) { discard; }
	if (buco_n > 1 && buco_r > 0.01) {
		float dm = 1e6;
		for (int i = 0; i < buco_n - 1; i++) {
			vec3 ab = buco[i + 1] - buco[i];
			float tt = clamp(dot(pw - buco[i], ab) / dot(ab, ab), 0.0, 1.0);
			dm = min(dm, length(pw - buco[i] - ab * tt) - buco_apre * tt);
		}
		if (dm < buco_r) { discard; }
		orlo = 1.0 - smoothstep(0.03, 0.04, dm - buco_r);
	}
	float k = floor(vs / anello);
	float u = fract(vs / anello);
	vec3 base = mod(k, 2.0) < 1.0 ? colore_a : colore_b;
	base = mix(base, mix(colore_a, colore_b, 0.5), uguali);
	// graffi lunghi di vent'anni di scivolate, calcare e muffa sotto la linea dell'acqua
	float graffi = texture(rumore, vec2(UV.x * 6.0, vs * 0.16)).r;
	float macchie = texture(rumore, vec2(UV.x * 1.0 + 0.3, vs * 0.19)).r;
	base *= mix(0.72, 1.08, graffi) * mix(0.74, 1.04, smoothstep(0.25, 0.7, macchie));
	// i graffi fini, righe chiare lunghe una spanna, e la grana della vetroresina: da vicino si vede che e' vera
	float fini = texture(rumore, vec2(UV.x * 31.0, vs * 0.55)).r;
	float grana = texture(rumore, vec2(UV.x * 14.0, vs * 2.9)).r;
	float riga_g = smoothstep(0.70, 0.78, fini) * smoothstep(0.35, 0.6, grana);
	base *= mix(0.82, 1.14, grana);
	base = mix(base, base * 1.5 + 0.05, riga_g * 0.55);
	float fondo = cos(va);                                  // 1 sul fondo, -1 in cima
	float riga = smoothstep(0.62, 0.70, fondo) * (1.0 - smoothstep(0.74, 0.86, fondo));
	base = mix(base, vec3(0.42, 0.44, 0.36), riga * 0.35 * macchie);
	// i giunti: fuga scura, labbro in rilievo, bulloni con la loro colata di ruggine
	float g = min(u, 1.0 - u) * anello;
	float fuga = 1.0 - smoothstep(0.010, 0.026, g);
	float labbro = smoothstep(0.02, 0.05, g) * (1.0 - smoothstep(0.05, 0.11, g));
	float bull = fract(UV.x * 14.0) - 0.5;
	float bulloni = 1.0 - smoothstep(0.018, 0.028, length(vec2(bull * 0.35, g - 0.075)));
	float ruggine = smoothstep(0.45, 0.75, macchie) * exp(-g * 5.0) * smoothstep(0.35, 0.0, abs(bull)) * (1.0 - smoothstep(0.3, 0.7, fondo));
	base = mix(base, vec3(0.20, 0.075, 0.03), ruggine * 0.8);
	// il velo d'acqua: due rumori stirati che corrono piu' svelti di te
	float f1 = texture(rumore, vec2(UV.x * 5.0, (vs - corsa_acqua) * 0.075)).r;
	float f2 = texture(rumore, vec2(UV.x * 11.0 + 0.4, (vs - corsa_acqua * 1.22) * 0.13)).r;
	float letto = smoothstep(mix(0.92, 0.55, acqua), mix(1.0, 0.86, acqua), fondo) * step(0.02, acqua);
	// il bagnato ai lati e' a chiazze, con dei buchi: non una raggiera
	letto *= max(smoothstep(0.80, 0.90, fondo), smoothstep(0.50, 0.62, texture(rumore, vec2(UV.x * 3.0 + 0.7, (vs - corsa_acqua * 0.35) * 0.21)).r));
	float schiuma = letto * smoothstep(0.62, 0.86, f1 * 0.6 + f2 * 0.55);
	float riv = texture(rumore, vec2(UV.x * 23.0, (vs + adesso() * 1.3) * 0.02)).r;
	float gocce = acqua * smoothstep(0.66, 0.80, riv) * (1.0 - letto);
	ALBEDO = mix(base, vec3(0.80, 0.90, 0.92), schiuma * 0.75);
	ALBEDO *= 1.0 - 0.85 * fuga;
	ALBEDO = mix(ALBEDO, vec3(0.30, 0.29, 0.27), bulloni);
	METALLIC = bulloni * 0.8;
	ROUGHNESS = mix(mix(0.30, 0.5, graffi), 0.05, clamp(letto + gocce, 0.0, 1.0));
	SPECULAR = mix(0.18, 0.55, letto);
	vec3 vera = texture(grana_nrm, vec2(UV.x * 4.0, vs * 0.8)).rgb - 0.5;
	NORMAL_MAP = vec3(0.5 + (f1 - 0.5) * 0.55 * letto + (riv - 0.5) * 0.12 * gocce + vera.x * 0.9 * (1.0 - letto), 0.5 + (f2 - 0.5) * 0.4 * letto + labbro * 0.10 * sign(u - 0.5) + vera.y * 0.9 * (1.0 - letto), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	// la luce che passa la plastica: pozze regolari (il ritmo della velocita'), costole scure fuori
	float sk = (floor(vs / fuori_ogni) + 0.5) * fuori_ogni;
	float dk = vs - sk;
	float lato = mod(floor(vs / fuori_ogni), 2.0) < 1.0 ? 2.3 : -2.0;
	float pozza = exp(-dk * dk / 4.2) * pow(0.5 + 0.5 * cos(va - lato), 1.6);
	vec3 lampada = mod(floor(vs / fuori_ogni), 3.0) < 2.0 ? fuori_a : fuori_b;
	float costola = 1.0 - 0.75 * linea(abs(u - 0.5) * anello - 0.55, 0.12);
	vec3 passa = base * mix(base, vec3(1.0), 0.18) * 1.5;                         // la plastica colora due volte la luce che la attraversa
	vec3 em = passa * lampada * pozza * costola * fuori * 8.0;
	// la nave intorno non e' mai del tutto nera: un filo di luce fredda dall'alto e di ambra dai lati, che passa ovunque
	em += passa * (vec3(0.30, 0.42, 0.55) * smoothstep(0.35, -0.9, fondo) * 0.16 + fuori_a * 0.05) * costola * mix(0.5, 1.1, macchie) * fuori * (1.0 - fuga);
	// lei: la luce rosa corre sulle pareti davanti a lei
	float d = (vs - lei_s) * lei_verso;
	float r = d > 0.0 ? exp(-max(d, 1.8) / rosa_avanti) * smoothstep(-1.0, 2.5, d) : exp(d / 2.5);
	em += rosa * mix(vec3(1.0), base * 1.6, 0.45) * r * r * lei_forza * 0.30 * costola * (1.0 - fuga);
	// il lampo fuori: dall'alto, coi giunti e le costole in ombra
	em += passa * vec3(0.72, 0.82, 1.0) * lampo * (0.12 + 0.88 * pow(max(-fondo, 0.0), 1.5)) * costola * (1.0 - fuga) * mix(0.35, 1.0, macchie) * 1.5;
	// l'affiancata: una luce vera nel tubo accanto passa la plastica, e la sua ombra e' un'ombra vera
	BACKLIGHT = mix(vec3(0.55), base, 0.5) * fianco_forza * costola * (1.0 - fuga);
	// lei in fondo a braccia aperte: la sua luce entra dalla bocca e si stende sul velo d'acqua fino a te
	float df = max(fine_s - vs, 0.0);
	float striscia = exp(-(((va > PI ? va - TAU : va) / 0.42) * ((va > PI ? va - TAU : va) / 0.42))) * (0.55 + 0.45 * f1) * acqua;
	em += rosa * fine_forza * (exp(-df / 3.0) * 0.55 + exp(-df / 13.0) * (0.10 + 0.65 * striscia)) * costola * (1.0 - fuga);
	EMISSION = em * (1.0 - bulloni) * (1.0 - orlo) + vec3(0.20, 1.0, 0.38) * orlo * buco_led;
	ALBEDO = mix(ALBEDO, vec3(0.35), orlo);
	METALLIC = max(METALLIC, orlo * 0.8);
}
