shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Le pile avvolte nel film (deposito dei premi). Una faccia sola, opaca: dentro ci sono gli scatoloni (texture del fiume, una
// cella per scatolone), davanti il film con le grinze. I «lumi» sono le luci che passano dietro il muro: accendono le
// fessure fra uno scatolone e l'altro e un poco il film, senza una luce vera e senza ombre.
// Il pezzo ha l'origine sotto, al centro; gli scatoloni sono 0,6 x 0,4 x 0,5 e cominciano a BASE da terra.

uniform sampler2D cartone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float base = 0.15;
// xyz dove (mondo), w raggio; e il colore con la forza
uniform vec4 lume_a_dove = vec4(0.0, -1000.0, 0.0, 1.0);
uniform vec4 lume_b_dove = vec4(0.0, -1000.0, 0.0, 1.0);
uniform vec4 lume_c_dove = vec4(0.0, -1000.0, 0.0, 1.0);
uniform vec3 lume_a = vec3(0.0);
uniform vec3 lume_b = vec3(0.0);
uniform vec3 lume_c = vec3(0.0);

varying vec3 loc;
varying vec3 loc_n;
varying vec3 mondo;
varying flat float seme;

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

// le grinze: strisce tirate di traverso, che si aprono a ventaglio verso gli spigoli
float grinze(vec2 p, float s) {
	float a = rumore(vec2(p.x * 1.7 + p.y * 0.9 + s * 17.0, p.y * 21.0 - p.x * 5.0));
	float b = rumore(vec2(p.x * 3.1 - p.y * 1.3 + s * 5.0, p.y * 47.0 + p.x * 14.0));
	return a * 0.65 + b * 0.35;
}

vec3 lume(vec4 d, vec3 c) {
	vec3 v = mondo - d.xyz;
	float q = dot(v, v) / (d.w * d.w);
	return c * exp(-3.0 * q);
}

void vertex() {
	loc = VERTEX;
	loc_n = NORMAL;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	seme = fract(sin(dot(floor(o * 10.0 + 0.5), vec3(12.99, 78.23, 37.72))) * 43758.5);
}

void fragment() {
	vec3 a = abs(loc_n);
	// il piano della faccia in metri, e le misure di uno scatolone su quella faccia
	vec2 p = a.x > 0.5 ? vec2(loc.z, loc.y - base) : (a.y > 0.5 ? vec2(loc.x, loc.z) : vec2(loc.x, loc.y - base));
	vec2 m = a.x > 0.5 ? vec2(0.5, 0.4) : (a.y > 0.5 ? vec2(0.6, 0.5) : vec2(0.6, 0.4));
	vec2 q = p / m;
	vec2 cella = floor(q);
	vec2 f = q - cella;
	float s = caso(cella + seme * 91.0 + a.xy * 7.0);
	// uno scatolone su sei è un po' rientrato, e nessuno è dritto del tutto
	f = clamp(f + (vec2(caso(cella + 3.1 + seme), caso(cella + 8.7 + seme)) - 0.5) * 0.02, 0.0, 1.0);
	vec2 lato = min(f, 1.0 - f) * m;
	float bordo = min(lato.x, lato.y);
	float larga = mix(0.006, 0.022, s * s);
	float fessura = 1.0 - smoothstep(larga * 0.4, larga, bordo);
	float vicino_f = exp(-bordo * 26.0);
	vec2 atl = a.y > 0.5 ? vec2(2.0, s > 0.5 ? 1.0 : 0.0) : vec2(s > 0.5 ? 1.0 : 0.0, fract(s * 7.3) > 0.5 ? 1.0 : 0.0);
	vec2 uv = (atl + 0.05 + 0.90 * vec2(f.x, 1.0 - f.y)) / vec2(3.0, 2.0);
	vec3 c = textureGrad(cartone, uv, dFdx(p / m) / vec2(3.0, 2.0), dFdy(p / m) / vec2(3.0, 2.0)).rgb;
	// (tre su quattro cartone stinto, quasi senza colore; una su quattro colorata, come i giocattoli)
	float t = fract(s * 13.7);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))), 0.55);
	vec3 tinta = t < 0.75 ? vec3(0.50, 0.48, 0.44) : (t < 0.84 ? vec3(0.66, 0.16, 0.11) : (t < 0.92 ? vec3(0.15, 0.34, 0.40) : vec3(0.68, 0.46, 0.12)));
	c *= tinta * mix(0.60, 1.0, fract(s * 29.1));
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.05, bordo));
	c = mix(c, vec3(0.012, 0.010, 0.009), fessura);
	// l'acqua che è salita dal basso (sta sul piano a -4,6): i primi due scatoloni sono fradici, neri di muffa, e luccicano
	float alt = mondo.y + 4.6;
	float umido = 1.0 - smoothstep(0.35, 1.25, alt + 0.55 * (rumore(p * vec2(2.2, 1.1) + seme * 9.0) - 0.5));
	float muffa = umido * smoothstep(0.52, 0.80, rumore(p * 9.0 + seme * 31.0) * 0.6 + rumore(p * 23.0) * 0.4);
	c *= mix(1.0, 0.30, umido);
	c = mix(c, vec3(0.006, 0.009, 0.007), muffa * 0.8);

	float g = grinze(p, seme);
	float dx = grinze(p + vec2(0.006, 0.0), seme) - g;
	float dy = grinze(p + vec2(0.0, 0.006), seme) - g;
	float lontano = 1.0 - smoothstep(4.0, 9.0, -VERTEX.z);
	vec3 T = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(a.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0), 0.0)).xyz);
	vec3 B = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(a.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0), 0.0)).xyz);
	NORMAL = normalize(NORMAL - (T * dx + B * dy) * 1.9 * mix(0.25, 1.0, lontano));
	float piega = smoothstep(0.62, 0.86, g);
	ALBEDO = mix(c, vec3(0.30, 0.34, 0.36), (0.03 + 0.10 * piega) * (1.0 - 0.8 * fessura));
	ROUGHNESS = mix(mix(0.13, 0.30, g), 0.07, umido * 0.7);
	SPECULAR = 0.62;
	METALLIC = 0.0;

	vec3 l = lume(lume_a_dove, lume_a) + lume(lume_b_dove, lume_b) + lume(lume_c_dove, lume_c);
	// dalle fessure esce la luce piena, il cartone attorno la lascia passare appena, le pieghe del film la raccolgono
	EMISSION = l * (fessura * 1.0 + vicino_f * 0.22 + piega * 0.05 + 0.012) * mix(0.6, 1.0, g);
}
