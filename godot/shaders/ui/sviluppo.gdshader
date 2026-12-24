// Una Polaroid che si sviluppa: è la barra di caricamento di «Continua». Prima escono i neri, poi i rossi, il giallo per
// ultimo, a macchie dal centro. La carta è una Polaroid del gioco (TEXTURE); la foto sta nel suo riquadro. Alla fine, nel
// punto più buio, c'è una lucina rosa: quando hai smesso non c'era.
shader_type canvas_item;

uniform sampler2D foto : source_color, filter_linear, repeat_disable;
uniform float c_e_foto = 1.0;                              // 0: solo la gelatina bianca che si asciuga
uniform float sviluppo : hint_range(0.0, 1.0) = 0.0;       // l'avanzamento vero
uniform vec2 dove = vec2(0.72, 0.42);
uniform float intruso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 riquadro = vec4(0.051, 0.061, 0.947, 0.799);  // il posto della foto nella carta
uniform float tempo = 0.0;

float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 carta = texture(TEXTURE, UV);
	vec2 p = (UV - riquadro.xy) / (riquadro.zw - riquadro.xy);
	vec2 orlo = smoothstep(vec2(0.0), vec2(0.004), p) * smoothstep(vec2(0.0), vec2(0.004), 1.0 - p);
	float in_foto = orlo.x * orlo.y;
	// la foto, da istantanea: ombre che salgono verso il verde, luci calde, bordi che cadono, grana
	vec2 d = p - 0.5;
	vec3 t = texture(foto, clamp(p, vec2(0.0), vec2(1.0))).rgb;
	vec3 molle = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472;
		molle += texture(foto, clamp(p + vec2(cos(a), sin(a)) * (0.003 + 0.006 * dot(d, d)), vec2(0.0), vec2(1.0))).rgb;
	}
	t = mix(t, molle / 6.0, 0.6);
	t = pow(max(t, vec3(0.0)), vec3(0.84, 0.88, 0.96)) * vec3(1.05, 1.0, 0.92) + vec3(0.034, 0.044, 0.050);
	t *= 1.0 - 0.95 * dot(d, d);
	float s = clamp(sviluppo * 1.35 - 0.35 * n2(p * 5.0) * (1.0 - sviluppo) - 0.12 * length(d), 0.0, 1.0);
	float l = dot(t, vec3(0.30, 0.59, 0.11));
	vec3 velo = vec3(0.30, 0.345, 0.325) * (0.94 + 0.12 * n2(p * 3.0 + tempo * 0.03));
	vec3 ombre = mix(velo, vec3(0.10, 0.17, 0.18) + l * vec3(0.40, 0.46, 0.42), smoothstep(0.05, 0.45, s) * c_e_foto);
	vec3 c = mix(ombre, t, vec3(smoothstep(0.35, 0.85, s), smoothstep(0.30, 0.78, s), smoothstep(0.50, 1.0, s)) * c_e_foto);
	// senza foto: la gelatina si asciuga, dal verde al bianco sporco
	c = mix(c, mix(velo, vec3(0.62, 0.61, 0.55), s), 1.0 - c_e_foto);
	// lei, che quando hai salvato non c'era: due braci e un filo di alone, in fondo
	vec2 q = p - dove;
	float luce = exp(-dot(q, q) * 1500.0) * 1.3 + 0.55 * exp(-dot(q, q) * 160.0) + 0.16 * exp(-dot(q, q) * 26.0);
	c += vec3(1.0, 0.24, 0.52) * luce * intruso * (0.9 + 0.1 * sin(tempo * 1.7));
	c += (h1(floor(p * 420.0)) - 0.5) * 0.045 * smoothstep(0.1, 0.6, s);
	// il lucido: una striscia di luce che attraversa piano la foto
	float riga = p.x * 0.8 + p.y * 0.6 - 0.25 - 0.10 * sin(tempo * 0.35);
	c += vec3(0.055, 0.058, 0.060) * smoothstep(0.16, 0.0, abs(riga)) * in_foto;
	COLOR = vec4(mix(carta.rgb * vec3(0.90, 0.89, 0.86), c, in_foto), carta.a);
}
