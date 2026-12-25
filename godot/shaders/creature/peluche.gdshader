shader_type spatial;
// I peluche della parete dei premi (ParetePeluche): un agnellino seduto per istanza, senza scheletro. La testa gira nello shader attorno al collo.
// INSTANCE_CUSTOM: x giro della testa (rad), y inclinazione avanti (rad), z quanto brillano gli occhi (0-1), w tinta del pelo (0-1).
// COLOR.r: quanto il vertice segue la testa. Gli occhi sono d'ottone catarifrangente: rimandano la luce solo verso chi la porta.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// (i riccioli stanno nelle normali del modello vero: con pochi triangoli la lana deve sembrare la sua)
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 collo = vec3(0.0, 0.4, 0.0);
uniform vec3 occhio_a = vec3(0.1, 0.5, 0.2);
uniform vec3 occhio_b = vec3(-0.1, 0.5, 0.2);
uniform float raggio = 0.035;
uniform float ritorno = 2.4;
varying vec3 v_r;
varying flat vec2 v_occhi;
varying float v_o;

mat3 giro_y(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)); }
mat3 giro_x(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c)); }

void vertex() {
	v_r = VERTEX;
	v_occhi = INSTANCE_CUSTOM.zw;
	mat3 g = giro_y(INSTANCE_CUSTOM.x) * giro_x(INSTANCE_CUSTOM.y);
	float k = COLOR.r;
	VERTEX = mix(VERTEX, collo + g * (VERTEX - collo), k);
	NORMAL = normalize(mix(NORMAL, g * NORMAL, k));
	TANGENT = normalize(mix(TANGENT, g * TANGENT, k));
	BINORMAL = normalize(mix(BINORMAL, g * BINORMAL, k));
}

void fragment() {
	vec3 c = texture(colore, UV).rgb;
	float d = min(length(v_r - occhio_a), length(v_r - occhio_b));
	float o = smoothstep(raggio, raggio * 0.8, d);
	ALBEDO = mix(c * mix(vec3(1.0, 0.94, 0.86), vec3(0.80, 0.84, 0.90), v_occhi.y), vec3(0.30, 0.19, 0.06), o);
	NORMAL_MAP = texture(normali, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.95, 0.22, o);
	METALLIC = 0.8 * o;
	SPECULAR = 0.3;
	v_o = o * v_occhi.x;
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), mix(8.0, 90.0, 1.0 - ROUGHNESS)) * nl * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * (1.0 - ROUGHNESS);
	// il catarifrangente: torna indietro verso la luce
	SPECULAR_LIGHT += v_o * ritorno * pow(max(dot(LIGHT, VIEW), 0.0), 14.0) * smoothstep(0.0, 0.25, dot(NORMAL, VIEW)) * ATTENUATION * LIGHT_COLOR;
}
