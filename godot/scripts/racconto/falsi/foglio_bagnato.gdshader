shader_type spatial;
render_mode cull_disabled;
// Un foglio appeso che si può bagnare. La cera non si scioglie: il foglio vero resta com'è, solo più lucido. La bava sì: cola, il
// sorriso per primo, e lascia righe lunghe. Con stacco il foglio si scolla da un angolo, si arriccia e cade: sotto ce n'è un altro.
uniform sampler2D carta : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D inchiostro : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D aggiunta : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cola : hint_range(0.0, 1.0) = 0.0;
uniform float bagnato : hint_range(0.0, 1.0) = 0.0;
uniform float stacco : hint_range(0.0, 1.0) = 0.0;
uniform float apparsa : hint_range(0.0, 1.0) = 0.0;
uniform float emissione = 0.12;
uniform vec2 misura = vec2(0.297, 0.42);
uniform float caduta = 1.1;
float caso(float x) { return fract(sin(x * 91.7) * 43758.5453); }
float morbido(float x) { float i = floor(x); return mix(caso(i), caso(i + 1.0), smoothstep(0.0, 1.0, x - i)); }
void vertex() {
	// prima si scolla (l'angolo in alto a destra si arriccia), poi scivola giù e si posa di piatto contro il battiscopa
	float a = smoothstep(0.0, 0.55, stacco);
	float b = smoothstep(0.45, 1.0, stacco);
	float d = clamp(dot(vec2(UV.x, 1.0 - UV.y), normalize(vec2(0.55, 1.0))) / 1.35, 0.0, 1.0);
	float piega = max(0.0, d - (1.0 - a * 1.05)) * misura.y * 1.35;
	float r = 0.045;
	float g = min(piega / r, 3.6);
	vec2 via = normalize(vec2(0.55, 1.0));
	VERTEX.xy -= via * (piega - r * sin(g)) * step(0.0001, piega);
	VERTEX.z += r * (1.0 - cos(g)) * step(0.0001, piega);
	NORMAL = normalize(vec3(via * sin(g), cos(g)));
	VERTEX.y -= b * b * caduta;
	VERTEX.z += 0.10 * sin(b * 3.14159) + 0.012 * b;
	VERTEX.x += 0.05 * sin(b * 7.0) * (1.0 - b);
}
vec4 colata(sampler2D t, vec2 uv, float k) {
	// ogni colonna cola per conto suo: qualcuna corre, qualcuna resta
	float col = morbido(uv.x * 34.0) * 0.6 + morbido(uv.x * 11.0 + 5.0) * 0.4;
	float corre = pow(col, 2.2) * 1.15 + 0.05;
	float giu = k * corre * 0.62;
	vec4 fermo = texture(t, uv);
	vec4 s = fermo;
	s.rgb *= s.a;
	float peso = 1.0;
	for (int i = 1; i <= 14; i++) {
		float f = float(i) / 14.0;
		vec4 c = texture(t, uv - vec2(0.010 * (morbido(uv.y * 5.0 + uv.x * 30.0) - 0.5) * k, giu * f));
		float w = (1.0 - 0.62 * f);
		s += vec4(c.rgb * c.a, c.a) * w;
		peso += w;
	}
	float a = clamp(s.a / peso * mix(1.0, 3.6, k), 0.0, 1.0);
	vec4 colato = vec4(s.rgb / max(s.a, 0.001), a * mix(1.0, 0.72, k));
	return mix(fermo, colato, smoothstep(0.0, 0.10, k));
}
void fragment() {
	vec4 i = cola > 0.0 ? colata(inchiostro, UV, cola) : texture(inchiostro, UV);
	vec4 g = cola > 0.0 ? colata(aggiunta, UV, cola) : texture(aggiunta, UV);
	g.a *= apparsa;
	vec3 p = texture(carta, UV).rgb;
	// la bava sciolta tinge la carta di rosa
	p = mix(p, p * vec3(1.0, 0.80, 0.88), cola * 0.75);
	vec3 c = mix(p, i.rgb, i.a);
	c = mix(c, g.rgb, g.a);
	bool dietro = !FRONT_FACING;
	ALBEDO = dietro ? texture(carta, vec2(1.0 - UV.x, UV.y)).rgb * 0.82 : c;
	if (dietro) NORMAL = -NORMAL;
	float gocce = morbido(UV.x * 160.0) * morbido(UV.y * 90.0 + UV.x * 40.0);
	ROUGHNESS = mix(0.88, 0.22 + 0.25 * gocce, bagnato);
	SPECULAR = 0.45;
	EMISSION = ALBEDO * emissione;
}
