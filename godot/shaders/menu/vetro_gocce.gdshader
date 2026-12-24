// Il vetro fra te e lei, sopra il pelo dell'acqua: gocce ferme, minute, e poche gocce grosse che colano lasciando la
// scia. Un passaggio solo sullo schermo, sotto le voci. Condensa, disegno e crepa stanno in vetro_menu.gdshader.
shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
/** Dove il pelo tocca il vetro (frazione dello schermo, al centro) e quanto pende. */
uniform float pelo = 0.8;
uniform float pende = 0.0;
uniform float quante = 1.0;
/** 0..1: l'acqua che cola dopo l'emersione. */
uniform float colata = 0.0;

float h1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// (spostamento, maschera) delle gocce ferme di una griglia
vec3 ferme(vec2 p, float soglia, float seme) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	if (h1(c + seme) < soglia) {
		return vec3(0.0);
	}
	vec2 o = (vec2(h1(c + seme + 3.7), h1(c + seme + 9.1)) - 0.5) * 0.55;
	float r = mix(0.05, 0.20, pow(h1(c + seme + 5.3), 3.0));
	vec2 d = (f - o) / r;
	d.x += sin(d.y * 2.0 + h1(c) * 6.0) * 0.15;
	float l = length(d);
	float m = smoothstep(1.0, 0.75, l);
	return vec3(d * m, m);
}
// una goccia che cola in ogni colonna, con la scia di goccioline
vec3 colano(vec2 p, float t, float soglia, float seme) {
	float col = floor(p.x);
	float ra = h1(vec2(col, seme));
	if (ra < soglia) {
		return vec3(0.0);
	}
	float v = 0.05 + 0.10 * h1(vec2(col, seme + 2.0));
	float giro = t * v + ra * 7.0;
	float n = floor(giro);
	float s = fract(giro);
	// si ferma e riparte
	s = s + sin(s * 18.0) * 0.022 + sin(s * 7.0) * 0.03;
	float x = (h1(vec2(col, n + seme)) - 0.5) * 0.5 + sin(p.y * 1.7 + ra * 20.0) * 0.06;
	float y = s * 1.25 - 0.1;
	vec2 d = vec2(fract(p.x) - 0.5 - x, 0.0);
	vec2 g = vec2(d.x / 0.13, (p.y - y) / 0.020);
	g.y *= g.y < 0.0 ? 0.6 : 1.0;
	float m = smoothstep(1.0, 0.7, length(g));
	vec3 r = vec3(g * m, m);
	float sopra = step(p.y, y) * smoothstep(y - 0.40, y, p.y);
	float scia = smoothstep(0.07, 0.02, abs(d.x)) * sopra * 0.35;
	r.x += d.x / 0.07 * scia;
	r.z = max(r.z, scia * 0.5);
	return r;
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float linea = pelo + pende * (uv.x - 0.5);
	float aria = smoothstep(linea + 0.005, linea - 0.03, uv.y);
	vec2 q = uv * vec2(asp, 1.0);
	vec3 g = ferme(q * 26.0, 1.0 - 0.10 * quante, 1.0);
	g += ferme(q * 58.0 + 3.3, 1.0 - 0.14 * quante, 7.0) * 0.6;
	g += colano(vec2(q.x * 11.0, uv.y), TIME, 1.0 - 0.28 * quante, 4.0);
	vec2 off = -g.xy * 0.011;
	float vela = 0.0;
	if (colata > 0.001) {
		// il velo d'acqua che scende dal vetro dopo l'emersione
		float bordo = 1.15 - colata * 1.3;
		vela = smoothstep(bordo - 0.25, bordo + 0.1, uv.y) * colata;
		off += vec2(sin(uv.x * 60.0 + uv.y * 9.0) + sin(uv.x * 23.0 - TIME * 3.0), cos(uv.y * 14.0 - TIME * 9.0)) * 0.010 * vela;
	}
	float m = clamp(g.z, 0.0, 1.0) * aria;
	off *= max(aria, vela);
	vec3 c = textureLod(schermo, clamp(uv + off, vec2(0.001), vec2(0.999)), m * 1.5 + vela * 1.5).rgb;
	// il bordo in basso della goccia prende la luce di quello che ha sopra, quello in alto è scuro
	c *= 1.0 - m * 0.35 * smoothstep(0.2, -0.9, g.y);
	c += textureLod(schermo, vec2(uv.x, uv.y * 0.6), 6.0).rgb * m * smoothstep(0.2, 0.9, g.y) * 0.9;
	COLOR = vec4(c, 1.0);
}
