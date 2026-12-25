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
	ALBEDO = mix(legno, c * 0.82, telo);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(rilievo, uv).rgb, telo);
	NORMAL_MAP_DEPTH = 0.35;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
