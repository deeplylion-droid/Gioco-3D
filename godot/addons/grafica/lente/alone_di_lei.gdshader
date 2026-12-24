// L'alone di lei: un quadrato rivolto alla camera, additivo. Solo la sua luce ce l'ha. Niente bagliore a tutto schermo, quindi il nero resta nero.
// Lo sporco della lente si vede solo qui dentro: e' la sua luce che lo accende.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D sporco : filter_linear, repeat_disable;
uniform vec3 colore : source_color = vec3(1.0, 0.35, 0.62);
uniform float forza = 0.55;
uniform float raggio = 1.1;          // metri
uniform float minimo = 0.05;         // raggio minimo sullo schermo (altezze): da lontano resta un punto vivo
varying flat vec3 centro_vista;
varying vec2 q;
void vertex() {
	centro_vista = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float r = max(raggio, minimo * 2.0 * -centro_vista.z / abs(PROJECTION_MATRIX[1][1]));
	q = VERTEX.xy;                    // QuadMesh 2x2: -1..1
	vec3 v = centro_vista + vec3(q * r, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	// quanta della sorgente si vede davvero: 9 letture della profondita' attorno al suo centro
	vec4 c = PROJECTION_MATRIX * vec4(centro_vista, 1.0);
	vec2 uv = c.xy / c.w * 0.5 + 0.5;
	float vis = 0.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		float z = textureLod(profondita, uv + vec2(float(x), float(y)) * vec2(0.006, 0.0106), 0.0).r;
		vec4 p = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, z, 1.0);
		vis += step(-centro_vista.z - 0.25, z <= 0.0 ? 1e6 : -p.z / p.w);
	} }
	vis /= 9.0;
	float d = length(q);
	float a = pow(max(1.0 - d, 0.0), 3.2) * 0.9 + pow(max(1.0 - d * 2.2, 0.0), 2.0) * 0.8;
	float s = texture(sporco, SCREEN_UV).r;
	ALBEDO = colore * a * forza * vis * (0.75 + 1.4 * s);
	ALPHA = 1.0;
}
