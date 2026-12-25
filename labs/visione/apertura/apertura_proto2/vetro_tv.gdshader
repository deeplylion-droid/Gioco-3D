// Il vetro del televisore spento: quello che c'è alle tue spalle, la polvere, la manina, il fiato di chi ti sta sopra.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D riflesso : source_color, filter_linear, repeat_disable;
uniform float bagliore = 0.0;       // il fosforo che muore dopo lo spegnimento
uniform float fiato = 0.0;          // la condensa: 0 niente, 1 piena
uniform vec2 fiato_centro = vec2(0.55, 0.42);
uniform float polvere = 1.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1) * 0.25 + vn(p * 4.3) * 0.15 + vn(p * 8.7) * 0.1; }
float capsula(vec2 p, vec2 a, vec2 b, float r) { vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r; }
float manina(vec2 p) {   // in unita' di 8 cm
	float d = length(p * vec2(1.0, 0.92)) - 0.30;
	d = min(d, capsula(p, vec2(-0.20, 0.24), vec2(-0.27, 0.56), 0.062));
	d = min(d, capsula(p, vec2(-0.07, 0.28), vec2(-0.09, 0.68), 0.066));
	d = min(d, capsula(p, vec2(0.07, 0.28), vec2(0.09, 0.66), 0.064));
	d = min(d, capsula(p, vec2(0.20, 0.22), vec2(0.27, 0.52), 0.058));
	d = min(d, capsula(p, vec2(0.24, -0.06), vec2(0.50, 0.14), 0.066));
	return d; }
void vertex() { vec2 c = UV - 0.5; VERTEX.y -= dot(c, c) * 0.035; }
void fragment() {
	vec2 c = UV - 0.5;
	vec2 uv = 0.5 + c * (1.0 + 0.55 * dot(c, c));
	uv.x = 1.0 - uv.x;                                   // allo specchio
	float appanna = fiato * smoothstep(0.42, 0.0, length((UV - fiato_centro) * vec2(1.33, 1.0)) + (fbm(UV * 9.0) - 0.5) * 0.22);
	float sf = 0.0015 + 0.020 * appanna;
	vec3 r = vec3(0.0);
	for (int i = 0; i < 9; i++) { float a = float(i) * 2.399; r += textureLod(riflesso, uv + vec2(cos(a), sin(a)) * sf * sqrt(float(i) / 9.0), 0.0).rgb; }
	r /= 9.0;
	float bordo = smoothstep(0.80, 0.30, length(c * vec2(1.0, 1.15)));
	float d = manina((UV - vec2(0.30, 0.62)) * vec2(3.5, -2.6) * mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)));
	float impronta = smoothstep(0.02, -0.02, d) * (0.45 + 0.55 * vn(UV * 160.0)) * smoothstep(0.0, 0.10, abs(d) + 0.03);
	float pulv = fbm(UV * vec2(40.0, 30.0)) * 0.6 + step(0.985, h2(floor(UV * vec2(420.0, 315.0)))) * 0.7;
	vec3 luce = vec3(dot(r, vec3(0.33)));
	vec3 col = r * (0.62 + 0.25 * bordo);
	col += (luce * 0.35 + vec3(0.006, 0.007, 0.008)) * (pulv * 0.35 * polvere + impronta * 0.9);
	col = mix(col, vec3(0.030, 0.026, 0.028) + luce * vec3(0.75, 0.62, 0.62) + r * 0.25, appanna * 0.75);
	col += vec3(0.10, 0.16, 0.15) * bagliore * bordo;
	ALBEDO = col * bordo + vec3(0.004, 0.005, 0.006);
}
