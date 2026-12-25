shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Il muro delle notti: una tacca per notte, a gruppi di cinque, graffiate nella vernice. Una griglia di gruppi storti, uno shader solo.
// L'ultima è di stasera, a pastello arancione.
uniform int notti = 10726;
uniform vec2 griglia = vec2(130.0, 17.0);     // gruppi in largo e in alto
uniform vec2 misura = vec2(15.0, 1.3);        // metri
varying vec2 metri;
float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float morbido(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(caso(i), caso(i + vec2(1, 0)), f.x), mix(caso(i + vec2(0, 1)), caso(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { metri = UV * misura; }
// distanza dal segno a..b, con la mano che trema
float segno(vec2 p, vec2 a, vec2 b, float s) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	vec2 q = a + d * t + vec2(morbido(vec2(t * 3.0, s)) - 0.5, 0.0) * 0.05;
	float l = 0.030 * (0.55 + 0.75 * caso(vec2(s, 2.0))) * (1.0 - 0.45 * t);
	return 1.0 - smoothstep(l * 0.55, l, length(p - q));
}
void fragment() {
	vec2 c = UV * griglia;
	c.x += 0.35 * (morbido(vec2(c.x * 0.13, floor(c.y))) - 0.5);
	vec2 id = floor(c);
	vec2 p = fract(c);
	// si comincia in basso a sinistra, una colonna per volta: ogni colonna è un'altezza di bambino
	int gruppo = int(id.x) * int(griglia.y) + int(griglia.y) - 1 - int(id.y);
	int prime = gruppo * 5;
	float h = caso(id);
	p = (p - 0.5) * (1.12 + 0.22 * h) + 0.5 + (vec2(caso(id + 3.0), caso(id + 7.0)) - 0.5) * 0.12;
	float gira = (caso(id + 11.0) - 0.5) * 0.26;
	p = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * (p - 0.5) + 0.5;
	p.x *= 1.35; p.x -= 0.16;
	float inciso = 0.0, fresco = 0.0;
	for (int i = 0; i < 5; i++) {
		int n = prime + i + 1;
		if (n > notti) break;
		float s = float(n);
		float alto = 0.10 + 0.10 * caso(vec2(s, 5.0));
		float m = i < 4 ? segno(p, vec2(0.18 + 0.20 * float(i), alto), vec2(0.18 + 0.20 * float(i) + 0.05 * (caso(vec2(s, 1.0)) - 0.5), 0.86 - 0.08 * caso(vec2(s, 9.0))), s)
			: segno(p, vec2(0.02, 0.74), vec2(0.96, 0.22), s);
		if (n == notti) fresco = max(fresco, m); else inciso = max(inciso, m);
	}
	// da lontano la griglia non sfarfalla: diventa un grigio
	float px = max(fwidth(c.x), fwidth(c.y));
	inciso = mix(inciso, 0.16 * step(float(prime), float(notti)), smoothstep(0.22, 0.6, px));
	float eta = float(prime) / float(max(notti, 1));
	float grana = 0.65 + 0.5 * morbido(metri * 420.0);
	// le più vecchie hanno preso la ruggine, le ultime sono metallo chiaro
	vec3 vecchia = mix(vec3(0.16, 0.075, 0.035), vec3(0.42, 0.42, 0.40), smoothstep(0.35, 0.98, eta + 0.25 * (h - 0.5)));
	ALBEDO = mix(vecchia * grana, vec3(0.80, 0.27, 0.035) * grana, fresco);
	METALLIC = 0.55 * (1.0 - fresco) * eta;
	ROUGHNESS = mix(0.62, 0.42, eta);
	ALPHA = clamp(max(inciso * 0.90, fresco * grana), 0.0, 1.0);
	vec2 g = vec2(dFdx(inciso), dFdy(inciso));
	NORMAL = normalize(NORMAL - vec3(g.x, -g.y, 0.0) * 0.9 * (1.0 - smoothstep(0.1, 0.3, px)));
}
