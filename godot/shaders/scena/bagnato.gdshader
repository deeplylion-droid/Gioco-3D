shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// I pavimenti bagnati a chiazze delle zone di scena (moquette fradicia, assi, tavolati) e i loro muri: la texture proiettata nel mondo, e sopra
// l'acqua. Dove ristagna è nera, piatta e a specchio (la riga della lampada); attorno è umida e scura; il resto è asciutto e sporco.
// Come le piastrelle degli interni: ruvidità 0,05-0,2 nelle pozze, 0,6 e oltre attorno.
uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruvido : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.4, 0.4, 0.4);
uniform float metri = 1.2;
uniform float ruvidezza : hint_range(0.0, 1.0) = 0.9;
uniform float metallo : hint_range(0.0, 1.0) = 0.0;
// quanta acqua: 0 asciutto, 0,5 una chiazza ogni tanto, 1 quasi tutto
uniform float acqua : hint_range(0.0, 1.0) = 0.5;
// quanto sono larghe le chiazze (1 / m): piu' piccolo, piu' larghe
uniform float chiazze = 0.17;
uniform float sporco : hint_range(0.0, 1.0) = 0.5;
// sui muri: le colature dall'alto, scure e un filo lucide
uniform float colate : hint_range(0.0, 1.0) = 0.0;
varying vec3 v_p;
varying vec3 v_n;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// la proiezione dall'alto e quella di fianco vogliono le loro tangenti (la seconda va contro la v della texture, come nelle mesh)
	vec3 a = abs(v_n);
	vec3 t = a.y > 0.6 || a.x <= a.z ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 b = a.y > 0.6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, -1.0, 0.0);
	TANGENT = normalize((inverse(MODEL_MATRIX) * vec4(t, 0.0)).xyz);
	BINORMAL = normalize((inverse(MODEL_MATRIX) * vec4(b, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(v_n);
	vec2 q = a.y > 0.6 ? v_p.xz : a.x > a.z ? v_p.zy : v_p.xy;
	float su = smoothstep(0.7, 0.95, v_n.y);
	vec2 uv = q / metri;
	vec3 c = texture(colore, uv).rgb * tinta;
	float r = clamp(texture(ruvido, uv).g * ruvidezza, 0.0, 1.0);
	// lo sporco largo, e i passaggi: niente pavimento dello stesso colore da un muro all'altro
	float largo = texture(rumore, v_p.xz * 0.061 + 0.37).r;
	float fine = texture(rumore, v_p.xz * 0.43 + 0.11).r;
	c *= mix(1.0, 0.45 + 0.75 * largo, sporco);
	c *= mix(1.0, smoothstep(0.25, 0.62, fine) * 0.6 + 0.4, sporco * 0.7);
	// l'acqua (solo dove si puo' fermare: sui muri non si legge)
	float pozza = 0.0;
	if (su > 0.0) {
		float n = texture(rumore, v_p.xz * chiazze + 0.71).r * 0.8 + texture(rumore, v_p.xz * chiazze * 3.7 + 0.13).r * 0.2;
		float soglia = mix(0.86, 0.36, acqua);
		float umido = smoothstep(soglia - 0.16, soglia + 0.02, n) * su;
		pozza = smoothstep(soglia, soglia + 0.035, n) * su;
		c *= 1.0 - 0.45 * umido;
		c *= 1.0 - 0.45 * pozza;
		r = mix(r, 0.30, umido * 0.85);
		r = mix(r, 0.055, pozza);
	} else if (colate > 0.0 && a.y < 0.5) {
		float s = texture(rumore, vec2(q.x * 0.53, v_p.y * 0.043) + 0.21).r;
		c *= mix(1.0, 0.35 + 0.85 * smoothstep(0.28, 0.66, s), colate);
		r = mix(r, 0.36, colate * smoothstep(0.52, 0.34, s) * 0.8);
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = 0.5;
	METALLIC = metallo * (1.0 - 0.6 * pozza);
	NORMAL_MAP = mix(texture(rilievo, uv).rgb, vec3(0.5, 0.5, 1.0), pozza * 0.96);
	NORMAL_MAP_DEPTH = 0.8;
}
