shader_type spatial;
// La tela della tenda dell'infermeria: la luce che le arriva da dietro passa, coi suoi buchi d'ombra (RicoveroInfermeria).
// Dal letto riempie lo schermo a mezzo metro: della texture del modello resta solo il colore medio (da vicino era sgranata e a toppe), la
// trama dei fili è fatta qui, in millimetri, e si scioglie da sola quando i fili diventano più piccoli di un pixel.
render_mode cull_disabled;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float passa = 0.85;
/** Il passo dei fili (m). */
uniform float filo = 0.0024;

varying vec3 v_qui;

void vertex() {
	v_qui = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float caso(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 tono = textureLod(colore, vec2(0.5), 20.0).rgb * tinta.rgb;
	vec2 q = vec2(v_qui.z + v_qui.x * 0.6, v_qui.y);
	// ordito e trama: tela semplice, un filo sopra e uno sotto
	vec2 k = q / filo;
	vec2 w = fwidth(k);
	float vede = 1.0 - smoothstep(0.35, 0.9, max(w.x, w.y));
	vec2 f = abs(fract(k) - 0.5) * 2.0;
	float sopra = mod(floor(k.x) + floor(k.y), 2.0);
	float tondo = mix(1.0 - f.x * f.x, 1.0 - f.y * f.y, sopra);
	// i fili non sono tutti uguali: qualcuno più grosso, qualche nodo; e il lavaggio ha lasciato aloni larghi
	float righe = rumore(vec2(k.x * 0.5, k.y * 0.012)) * 0.5 + rumore(vec2(k.x * 0.012, k.y * 0.5)) * 0.5;
	float aloni = rumore(q * 3.1) * 0.6 + rumore(q * 8.7 + 4.0) * 0.4;
	float t = 1.0 + (tondo - 0.62) * 0.55 * vede + (righe - 0.5) * 0.30 + (aloni - 0.5) * 0.22;
	vec3 c = tono * t;
	ALBEDO = c;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	// (fra un filo e l'altro la luce passa di più)
	BACKLIGHT = c * passa * (1.0 + (0.55 - tondo) * 0.7 * vede);
}
