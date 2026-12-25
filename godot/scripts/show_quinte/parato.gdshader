shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Le pareti dei camerini: zoccolo di legno alto 90 cm (dove arrivano i bambini), sopra carta da parati a righe, sbiadita,
// gonfia d'umidita', che si stacca a strisce. Proiezione dal mondo; specchio_z rende uguale la stanza gemella.
uniform sampler2D legno : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D legno_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stoffa_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 riga_a : source_color = vec3(0.50, 0.10, 0.11);
uniform vec3 riga_b : source_color = vec3(0.72, 0.52, 0.32);
uniform float specchio_z = 39.0;
uniform float base_y = 0.0;
varying vec3 v_p;
varying vec3 v_n;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.28 + noise(p * 4.3 + 9.1) * 0.17; }
void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 p = v_p;
	p.z = abs(p.z - specchio_z);
	p.y -= base_y;
	bool su_x = abs(v_n.x) < abs(v_n.z);
	vec2 q = su_x ? vec2(p.x, p.y) : vec2(p.z + 50.0, p.y);
	float zocc = 1.0 - smoothstep(0.895, 0.905, p.y);
	float listello = smoothstep(0.86, 0.868, p.y) * (1.0 - smoothstep(0.905, 0.912, p.y));
	// legno: doghe verticali da 11 cm
	float d = q.x / 0.11;
	float doga = floor(d);
	float fuga = smoothstep(0.0, 0.045, fract(d)) * (1.0 - smoothstep(0.955, 1.0, fract(d)));
	vec2 uvl = vec2(q.y * 0.55 + hash(vec2(doga, 3.0)) * 7.0, q.x * 0.55 + hash(vec2(doga, 1.0)));
	vec3 l = texture(legno, uvl).rgb * vec3(1.05, 0.62, 0.40) * (0.75 + 0.5 * hash(vec2(doga, 9.0)));
	l *= mix(0.25, 1.0, fuga);
	l = mix(l, l * vec3(0.5, 0.45, 0.42), smoothstep(0.30, 0.0, p.y + 0.12 * noise(q * vec2(5.0, 1.0))));
	// carta: righe larghe 9 cm e un filo d'oro
	float r = fract(q.x / 0.18);
	float riga = smoothstep(0.48, 0.50, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float filo = 1.0 - smoothstep(0.006, 0.014, min(abs(r - 0.44), abs(r - 0.04)));
	vec3 c = mix(riga_a, riga_b, riga);
	c = mix(c, vec3(0.62, 0.46, 0.20), filo * 0.7);
	c = mix(c, vec3(dot(c, vec3(0.4, 0.45, 0.15))) * vec3(1.1, 0.95, 0.75), 0.25 + 0.2 * noise(q * 0.7));
	// l'umidita' scende dal soffitto e sale dal pavimento
	float um = smoothstep(0.45, 0.85, fbm(q * vec2(1.4, 0.45)) + 0.35 * smoothstep(1.8, 2.9, p.y));
	c *= mix(vec3(1.0), vec3(0.46, 0.38, 0.30), um * 0.8);
	float orlo = smoothstep(0.02, 0.0, abs(um - 0.35)) * 0.4;
	c *= 1.0 - orlo;
	// strisce staccate: sotto c'e' l'intonaco nudo
	float col = floor(q.x / 0.54);
	float tagl = 1.65 + 1.4 * hash(vec2(col, 5.0)) + 0.18 * noise(vec2(q.x * 9.0, col)) ;
	float giu = step(0.72, hash(vec2(col, 2.0))) * smoothstep(tagl - 0.02, tagl + 0.02, p.y) * step(0.06 * noise(vec2(p.y * 6.0, col)), fract(q.x / 0.54));
	c = mix(c, vec3(0.34, 0.30, 0.26) * (0.7 + 0.4 * fbm(q * 5.0)), giu);
	ALBEDO = mix(c, l, zocc) * mix(1.0, 0.72, listello);
	ROUGHNESS = mix(mix(0.92, 0.55, um * 0.6), 0.55, zocc);
	SPECULAR = 0.35;
	NORMAL_MAP = mix(texture(stoffa_n, q * 1.3).rgb, texture(legno_n, uvl).rgb, zocc);
	NORMAL_MAP_DEPTH = 0.55;
}
