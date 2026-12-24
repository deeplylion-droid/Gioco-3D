// I tentacoli di lei nel titolo: come medusa_tentacoli.tres, ma le vene si accendono solo sotto il pelo dell'acqua (più
// `sale` metri nella possessione). Opaco, così la rifrazione del vetro (underwater_post) lo sposta tutto intero.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_luce : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ruvidita = 0.24;
uniform float lacca = 0.5;
uniform float lacca_ruvida = 0.08;
uniform float pelo = 2.0;
uniform float vita = 1.0;
uniform float sale = 0.0;
uniform float luce_ferma = 0.25;
uniform vec3 tinta = vec3(1.0, 0.30, 0.58);
varying float y_mondo;
void vertex() {
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	ALBEDO = texture(tex_colore, UV).rgb;
	NORMAL_MAP = texture(tex_normale, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	// una riga bagnata subito sopra il pelo
	float umido = 1.0 - smoothstep(0.0, 0.10, y_mondo - pelo);
	ROUGHNESS = mix(ruvidita, 0.07, umido);
	RIM = 0.35;
	RIM_TINT = 0.7;
	CLEARCOAT = max(lacca, umido);
	CLEARCOAT_ROUGHNESS = lacca_ruvida;
	BACKLIGHT = vec3(0.6, 0.1, 0.3);
	SSS_STRENGTH = 0.6;
	float q = pelo + sale;
	float m = 1.0 - smoothstep(q - 0.14, q + 0.02, y_mondo);
	float fronte = exp(-abs(y_mondo - q + 0.08) * 14.0) * smoothstep(0.0, 0.05, sale);
	float onda = 0.72 + 0.28 * sin(y_mondo * 8.0 - TIME * 2.2);
	vec3 e = texture(tex_luce, UV).rgb;
	EMISSION = e * (luce_ferma + tinta * (m * onda + fronte * 1.6) * vita);
}
