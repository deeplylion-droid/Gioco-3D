// Una goccia sugli occhi del giocatore (terza stesura, quella buona): un quadrato piccolo per goccia, in un MultiMesh 2D.
// Si paga solo dove c'e' una goccia. Dentro, la scena si vede intera, capovolta e piccola, come nell'acqua vera.
// INSTANCE_CUSTOM: x raggio (altezze di schermo), y lunghezza della scia (in raggi), z quanto c'e' (0-1), w seme
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
varying vec2 q;       // coordinate in raggi: y lungo la corsa (0 = centro della goccia, negativo = scia)
varying flat vec4 dati;
varying flat vec2 asse;
void vertex() {
	dati = INSTANCE_CUSTOM;
	vec2 u = UV * 2.0 - 1.0;            // -1..1
	float dietro = 1.3 + dati.y;
	q = vec2(u.x * 1.3, mix(-dietro, 1.3, UV.y));
	VERTEX = vec2(q.x, q.y);            // la scala (raggio in pixel) e il verso li da' la trasformazione dell'istanza
	asse = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy);
}
void fragment() {
	float r = dati.x;
	float corsa = clamp(dati.y / 4.0, 0.0, 1.0);
	vec2 p = q;
	p.y = p.y > 0.0 ? p.y : p.y / (1.0 + 0.7 * corsa);
	p.x *= 1.0 + 0.35 * corsa * clamp(-p.y, 0.0, 1.0);
	float ang = atan(p.y, p.x);
	float bordo = 1.0 + 0.05 * sin(2.0 * ang + dati.w * 9.0) + 0.03 * sin(3.0 * ang + dati.w * 5.0);
	float e = length(p) / bordo;
	float aa = fwidth(e) * 1.5;
	float corpo = 1.0 - smoothstep(1.0 - aa, 1.0, e);
	// la scia: un velo che si stringe e si asciuga
	float u = clamp(-q.y / max(dati.y, 0.01), 0.0, 1.0);
	float ls = mix(0.8, 0.12, sqrt(u));
	float scia = q.y < 0.0 ? (1.0 - smoothstep(ls * 0.4, ls, abs(q.x))) * (1.0 - u) * step(0.05, dati.y) : 0.0;
	scia *= 1.0 - corpo;
	// la normale nello spazio dello schermo
	vec2 lato = vec2(asse.y, -asse.x);
	vec2 n = lato * p.x + asse * p.y;
	vec2 A = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);   // altezze -> UV
	vec2 off = -n * A * 0.30 * (0.55 + 0.45 * e * e) * corpo + (vec2(0.5) - SCREEN_UV) * 0.18 * corpo + lato * A * q.x * r * 1.1 * scia;
	vec3 c = texture(schermo, SCREEN_UV + off).rgb;
	float su = clamp(0.75 - n.y * 0.6, 0.0, 1.0) * smoothstep(0.5, 0.96, e) * corpo;
	float giu = clamp(n.y * 0.9 + 0.15, 0.0, 1.0) * smoothstep(0.62, 0.9, e) * corpo;
	c *= 1.0 + 0.2 * corpo - 0.55 * su;
	c += giu * (c * 1.2 + 0.035);
	c += scia * c * 0.12;
	COLOR = vec4(c, max(corpo, scia * 0.9) * dati.z);
}
