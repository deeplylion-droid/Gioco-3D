// Il vetro del menu: condensa (col sorriso fatto col dito), gocce, omini a pastello, crepa. Un passaggio solo.
shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D sorriso : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_crepa : filter_linear, repeat_disable;
uniform sampler2D tex_omini : source_color, filter_linear_mipmap, repeat_disable;
uniform float condensa = 0.0;                    // 0..1
uniform vec2 fiato = vec2(0.66, 0.52);           // da dove arriva il fiato
uniform float fiato_raggio = 0.34;
uniform float disegno = 0.0;                     // 0..1: quanto del sorriso e' fatto
uniform vec4 posto_sorriso = vec4(0.40, 0.30, 0.17, 0.302);
uniform float crepa = 0.0;                       // 0..1: fin dove e' arrivata
uniform float quanti_omini = 0.0;                // 0..12
uniform float gocce = 0.6;
uniform vec4 colore_condensa : source_color = vec4(0.62, 0.68, 0.76, 1.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 goccioline(vec2 uv, float scala, float soglia) {
	vec2 g = uv * vec2(scala * 1.7778, scala);
	vec2 c = floor(g);
	vec2 f = fract(g) - 0.5;
	float r = h(c);
	vec2 o = vec2(h(c + 3.1), h(c + 7.7)) * 0.5 - 0.25;
	if (r < soglia) {
		return vec3(0.0);
	}
	float rag = mix(0.08, 0.30, h(c + 11.3));
	vec2 d = f - o;
	float m = 1.0 - smoothstep(rag * 0.55, rag, length(d * vec2(1.0, 0.85)));
	return vec3(d * m, m);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 off = vec2(0.0);
	float luce = 0.0;
	// --- la crepa: ogni scheggia guarda da un'altra parte
	float linea = 0.0;
	if (crepa > 0.001) {
		vec4 k = texture(tex_crepa, uv);
		float arrivata = smoothstep(crepa, crepa - 0.04, k.g);
		off += (k.ba - 0.5) * 0.030 * arrivata;
		vec2 px = SCREEN_PIXEL_SIZE * 1.5;
		float gx = texture(tex_crepa, uv + vec2(px.x, 0.0)).r - texture(tex_crepa, uv - vec2(px.x, 0.0)).r;
		float gy = texture(tex_crepa, uv + vec2(0.0, px.y)).r - texture(tex_crepa, uv - vec2(0.0, px.y)).r;
		off += vec2(gx, gy) * 0.02 * arrivata;
		linea = k.r * arrivata;
		luce += linea * 0.30 + max(gx + gy, 0.0) * 0.35 * arrivata;
	}
	// --- le gocce sul vetro
	vec3 g1 = goccioline(uv + vec2(0.0, 0.0), 17.0, 1.0 - 0.30 * gocce);
	vec3 g2 = goccioline(uv + vec2(0.37, 0.11), 34.0, 1.0 - 0.34 * gocce);
	off += g1.xy * 0.055 + g2.xy * 0.030;
	luce += clamp((g1.x + g1.y) * -0.45 + (g2.x + g2.y) * -0.35, 0.0, 0.10);
	// --- la condensa
	float a = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float n = texture(rumore, uv * vec2(1.7, 1.0) * 1.3).r * 0.6 + texture(rumore, uv * 6.0).g * 0.4;
	float d = length((uv - fiato) * vec2(a, 1.0)) / fiato_raggio;
	float f = condensa * smoothstep(1.12, 0.55, d + (n - 0.5) * 0.55);
	vec2 su = (uv - posto_sorriso.xy) / posto_sorriso.zw + 0.5;
	float tratto = 0.0;
	float bordo = 0.0;
	if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
		vec2 s = texture(sorriso, su).rg;
		tratto = smoothstep(0.25, 0.75, s.r) * step(s.g, disegno);
		bordo = smoothstep(0.02, 0.30, s.r) * step(s.g, disegno) - tratto;
	}
	f *= 1.0 - tratto * 0.93;
	f = clamp(f + bordo * 0.10 * condensa, 0.0, 1.0);
	vec3 nitida = textureLod(schermo, uv + off, 0.0).rgb;
	vec3 morbida = textureLod(schermo, uv + off * 0.3 + (vec2(h(uv * 913.0), h(uv * 571.0)) - 0.5) * 0.010, 4.2).rgb;
	vec3 appannata = morbida * 0.80 + colore_condensa.rgb * (0.030 + 0.10 * dot(morbida, vec3(0.33)));
	vec3 col = mix(nitida, appannata, f);
	// --- gli omini arancioni, dall'altra parte del vetro (sotto la condensa)
	if (quanti_omini > 0.0) {
		vec2 ou = (uv - vec2(0.045, 0.838)) / vec2(0.62, 0.135);
		if (ou.x > 0.0 && ou.x < quanti_omini / 12.0 && ou.y > 0.0 && ou.y < 1.0) {
			vec4 o = texture(tex_omini, ou);
			float lum = 0.12 + dot(morbida, vec3(0.5));
			col = mix(col, o.rgb * lum, o.a * 0.85 * (1.0 - f * 0.5));
		}
	}
	col = mix(col, col * 0.35, linea * 0.5) + vec3(0.75, 0.85, 1.0) * luce * (0.25 + dot(nitida, vec3(0.8)));
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
