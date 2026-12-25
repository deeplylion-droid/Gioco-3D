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
	c = mix(c, mix(grezza, legno * 1.25 * vena, asse) / 0.82, retro);
	ALBEDO = mix(legno, c * 0.82, telo);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(rilievo, uv).rgb, telo * (1.0 - retro));
	NORMAL_MAP_DEPTH = 0.35;
	EMISSION = c * 0.045 * telo * (1.0 - retro);      // (negli angoli bui si deve vedere almeno che ora è)
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
