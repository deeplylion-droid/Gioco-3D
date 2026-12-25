// Il corpetto di lei: i brandelli della giacca arancione, marci d'acqua, e sopra i nastri rossi incrociati. Copre sempre il
// petto (tools/blender/medusa_corpetto.py). UV = angolo dal davanti (radianti), altezza (m): da lì i nastri, le cuciture, le pieghe.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "medusa_vivo.gdshaderinc"
uniform vec3 stoffa : source_color = vec3(0.50, 0.17, 0.07);
uniform vec3 nastro : source_color = vec3(0.56, 0.02, 0.07);
varying vec3 r;
varying float orlo;
varying float occ;

void vertex() {
	r = CUSTOM0.xyz;
	orlo = CUSTOM1.x;
	occ = CUSTOM1.y;
}

// un nastro che gira intorno al busto incrociandosi davanti: distanza dal suo centro in mezze larghezze (con segno)
float striscia(vec2 q, float yc, float alto, float verso, float mezza) {
	float t = q.x;
	float y = yc + verso * alto * sin(2.0 * t) * mix(1.0, 0.6, step(1.5708, abs(t)));
	float pendio = verso * alto * 2.0 * cos(2.0 * t) / 0.20;              // (il busto ha ~20 cm di raggio)
	return (q.y - y) / sqrt(1.0 + pendio * pendio) / mezza;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float vicino = 1.0 - smoothstep(2.4, 5.5, length(VERTEX));
	vec3 t1 = texture(trama, r * 2.1 + 0.13).rgb;
	vec3 t2 = texture(trama, r * 7.3 + 0.41).rgb;
	// --- la stoffa: trama a spina, pieghe tirate verso i nastri, sale e alga lungo l'orlo sfilacciato
	float filo = sin(r.y * 1900.0 + sin(UV.x * 160.0) * 1.2) * 0.5 + 0.5;
	float px = max(length(dFdx(r)), length(dFdy(r)));                   // m per pixel: quello che non ci sta si spegne, se no luccica a puntini
	float nitido = 1.0 - smoothstep(0.0003, 0.0009, px);
	float grosso = 1.0 - smoothstep(0.0012, 0.0050, px);
	filo = mix(0.5, filo, nitido);
	float piega = sin(UV.y * 95.0 + 5.0 * sin(UV.x * 2.0) + 7.0 * t1.b) * 0.5 + 0.5;
	float cucitura = exp(-pow((abs(UV.x) - 0.62 - 0.02 * sin(UV.y * 40.0)) * 0.20 / 0.0022, 2.0));
	float punto = cucitura * step(0.45, fract(UV.y * 90.0));
	vec3 col = stoffa * mix(0.55, 1.15, t1.b) * mix(0.80, 1.05, filo) * mix(0.72, 1.0, piega);
	col = mix(col, vec3(0.62, 0.55, 0.42), 0.6 * punto * vicino);
	col *= mix(0.45, 1.0, smoothstep(0.0, 0.07, orlo));
	float ruvido = mix(0.85, 0.52, bagnato) + 0.15 * (t2.b - 0.5);
	float h = 0.0022 * piega + 0.00025 * filo * nitido - 0.0010 * cucitura + 0.0014 * punto;
	// --- i nastri: due coppie, larghi 5 e 4 cm; sopra l'uno, sotto l'altro, con l'ombra di uno sull'altro
	float sopra = 0.0;
	float satina = 0.0;
	for (int i = 0; i < 4; i++) {
		float bassa = float(i / 2);
		float verso = float(i % 2) * 2.0 - 1.0;
		float d = striscia(UV, mix(3.215, 3.035, bassa), mix(0.115, 0.085, bassa), verso, mix(0.030, 0.024, bassa));
		d += 0.10 * (t2.b - 0.5);
		float aa = max(fwidth(d), 0.02);
		float dentro = 1.0 - smoothstep(1.0 - aa, 1.0, abs(d));
		float ombra = 1.0 - smoothstep(1.0, 1.35, abs(d));
		col *= 1.0 - 0.55 * ombra * (1.0 - dentro);
		float grinza = sin(d * 7.0 + 3.0 * sin(UV.x * 9.0 + bassa)) * 0.5 + 0.5;
		vec3 c = nastro * mix(0.55, 1.10, grinza) * mix(0.75, 1.1, t1.b) * mix(1.0, 0.6, smoothstep(0.80, 0.97, abs(d)));
		col = mix(col, c, dentro);
		h = mix(h, 0.0045 * sqrt(max(1.0 - pow(abs(d), 6.0), 0.0)) + 0.0009 * grinza + 0.0015 * verso, dentro);
		sopra = max(sopra, dentro);
	}
	satina = sopra;
	NORMAL = normalize(mix(n, rilievo(n, VERTEX, h * mix(0.25, 1.0, vicino)), grosso));
	float buio = 1.0 - scurisci;
	float b = battito(length(r - CUORE));
	ALBEDO = col * buio * mix(0.60, 1.0, smoothstep(0.0, 0.7, occ));
	AO = smoothstep(0.0, 0.75, occ);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(mix(ruvido, 0.38, satina) + 0.25 * (1.0 - grosso), 0.1, 1.0);
	SPECULAR = mix(0.30, 0.5, satina) * buio;
	// la luce della campana sale attraverso la stoffa, più sotto che sopra
	EMISSION = lei_rosa * vec3(1.0, 0.45, 0.7) * luce * (0.30 + 0.8 * b) * exp(-max(r.y - 2.80, 0.0) / 0.10) * 0.30 * mix(1.0, 0.5, satina) * buio;
	BACKLIGHT = lei_rosa * 0.10 * buio;
}
