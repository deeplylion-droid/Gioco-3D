// Le quinte del labirinto dei cieli (LabirintoCieli): scatole di un MultiMesh con la misura nella scala. Le due facce grandi portano il
// cielo dipinto, che si ripete ogni 2,58 x 2,7 m e segue il muro nel mondo; i fianchi sono il legno del telaio.
shader_type spatial;
render_mode cull_back;

uniform sampler2D cielo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float larga = 2.58;
uniform float alta = 2.7;
/** La quota del mondo del piede delle quinte. */
uniform float piede = 0.0;
/** Dove comincia la griglia delle celle nel mondo: il disegno cade intero sulla cella. */
uniform vec2 inizio = vec2(0.0);
uniform vec3 legno : source_color = vec3(0.30, 0.23, 0.16);
/** Le macchie e gli strappi (il rumore degli interni). */
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;

/** 1 = il retro: tela grezza sulle assi del telaio. */
uniform float retro = 0.0;

varying vec3 mondo;
varying float fianco;
varying vec3 lungo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fianco = 1.0 - step(0.5, abs(NORMAL.z));
	lungo = normalize(MODEL_MATRIX[0].xyz) * (NORMAL.z > 0.0 ? 1.0 : -1.0);
	TANGENT = vec3(NORMAL.z > 0.0 ? 1.0 : -1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 uv = vec2(dot(mondo - vec3(inizio.x, 0.0, inizio.y), lungo) / larga, 1.0 - (mondo.y - piede) / alta);
	vec3 c = texture(cielo, uv).rgb;
	float telo = 1.0 - fianco;
	// il retro: un montante ogni 86 cm, traverse in basso, a metà e in cima, tela grezza in mezzo
	vec2 q = vec2(uv.x * larga, (1.0 - uv.y) * alta);
	float asse = max(step(abs(fract(q.x / 0.86) - 0.5), 0.045), max(step(abs(fract(q.y / 1.32) - 0.5), 0.03), step(3.68, mondo.y - piede + 1.05)));
	float vena = 0.85 + 0.15 * sin(q.x * 190.0 + 6.0 * sin(q.y * 3.0)) * sin(q.y * 23.0);
	vec3 grezza = vec3(0.36, 0.32, 0.25) * (0.9 + 0.1 * sin(q.x * 900.0) * sin(q.y * 900.0)) * (0.75 + 0.25 * c.g);
	vec3 dietro = mix(grezza, legno * 1.25 * vena, asse) / 0.82;
	c = mix(c, dietro, retro);
	// l'umido: sale dal palco, piu' alto dove i teli si giuntano, con l'orlo di marea; in mezzo, dove c'e' il sole dipinto, resta basso
	vec2 w = vec2(dot(mondo, lungo), mondo.y);
	float largo = texture(rumore, w * vec2(0.17, 0.09) + 0.31).r;
	float fine = texture(rumore, w * vec2(0.83, 0.61) + 0.07).r;
	float giunto = abs(fract(uv.x) - 0.5) * 2.0;
	float y = q.y + (fine - 0.5) * 0.30;
	float sale = 0.12 + 0.55 * largo + 0.62 * giunto * giunto;
	float umido = smoothstep(sale, sale * 0.40, y);
	float orlo = smoothstep(0.07, 0.0, abs(y - sale)) * smoothstep(0.30, 0.55, fine);
	float muffa = smoothstep(0.50, 0.72, fine) * smoothstep(sale + 0.35, sale * 0.5, y);
	// il colore se n'e' andato: tela stinta, e gocciolature dall'alto
	float grigio = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, vec3(grigio) * vec3(1.0, 0.98, 0.92), 0.22 + 0.28 * umido);
	float cola = smoothstep(0.58, 0.80, texture(rumore, vec2(w.x * 1.9, w.y * 0.11) + 0.53).r) * smoothstep(0.2, 2.4, q.y);
	c *= 1.0 - 0.42 * cola;
	c *= 1.0 - 0.34 * orlo;
	c = mix(c, c * vec3(0.30, 0.29, 0.26), umido);
	c = mix(c, vec3(0.020, 0.026, 0.021), muffa * 0.75);
	// lo strappo: un angolo su due per telo, il telaio dietro e l'orlo sfilacciato chiaro
	float quale = fract(sin(dot(vec2(floor(uv.x), floor(dot(mondo.xz, vec2(lungo.z, lungo.x)) * 0.39 + 0.5)), vec2(12.99, 78.23))) * 43758.5);
	vec2 a = vec2(quale < 0.5 ? fract(uv.x) : 1.0 - fract(uv.x), fract(quale * 7.0) < 0.72 ? uv.y : 1.0 - uv.y) * vec2(larga, alta);
	float taglio = a.x * 0.85 + a.y - (0.18 + 0.62 * fract(quale * 13.0)) + (fine - 0.5) * 0.30;
	float rotto = smoothstep(0.012, -0.012, taglio) * (1.0 - retro);
	float filo = smoothstep(0.035, 0.010, abs(taglio - 0.018)) * (1.0 - rotto) * (1.0 - retro);
	c = mix(c, c * 0.55 + vec3(0.06, 0.055, 0.045), filo * 0.5);
	c = mix(c, dietro * 0.20, rotto);
	ALBEDO = mix(legno, c * 0.82, telo);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(rilievo, uv).rgb, telo * (1.0 - retro) * (1.0 - rotto));
	NORMAL_MAP_DEPTH = 0.35;
	EMISSION = c * 0.045 * telo * (1.0 - retro);      // (negli angoli bui si deve vedere almeno che ora è)
	ROUGHNESS = mix(0.88, 0.46, umido * telo);
	SPECULAR = 0.25;
}
