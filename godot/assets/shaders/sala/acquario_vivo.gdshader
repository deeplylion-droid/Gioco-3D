// Gli acquari dell'enigma come vetrate di chiesa: acqua colorata con la luce dentro. La lampada sta nel coperchio e si spegne
// scendendo; nuvole d'inchiostro girano piano, le bolle salgono su tre piani, una cosa affonda e non arriva mai in fondo.
// Il cilindro pieno è una lente: quello che c'è dietro si vede rovesciato da sinistra a destra, tinto.
// Stessi parametri di acqua_acquario.gdshader (li muove AcquarioVetro): colori, dosi e miscugli restano quelli.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"

uniform vec3 box_size = vec3(1.0);
uniform bool cylinder = true;
uniform float level_local = 0.5;
uniform vec3 absorption = vec3(0.45, 0.10, 0.07);
uniform float turbidity : hint_range(0.0, 6.0) = 0.06;
uniform vec3 scatter_color : source_color = vec3(0.10, 0.45, 0.55);
uniform float scatter_ambient : hint_range(0.0, 2.0) = 0.02;
uniform float vetrata = 1.0;      // quanto è accesa
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

varying vec3 v_local;
varying vec3 v_cam;

void vertex() {
	v_local = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float n3(vec3 p) {
	float a = nave_rumore(p.xy + floor(p.z) * 17.3);
	float b = nave_rumore(p.xy + (floor(p.z) + 1.0) * 17.3);
	float f = fract(p.z);
	return mix(a, b, f * f * (3.0 - 2.0 * f));
}

// Le bolle su un cilindro di raggio r visto lungo il raggio: anelli chiari col centro scuro.
float bolle(vec3 ro, vec3 rd, float r, float t, float passo) {
	float a = dot(rd.xz, rd.xz);
	float b = dot(ro.xz, rd.xz);
	float disc = b * b - a * (dot(ro.xz, ro.xz) - r * r);
	if (disc <= 0.0) { return 0.0; }
	vec3 q = ro + rd * ((-b - sqrt(disc)) / max(a, 1e-4));
	if (q.y > level_local) { return 0.0; }
	vec2 u = vec2(atan(q.z, q.x) * r / passo, (q.y - t * (0.16 + passo)) / (passo * 2.2));
	vec2 c = floor(u);
	float h = nave_hash(c + r * 31.0);
	vec2 d = (fract(u) - 0.5 - 0.28 * vec2(sin(t * 1.7 + h * 40.0), 0.0) * step(0.5, h)) * vec2(1.0, 2.2);
	float g = mix(0.10, 0.30, nave_hash(c + 5.0));
	float l = length(d) / g;
	return step(0.72, h) * (smoothstep(0.55, 0.9, l) * (1.0 - smoothstep(0.9, 1.08, l)) + 0.9 * smoothstep(0.35, 0.0, length(d / g + vec2(0.35, -0.4))));
}

void fragment() {
	if (v_local.y > level_local + 0.001) { discard; }
	vec3 ro = v_local;
	vec3 rd = normalize(v_local - v_cam);
	float r = box_size.x * 0.5;
	float a = dot(rd.xz, rd.xz);
	float b = dot(ro.xz, rd.xz);
	float tc = (-b + sqrt(max(b * b - a * (dot(ro.xz, ro.xz) - r * r), 0.0))) / max(a, 1e-4);
	float ty = rd.y > 0.0 ? (level_local - ro.y) / max(rd.y, 1e-4) : (-box_size.y * 0.5 - ro.y) / min(rd.y, -1e-4);
	float lungo = clamp(min(tc, ty), 0.0, 6.0);
	float t = nave_moto.w;
	float torbida = smoothstep(2.6, 3.2, turbidity);
	vec3 sigma = absorption * 0.30 + vec3(turbidity * 0.16);
	vec3 luce = vec3(0.0);
	vec3 passa = vec3(1.0);
	float salto = nave_hash(FRAGCOORD.xy);
	float dt = lungo / 9.0;
	for (int i = 0; i < 9; i++) {
		vec3 p = ro + rd * dt * (float(i) + salto);
		float giu = max(level_local - p.y, 0.0);
		// la lampada nel coperchio: forte sotto il pelo, un cono che si allarga e si spegne
		float lampada = exp(-giu * 0.72) * (0.35 + 0.95 * exp(-dot(p.xz, p.xz) / (0.12 + 0.35 * giu)));
		// lame di luce dalle increspature del pelo
		float lame = 0.55 + 0.9 * pow(nave_rumore(p.xz * 5.5 + vec2(t * 0.35, -t * 0.22)), 2.0);
		float giro = t * 0.07 + giu * 0.5;
		vec2 v = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * p.xz;
		float nuvola = n3(vec3(v * 1.9 + vec2(0.0, 3.0), p.y * 1.5 + t * 0.06)) * 0.65 + n3(vec3(v * 4.6, p.y * 3.4 + t * 0.10)) * 0.35;
		nuvola = smoothstep(0.30, 0.78, nuvola);
		luce += passa * lampada * lame * (0.45 + 1.1 * nuvola) * dt;
		passa *= exp(-sigma * dt * (0.55 + 0.95 * nuvola));
	}
	// la tinta: pura dove l'acqua è spessa, chiara in alto dove batte la lampada
	vec3 tinta = scatter_color * (1.0 - 0.45 * torbida);
	vec3 chiara = mix(tinta, vec3(1.0), 0.22);
	float quanta = dot(luce, vec3(0.3333));
	vec3 col = mix(tinta, chiara, smoothstep(0.5, 1.3, quanta)) * (luce * 0.45 + quanta * 0.75) * (0.55 + scatter_ambient * 1.6);

	// la lente: il fondo della sala rovesciato, colorato dallo spessore
	vec4 cen = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, v_local.y, 0.0, 1.0);
	float cx = cen.x / cen.w * 0.5 + 0.5;
	vec2 uv = vec2(clamp(cx - (SCREEN_UV.x - cx) * 1.5, 0.002, 0.998), SCREEN_UV.y);
	vec3 dietro = textureLod(screen_tex, uv, 1.5).rgb;
	col += dietro * exp(-(absorption * 0.55 + vec3(turbidity * 0.35)) * lungo) * 0.9;

	// una cosa che affonda, girandosi: scura contro la luce
	float cade = fract(t / 47.0);
	vec3 cosa = vec3(0.32 * sin(t * 0.13), level_local - 0.1 - cade * (level_local + box_size.y * 0.5 - 0.35), 0.28 * cos(t * 0.11));
	vec3 lato = normalize(cross(rd, vec3(0.0, 1.0, 0.0)));
	vec3 dc = ro + rd * dot(cosa - ro, rd) - cosa;
	vec2 q2 = vec2(dot(dc, lato), dc.y);
	float ang = t * 0.35;
	q2 = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q2;
	float sagoma = min(length(q2 * vec2(1.0, 1.35)) - 0.105, length(q2 - vec2(0.085, 0.10)) - 0.062);
	float ombra = (1.0 - smoothstep(-0.012, 0.03, sagoma)) * smoothstep(0.0, 0.04, cade) * smoothstep(1.0, 0.94, cade);
	col *= 1.0 - 0.82 * ombra * (1.0 - torbida);

	float b3 = bolle(ro, rd, r * 0.93, t, 0.045) + 0.7 * bolle(ro, rd, r * 0.6, t * 0.8, 0.06) + 0.5 * bolle(ro, rd, r * 0.3, t * 0.6, 0.05);
	col += chiara * b3 * (0.10 + 0.4 * quanta) * (1.0 - 0.7 * torbida);
	// l'orlo del pelo e il vetro in taglio
	col += chiara * smoothstep(0.035, 0.0, level_local - v_local.y) * 0.5;
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col *= 1.0 - 0.55 * taglio;
	ALBEDO = tinta * 0.05;
	ROUGHNESS = 0.12;
	SPECULAR = 0.35;
	EMISSION = col * vetrata;
	ALPHA = 1.0;
}
