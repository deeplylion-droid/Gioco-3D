// La pioggia che cade nel vuoto della torre: un solo mesh di strisce, il movimento lo fa il vertex shader (niente particelle).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float alto = 14.0; uniform float basso = -20.0; uniform float velocita = 9.0; uniform vec2 vento = vec2(0.6, 0.2);
uniform float quanta = 1.0; uniform float lampo = 0.0; uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55); uniform float rosa_forza = 1.0;
varying float h; varying float bordo; varying float lontana;
void vertex() {
	// CUSTOM0? no: x,z del centro in VERTEX, fase in UV2.x, angolo del quad in UV.x (-1..1), UV.y 0..1 lungo la striscia
	float tot = alto - basso; float y = alto - mod(UV2.x * tot + TIME * velocita * (0.85 + 0.3 * UV2.y), tot);
	vec3 c = vec3(VERTEX.x + vento.x * (alto - y) * 0.08, y, VERTEX.z + vento.y * (alto - y) * 0.08);
	vec3 cm = (MODEL_MATRIX * vec4(c, 1.0)).xyz; vec3 lat = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - cm) + vec3(0.0001));
	cm += lat * UV.x * 0.007 + vec3(vento.x * 0.04, 1.0, vento.y * 0.04) * (UV.y - 0.5) * (0.55 + 0.5 * UV2.y);
	if (UV2.y > quanta) { cm = vec3(0.0, -10000.0, 0.0); }
	lontana = smoothstep(1.2, 4.5, distance(cm, CAMERA_POSITION_WORLD));   // davanti agli occhi una goccia non e' un'asse
	h = cm.y; bordo = UV.x; VERTEX = (inverse(MODEL_MATRIX) * vec4(cm, 1.0)).xyz;
}
void fragment() {
	float giu = smoothstep(2.0, -19.0, h);
	ALBEDO = vec3(0.55, 0.66, 0.82) * (0.035 + 0.85 * lampo) + rosa * giu * giu * 0.55 * rosa_forza;
	ALPHA = 0.5 * lontana * (1.0 - bordo * bordo * 0.7);
}
