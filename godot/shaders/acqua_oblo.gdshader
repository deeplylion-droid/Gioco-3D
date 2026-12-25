shader_type spatial;
// Dietro il vetro della camera stagna: il corridoio che hai lasciato si spegne e affoga. Un quadrato solo, nessuna
// seconda stanza da disegnare. livello: 0 asciutto, 1 tutto sommerso. rosa: lei che passa (0-1 da destra a sinistra).
render_mode unshaded, cull_back, fog_disabled;
uniform float livello = 0.0;
uniform float luci = 1.0;      // le tre lampade del corridoio, da 1 (tutte) a 0
uniform float rosa = -1.0;
uniform vec3 di_lei : source_color = vec3(1.0, 0.30, 0.66);
uniform vec3 acqua : source_color = vec3(0.03, 0.14, 0.15);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// un corridoio in prospettiva: il fondo al centro, tre lampade che si avvicinano
	vec3 c = vec3(0.010, 0.013, 0.014);
	float fuga = max(abs(p.x), abs(p.y) * 0.8);
	c += vec3(0.020, 0.024, 0.024) * smoothstep(0.12, 1.0, fuga);
	for (int i = 0; i < 3; i++) {
		float d = 0.16 + 0.24 * float(i);
		float accesa = smoothstep(float(i) / 3.0, float(i) / 3.0 + 0.05, luci);
		vec2 q = p - vec2(0.0, -d * 0.95);
		float l = exp(-dot(q * vec2(1.0, 2.4), q * vec2(1.0, 2.4)) / (0.004 + 0.02 * d * d));
		c += vec3(1.0, 0.80, 0.52) * (l * 0.9 + 0.05 * smoothstep(0.7, 0.0, length(q))) * accesa;
	}
	// l'acqua che sale contro il vetro, con l'orlo chiaro
	float orlo = 1.0 - livello * 2.0 + 0.03 * sin(p.x * 5.0 + TIME * 1.7) + 0.015 * sin(p.x * 13.0 - TIME * 2.3);
	float sotto = smoothstep(orlo - 0.02, orlo + 0.02, p.y);
	c = mix(c, c * vec3(0.25, 0.7, 0.7) + acqua * (0.35 + 0.3 * (1.0 - p.y)), sotto);
	c += vec3(0.25, 0.42, 0.42) * smoothstep(0.05, 0.0, abs(p.y - orlo)) * step(0.001, livello);
	if (rosa >= 0.0) {
		vec2 q = p - vec2(1.8 - rosa * 3.6, 0.15);
		c += di_lei * exp(-dot(q, q) * 2.2) * 0.8 * sotto;
	}
	// il bordo del vetro
	c *= smoothstep(1.02, 0.82, length(p));
	ALBEDO = c;
}
