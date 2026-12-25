shader_type spatial;
// Il mare che entra dal vetro: si specchia nel canale e nelle pozze delle banchine, e nel lampo le ombre delle costole
// corrono sul pavimento. Un velo che si somma, un dito sopra il pavimento: nessuna luce in piu', il muro non si alza.
// UV: x di lato dall'asse (m), y la strada (m). COLOR.rgb: la direzione della strada (0..1). UV2.x: 0 acqua, 1 banchina.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform int passi = 5;
uniform float muro = 6.3;
global uniform vec4 lei_mare;
varying vec3 wp;
varying vec3 avanti;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	avanti = COLOR.rgb * 2.0 - 1.0;
}
// quanto passa fra le costole guardando dal punto lungo r
float costole(vec3 r, vec3 d, vec3 de, float u, float s, float morbido) {
	float rl = dot(r, de);
	float t = min((rl > 0.0 ? muro - u : muro + u) / max(abs(rl), 1e-3), 6.6 / max(r.y, 0.05));
	float q = abs(fract((s + dot(r, d) * t) / 3.0 + 0.5) - 0.5) * 3.0;
	float alto = r.y * t;
	return smoothstep(0.07, 0.07 + morbido, q) * smoothstep(0.7, 0.9, alto);
}
void fragment() {
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 v = normalize(o - wp);
	vec3 d = normalize(vec3(avanti.x, 0.0, avanti.z));
	vec3 de = vec3(-d.z, 0.0, d.x);
	float t = nave_moto.w;
	vec2 p = wp.xz;
	bool acqua = UV2.x < 0.5;
	vec2 g;
	float bagnato = 1.0;
	if (acqua) {
		g = vec2(cos(p.x * 1.3 + t * 0.9 + sin(p.y * 0.7)), cos(p.y * 1.6 - t * 1.1)) * 0.020
				+ vec2(cos((p.x + p.y) * 4.3 + t * 1.9), sin((p.x - p.y) * 3.7 - t * 1.6)) * 0.014
				+ vec2(nave_rumore(p * 7.0 + t * 0.8) - 0.5, nave_rumore(p * 7.0 - t * 0.7 + 9.0) - 0.5) * 0.05;
	} else {
		float pozza = nave_fbm3(p * 0.8);
		bagnato = 0.10 + 0.90 * smoothstep(0.46, 0.60, pozza);
		vec2 f = abs(fract(p / 0.6) - 0.5);
		bagnato *= 1.0 - 0.6 * smoothstep(0.482, 0.492, max(f.x, f.y));
		g = (vec2(nave_rumore(p * 13.0), nave_rumore(p * 13.0 + 7.0)) - 0.5) * mix(0.16, 0.012, bagnato);
	}
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	float fr = 0.025 + 0.975 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float c = costole(r, d, de, UV.x, UV.y, 0.05);
	vec3 col = mare_dentro(wp, r, 60.0, passi, FRAGCOORD.xy) * fr * bagnato * c * (acqua ? 1.0 : 0.8);
	// lei, li' fuori, si specchia
	vec3 vl = lei_mare.xyz - wp;
	float dl = length(vl);
	vl /= max(dl, 0.01);
	col += vec3(1.0, 0.24, 0.46) * lei_mare.w * exp(-dl * 0.07) * (0.35 * fr * bagnato * pow(max(dot(r, vl), 0.0), acqua ? 34.0 : 90.0) + 0.012 * max(vl.y + 0.35, 0.0) / (1.0 + 0.03 * dl * dl)) * c;
	// un filo d'azzurro coi fasci, e il lampo con le ombre delle costole
	vec3 l = normalize(MARE_VERSO);
	float om = costole(l, d, de, UV.x, UV.y, 0.12);
	vec3 alb = acqua ? vec3(0.010, 0.030, 0.032) : vec3(0.10, 0.095, 0.085) * (0.6 + 0.7 * nave_rumore(p * 9.0));
	col += alb * mare_arriva(wp) * om * 0.30;
	ALBEDO = col;
}
