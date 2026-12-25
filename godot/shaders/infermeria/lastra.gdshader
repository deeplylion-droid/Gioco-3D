// Una lastra ai raggi X sullo schermo del negatoscopio: la pellicola scura davanti alla luce. Con `colonne` > 1 la
// texture è una striscia di fotogrammi (il torace con la medusa che pulsa), sfumati uno nell'altro.
shader_type spatial;
render_mode blend_mix, cull_back, shadows_disabled;

uniform sampler2D lastra : filter_linear_mipmap;
uniform float colonne = 1.0;
uniform float righe = 1.0;
uniform float fps = 9.0;
/** Lo schermo dietro (0 spento, 1 acceso). */
uniform float acceso = 0.0;
uniform vec3 tinta : source_color = vec3(0.74, 0.88, 1.0);
uniform float energia = 1.6;
/** Bagnata: qualche goccia che cola (la lastra della tua mano). */
uniform float bagnata = 0.0;

float leggi(vec2 uv, float k) {
	float c = mod(k, colonne);
	float r = floor(k / colonne);
	vec2 q = (clamp(uv, vec2(0.004), vec2(0.996)) + vec2(c, r)) / vec2(colonne, righe);
	return texture(lastra, q).r;
}

void fragment() {
	float tot = colonne * righe;
	vec2 uv = UV;
	float goccia = 0.0;
	if (bagnata > 0.0) {
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			float x = 0.12 + 0.19 * f + 0.03 * sin(f * 5.1);
			float y = fract(TIME * (0.035 + 0.011 * f) + f * 0.37);
			float lx = abs(uv.x - x - 0.008 * sin(uv.y * 40.0 + f));
			float scia = (1.0 - smoothstep(0.004, 0.010, lx)) * step(uv.y, y) * smoothstep(y - 0.5, y, uv.y);
			float testa = 1.0 - smoothstep(0.012, 0.022, length((uv - vec2(x, y)) * vec2(1.0, 1.25)));
			goccia = max(goccia, max(scia * 0.5, testa) * bagnata);
		}
		uv += vec2(0.0, goccia * 0.02);
	}
	float d;
	if (tot > 1.5) {
		float t = mod(TIME * fps, tot);
		float k = floor(t);
		d = mix(leggi(uv, k), leggi(uv, mod(k + 1.0, tot)), fract(t));
	} else {
		d = leggi(uv, 0.0);
	}
	ALBEDO = vec3(0.03 + d * 0.10);
	ROUGHNESS = 0.22;
	EMISSION = (pow(d, 1.25) * tinta + vec3(0.006, 0.010, 0.014)) * energia * acceso * (1.0 + goccia * 0.6);
}
