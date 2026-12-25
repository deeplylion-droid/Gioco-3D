// La lama d'acqua della grande onda: scavalca il bordo della piscina, corre sul pavimento, si ferma e si ritira lasciando
// lucido. UV.y: 0 al bordo della piscina, 1 in fondo alla corsa. Nella lama che torna, una volta, c'è una mano.
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec2 misure = vec2(8.0, 6.5);
uniform float fronte = 0.0;       // dov'è arrivata l'acqua (m)
uniform float massimo = 0.0;      // fin dove è arrivata (m): da lì in qua è bagnato
uniform float bagnato = 0.0;      // quanto è ancora lucido
uniform float mano = 0.0;
uniform vec2 mano_dove = vec2(0.0, 2.0);
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying vec2 v_p;
varying float v_f;

// Il contorno: una lingua che ai lati torna al bordo della piscina, a lobi larghi, con lobi più piccoli e l'orlo mosso.
float bordo(float x, float lungo) {
	float a = min(abs(x) / (misure.x * 0.5), 1.0);
	float lingua = 1.0 - a * a * a * a;
	float lobi = 0.86 + 0.14 * sin(x * 0.9 + 1.0);
	float mosso = 0.75 * (nave_fbm3(vec2(x * 0.75, lungo * 0.22)) - 0.5) + 0.30 * (nave_fbm3(vec2(x * 2.3 + 9.0, lungo * 0.5)) - 0.5)
			+ 0.09 * (nave_fbm3(vec2(x * 9.0, lungo * 1.3)) - 0.5);
	return lungo * lobi * lingua + mosso * smoothstep(0.0, 1.0, lungo) * lingua;
}
// bolle: 1 sul filo fra una e l'altra, 0 in mezzo (due reti di rumore sovrapposte: niente griglie)
float bolle(vec2 p) {
	float a = abs(nave_fbm3(p) - 0.5);
	float b = abs(nave_fbm3(p * 1.9 + 7.3) - 0.5);
	return max(smoothstep(0.075, 0.015, a), 0.8 * smoothstep(0.06, 0.012, b));
}
float capsula(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
// una mano piccola, aperta (m)
float forma_mano(vec2 p) {
	float d = capsula(p, vec2(0.0, -0.02), vec2(0.0, 0.03), 0.045);
	d = min(d, capsula(p, vec2(-0.035, 0.05), vec2(-0.055, 0.13), 0.011));
	d = min(d, capsula(p, vec2(-0.012, 0.06), vec2(-0.018, 0.155), 0.012));
	d = min(d, capsula(p, vec2(0.013, 0.06), vec2(0.018, 0.15), 0.012));
	d = min(d, capsula(p, vec2(0.036, 0.05), vec2(0.052, 0.12), 0.010));
	d = min(d, capsula(p, vec2(0.04, -0.01), vec2(0.095, 0.045), 0.013));
	d = min(d, capsula(p, vec2(0.0, -0.06), vec2(0.01, -0.34), 0.024));
	return d;
}
void vertex() {
	v_p = vec2((UV.x - 0.5) * misure.x, UV.y * misure.y);
	float f = bordo(v_p.x, fronte);
	v_f = f;
	// il labbro è alto quattro dita, dietro è un velo
	float dietro = f - v_p.y;
	VERTEX.y += smoothstep(-0.05, 0.12, dietro) * (0.012 + 0.05 * exp(-max(dietro - 0.15, 0.0) * 2.2)) * smoothstep(0.0, 0.6, fronte);
}
void fragment() {
	float t = nave_moto.w;
	float f = bordo(v_p.x, fronte);
	// (la distanza vera dal contorno: sui fianchi della lingua, che scendono ripidi, in verticale l'orlo si assottigliava)
	float pende = (bordo(v_p.x + 0.12, fronte) - f) / 0.12;
	float dietro = (f - v_p.y) / sqrt(1.0 + pende * pende);
	float px = fwidth(v_p.x) + fwidth(v_p.y);
	float c_e = step(0.02, fronte);
	float acqua = smoothstep(0.0, 0.02 + px, dietro) * c_e;
	float fm = bordo(v_p.x, massimo);
	float pende_m = (bordo(v_p.x + 0.12, massimo) - fm) / 0.12;
	float arrivo = (fm - v_p.y) / sqrt(1.0 + pende_m * pende_m);
	float umido = smoothstep(0.0, 0.10, arrivo) * bagnato;
	// il disegno viaggia con l'acqua, stirato nel verso della corsa
	vec2 corre = vec2(v_p.x, v_p.y - fronte * 0.85);
	float torna = smoothstep(massimo - 0.02, massimo - 0.5, fronte) * step(1.0, massimo);
	// 1. l'orlo: continuo, spesso da una mano a due, pieno davanti e mangiato dalle bolle solo dietro
	float spesso = (0.13 + 0.24 * nave_fbm3(vec2(v_p.x * 1.6 + 3.0, fronte * 0.35))) * mix(1.0, 0.42, torna);
	float dentro = dietro / spesso;
	float rete = bolle(corre * vec2(13.0, 10.0));
	float orlo = smoothstep(1.25, 0.55, dentro + 0.55 * (1.0 - rete) * smoothstep(0.3, 1.0, dentro)) * acqua;
	// 2. dietro: pochi fili di schiuma che si allungano e si perdono in mezzo metro
	float fili = bolle(corre * vec2(6.5, 2.6) + 4.0) * smoothstep(0.50, 0.68, nave_fbm3(corre * vec2(2.4, 1.1) + 11.0));
	fili *= exp(-max(dietro - spesso, 0.0) * 1.7) * acqua * 0.6;
	// 3. dove si è fermata resta una riga sottile, che si asciuga per prima
	float r1 = nave_fbm3(v_p * 3.1 + 2.0);
	float riga = smoothstep(0.02 + 0.10 * r1, 0.0, abs(arrivo - 0.05 - 0.14 * (nave_fbm3(v_p * 5.0) - 0.5))) * smoothstep(0.36, 0.62, r1)
			* (0.4 + 0.6 * bolle(v_p * 15.0)) * torna * bagnato * bagnato * 0.4;
	float schiuma = max(max(orlo, fili), riga);
	// l'acqua: onde larghe che allungano le lampade; l'orlo è un gradino che guarda avanti, la schiuma è ruvida
	float e = 0.04;
	vec2 q = corre * vec2(2.2, 3.4);
	float n0 = nave_fbm3(q + t * 0.5);
	vec2 pend = vec2(nave_fbm3(q + vec2(e, 0.0) + t * 0.5) - n0, nave_fbm3(q + vec2(0.0, e) + t * 0.5) - n0) / e * mix(0.012, 0.17, acqua);
	float g0 = nave_fbm3(corre * 24.0);
	pend += vec2(nave_fbm3(corre * 24.0 + vec2(0.3, 0.0)) - g0, nave_fbm3(corre * 24.0 + vec2(0.0, 0.3)) - g0) * 1.6 * schiuma;
	pend.y -= mix(0.7, 0.2, schiuma) * smoothstep(1.0, 0.1, dentro) * acqua * (1.0 - torna);   // (di più voltava la schiuma via dalla luce)
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(-pend.x, 1.0, -pend.y)), 0.0)).xyz);
	float m = smoothstep(0.012, -0.004, forma_mano(v_p - mano_dove + pend * 0.16)) * mano * acqua;
	vec3 bianco = vec3(0.60, 0.66, 0.68) * (0.55 + 0.6 * g0);
	ALBEDO = mix(mix(vec3(0.008, 0.018, 0.020), bianco, schiuma), vec3(0.30, 0.33, 0.32), m * 0.8);
	// le lampade specchiate: i riflessi dello schermo sui trasparenti non ci sono, quindi si guarda dove cade il raggio a 18 m
	vec3 su = normalize((VIEW_MATRIX * vec4(pend.x * -0.22, 1.0, pend.y * -0.22, 0.0)).xyz);
	vec3 r = reflect(-VIEW, su);
	vec4 c = PROJECTION_MATRIX * vec4(VERTEX + r * 18.0, 1.0);
	vec2 dove = c.xy / max(c.w, 0.01) * 0.5 + 0.5;
	float fresnel = mix(0.10, 1.0, pow(1.0 - clamp(dot(VIEW, su), 0.0, 1.0), 3.0));
	vec3 specchio = vec3(0.0);
	for (int k = 0; k < 6; k++) {   // le increspature allungano ogni lampada in una striscia verso chi guarda
		vec2 d = dove + vec2(0.0, 0.055 * float(k));
		vec2 b2 = smoothstep(vec2(0.0), vec2(0.08), d) * smoothstep(vec2(1.0), vec2(0.92), d);
		specchio += min(textureLod(schermo, d, 2.5).rgb, vec3(3.0)) * b2.x * b2.y * exp(-0.35 * float(k));
	}
	specchio *= step(0.0, c.w) * fresnel * (1.0 - schiuma) * max(acqua, umido * 0.7);
	EMISSION = bianco * schiuma * 0.03 + specchio * 1.1;   // (nell'ombra l'orlo si spezzava: un filo di chiaro, sotto la soglia del bagliore)
	// il velo è sottile: guardando in giù si vede il pavimento, di taglio specchia le lampade in strisce lunghe
	ROUGHNESS = mix(mix(0.30, 0.36, acqua), 0.7, schiuma);
	SPECULAR = mix(0.5, 0.4, schiuma);
	float taglio = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.0, 1.0), 2.0);
	ALPHA = max(max(acqua * mix(0.40, 0.80, taglio), umido * mix(0.16, 0.34, taglio)), max(schiuma * 0.95, m * 0.6));
}
