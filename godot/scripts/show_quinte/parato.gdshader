shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Le pareti dei camerini, a due pelli come le stanze di prima: sotto, le doghe dipinte di petrolio (90 cm, dove arrivano i bambini), scrostate
// fino al legno; sopra, la carta a righe che ha perso il colore. L'acqua scende dal soffitto a colature e sale dallo zoccolo, la muffa
// e' nera negli angoli, la carta si stacca a strisce e sotto c'e' l'intonaco. Proiezione dal mondo; specchio_z rende uguale la stanza gemella.
uniform sampler2D legno : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D legno_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stoffa_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D colature : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 riga_a : source_color = vec3(0.27, 0.125, 0.115);
uniform vec3 riga_b : source_color = vec3(0.41, 0.365, 0.29);
uniform vec3 petrolio : source_color = vec3(0.115, 0.20, 0.19);
uniform float specchio_z = 39.0;
uniform float base_y = 0.0;
varying vec3 v_p;
varying vec3 v_n;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rum(vec2 p) { return texture(rumore, p).r; }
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
	float grande = rum(q * vec2(0.083, 0.071) + 0.31);
	float medio = rum(q * vec2(0.37, 0.29) + 0.77);
	float minuto = rum(q * 1.9 + 0.13);
	// --- le doghe da 11 cm: vernice color petrolio, e il legno dove e' saltata (in basso, sugli spigoli, dove hanno grattato)
	float d = q.x / 0.11;
	float doga = floor(d);
	float fuga = smoothstep(0.0, 0.045, fract(d)) * (1.0 - smoothstep(0.955, 1.0, fract(d)));
	vec2 uvl = vec2(q.y * 0.55 + hash(vec2(doga, 3.0)) * 7.0, q.x * 0.55 + hash(vec2(doga, 1.0)));
	vec3 nudo = texture(legno, uvl).rgb * vec3(1.15, 1.0, 0.88) * (0.75 + 0.5 * hash(vec2(doga, 9.0)));
	float saltata = smoothstep(0.54, 0.62, medio * 0.7 + minuto * 0.3 + 0.17 * smoothstep(0.35, 0.02, p.y) + 0.07 * (1.0 - fuga));
	vec3 vernice = petrolio * (0.72 + 0.42 * hash(vec2(doga, 5.0))) * (0.75 + 0.45 * grande);
	vec3 l = mix(vernice, nudo, saltata);
	l *= mix(0.22, 1.0, fuga);
	// --- la carta: righe da 9 cm e un filo; il colore se n'e' andato a macchie
	float r = fract(q.x / 0.18);
	float riga = smoothstep(0.48, 0.50, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float filo = 1.0 - smoothstep(0.006, 0.014, min(abs(r - 0.44), abs(r - 0.04)));
	vec3 c = mix(riga_a, riga_b, riga);
	c = mix(c, vec3(0.20, 0.15, 0.075), filo * 0.55);
	float grigio = dot(c, vec3(0.35, 0.5, 0.15));
	c = mix(c, vec3(grigio) * vec3(1.04, 1.0, 0.90), 0.20 + 0.55 * smoothstep(0.35, 0.75, grande));
	c *= 0.72 + 0.45 * medio;
	// --- l'acqua: colature dal soffitto (fino a meta' muro), e dallo zoccolo in su
	float cola = 1.0 - texture(colature, vec2(q.x * 0.21, clamp((2.62 - p.y) * 0.33, 0.02, 0.96))).r;
	float da_su = smoothstep(1.0, 2.7, p.y) * smoothstep(0.30, 0.62, grande);
	float da_giu = smoothstep(0.62, 0.0, p.y - 0.9 + 0.42 * (medio - 0.5)) * (1.0 - zocc);
	float bagnato = clamp(da_su * (0.35 + 0.9 * cola) + da_giu * 0.95, 0.0, 1.0);
	c *= mix(vec3(1.0), vec3(0.34, 0.31, 0.25), bagnato * 0.92);
	// --- la muffa: puntini neri a grappoli, in alto e sopra lo zoccolo
	float dove = smoothstep(0.52, 0.80, rum(q * vec2(0.19, 0.23) + 0.53) + 0.22 * smoothstep(1.9, 2.6, p.y) + 0.20 * da_giu);
	float muffa = dove * smoothstep(0.60 - 0.22 * dove, 0.74 - 0.22 * dove, rum(q * 5.3 + 0.9) * 0.6 + rum(q * 13.0 + 0.4) * 0.4);
	c = mix(c, vec3(0.012, 0.016, 0.013), muffa * 0.88);
	// --- le strisce staccate: l'intonaco nudo, e sul taglio un'ombra e il risvolto della carta
	float col = floor(q.x / 0.54);
	float dentro = fract(q.x / 0.54);
	float tagl = 1.45 + 1.5 * hash(vec2(col, 5.0)) + 0.20 * (rum(vec2(q.x * 0.9, col * 0.31)) - 0.5) + 0.05 * (rum(vec2(q.x * 5.0, col)) - 0.5);
	float staccata = step(0.62, hash(vec2(col, 2.0))) * step(0.05 * rum(vec2(p.y * 0.9, col * 0.7)) + 0.01, dentro) * step(dentro, 0.99 - 0.06 * rum(vec2(p.y * 0.7, col * 0.4)));
	float nuda = staccata * smoothstep(tagl - 0.006, tagl + 0.006, p.y);
	vec3 intonaco = vec3(0.105, 0.098, 0.082) * (0.55 + 0.7 * medio) * (0.75 + 0.35 * minuto) * mix(1.0, 0.45, da_su * cola);
	c = mix(c, intonaco, nuda);
	c = mix(c, vec3(0.19, 0.175, 0.14) * (0.6 + 0.5 * medio), staccata * smoothstep(tagl - 0.055, tagl - 0.045, p.y) * (1.0 - smoothstep(tagl - 0.006, tagl, p.y)));
	c *= 1.0 - 0.75 * staccata * smoothstep(tagl - 0.10, tagl - 0.055, p.y) * (1.0 - smoothstep(tagl - 0.055, tagl - 0.050, p.y));
	vec3 fuori = mix(c, l, zocc) * mix(1.0, 0.55, listello);
	// --- il piede del muro e l'angolo col soffitto affondano
	fuori *= 0.30 + 0.70 * smoothstep(-0.02, 0.42, p.y + 0.10 * (medio - 0.5));
	ALBEDO = fuori;
	float rug_carta = mix(0.90, 0.34, bagnato * (1.0 - nuda));
	float rug_legno = mix(0.42, 0.78, saltata) - 0.12 * smoothstep(0.4, 0.0, p.y);
	ROUGHNESS = clamp(mix(rug_carta, rug_legno, zocc), 0.2, 1.0);
	SPECULAR = 0.40;
	NORMAL_MAP = mix(texture(stoffa_n, q * 1.3).rgb, texture(legno_n, uvl).rgb, zocc);
	NORMAL_MAP_DEPTH = 0.6;
}
