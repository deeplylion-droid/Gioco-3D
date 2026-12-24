// Il vetro fra te e lei, sopra il pelo dell'acqua: gocce minute, poche gocce grosse che colano, si fermano, si gonfiano
// e ripartono; e da dentro il fiato di lei, con la faccina fatta col dito. Un passaggio solo sullo schermo, sotto le voci.
shader_type canvas_item;
#include "res://addons/acqua/shaders/water_vetro.gdshaderinc"
global uniform float water_time;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D faccina : filter_linear_mipmap, repeat_disable;
/** Il passaggio della mano del giocatore: 1 dove ha pulito. */
uniform sampler2D pulito : filter_linear, repeat_disable, hint_default_black;
/** Dove il pelo tocca il vetro (frazione dello schermo, al centro) e quanto pende. */
uniform float pelo = 0.8;
uniform float pende = 0.0;
/** Il pelo punto per punto: il vetro ai due bordi dello schermo (mondo) e quanti metri è alto. */
uniform vec3 vetro_sx = vec3(0.0);
uniform vec3 vetro_dx = vec3(1.0, 0.0, 0.0);
uniform float vetro_alto = 0.5;
uniform float orizzonte = 0.68;
/** Quanto ingrandisce l'acqua dietro il vetro (1.33, quella vera). */
uniform float rifrazione = 1.33;
uniform float specchio = 0.75;
uniform float quante = 1.0;
/** 0..1: l'acqua che cola dopo l'emersione. */
uniform float colata = 0.0;
/** 0..1: il fiato di lei, da dove arriva, e quanto della faccina è già disegnato. */
uniform float fiato = 0.0;
uniform vec2 fiato_da = vec2(0.47, 0.47);
uniform float disegno = 0.0;
/** L'ombra della faccina dell'ultima volta. */
uniform float ombra = 0.0;
uniform vec4 posto_faccina = vec4(0.465, 0.46, 0.16, 0.284);
uniform float tempo = 0.0;

float h1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
vec3 ferme(vec2 p, float soglia, float seme) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	if (h1(c + seme) < soglia) {
		return vec3(0.0);
	}
	vec2 o = (vec2(h1(c + seme + 3.7), h1(c + seme + 9.1)) - 0.5) * 0.55;
	float r = mix(0.06, 0.24, pow(h1(c + seme + 5.3), 3.0));
	vec2 d = (f - o) / r;
	d.x += sin(d.y * 2.0 + h1(c) * 6.0) * 0.15;
	float m = smoothstep(1.0, 0.75, length(d));
	return vec3(d * m, m);
}
float scia_x(float y, float s) {
	return 0.010 * sin(y * 19.0 + s * 7.0) + 0.005 * sin(y * 47.0 + s * 3.0) + 0.018 * sin(y * 5.0 + s * 13.0);
}
// Una goccia vera che cola: scende a scatti (ferma, si gonfia, corre), lascia un velo sottile e delle goccioline.
vec3 rivolo(vec2 q, float x0, float durata, float s) {
	float g = tempo / durata + s;
	float n = floor(g);
	float u = fract(g);
	x0 += (h1(vec2(n, s * 91.0)) - 0.5) * 0.16;
	// quattro corse con le soste in mezzo
	float k = u * 4.0;
	float corsa = smoothstep(0.62, 1.0, fract(k));
	float y = -0.06 + (floor(k) + corsa) / 4.0 * 1.15;
	float gonfia = mix(1.0, 1.35, smoothstep(0.0, 0.62, fract(k))) * mix(1.0, 0.8, corsa * (1.0 - corsa) * 4.0);
	vec3 r = vec3(0.0);
	vec2 d = vec2(q.x - x0 - scia_x(q.y, s + n), q.y - y);
	vec2 e = d / vec2(0.0125, 0.0185) / gonfia;
	e.x *= e.y < 0.0 ? 1.0 + min(-e.y, 1.6) * 0.45 : 1.0;    // a pera
	e.y *= e.y < 0.0 ? 0.55 : 1.0;
	float m = smoothstep(1.0, 0.80, length(e));
	r = vec3(e * m, m);
	if (q.y < y) {
		float vecchia = (y - q.y);
		float largo = 0.0062 * exp(-vecchia * 1.2);
		float v = smoothstep(largo, largo * 0.35, abs(d.x)) * smoothstep(0.9, 0.0, vecchia);
		// si rompe in goccioline
		float rotta = smoothstep(0.25, 0.65, texture(rumore, vec2(s + n * 0.37, q.y * 2.6)).r + 0.35 * exp(-vecchia * 6.0));
		v *= mix(rotta, 1.0, exp(-vecchia * 5.0));
		r.x += d.x / max(largo, 0.0005) * v * 0.8 * (1.0 - m);
		r.z = max(r.z, v * 0.55);
	}
	return r;
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float linea = pelo + pende * (uv.x - 0.5) - onda_sul_vetro(mix(vetro_sx, vetro_dx, uv.x), water_time) / vetro_alto;
	// --- sotto il pelo: il raggio esce dal vetro e si piega. Tutto è più grande di un terzo e spostato di lato, come il
	// cucchiaino nel bicchiere: sulla linea si spezza
	float giu = uv.y - linea - menisco / vetro_alto;
	if (giu > 0.0) {
		vec2 centro = vec2(0.5, orizzonte);
		vec2 us = centro + (uv - centro) / rifrazione;
		us.y = max(us.y, linea + menisco / vetro_alto + 0.002 + giu * 0.2 * step(1.2, rifrazione));
		vec3 a = texture(schermo, us).rgb;
		// il pelo visto da sotto: uno specchio schiacciato che trema
		float largo = 0.075;
		if (giu < largo) {
			float k = giu / largo;
			float trema = 0.010 * sin(uv.x * 70.0 + water_time * 2.3) + 0.005 * sin(uv.x * 163.0 - water_time * 3.1);
			vec2 ur = vec2(us.x + trema * 0.5, linea + menisco / vetro_alto + 0.012 + (1.0 - k) * 0.17 + trema * (1.0 - k));
			vec3 r = textureLod(schermo, ur, 0.8).rgb * 1.1;
			a = mix(a, r, specchio * smoothstep(1.0, 0.45, k) * smoothstep(0.0, 0.05, k));
		}
		COLOR = vec4(a, 1.0);
	} else {
	float aria = smoothstep(linea - 0.012, linea - 0.035, uv.y);
	vec2 q = uv * vec2(asp, 1.0);
	vec3 g = ferme(q * 24.0, 1.0 - 0.13 * quante, 1.0) + ferme(q * 55.0 + 3.3, 1.0 - 0.18 * quante, 7.0) * 0.7;
	vec3 ri = rivolo(q, 0.80, 23.0, 0.31) + rivolo(q, 1.45, 31.0, 0.72) + rivolo(q, 1.66, 27.0, 0.05);
	g = mix(g, vec3(0.0), clamp(ri.z * 2.0, 0.0, 1.0)) + ri;
	vec2 off = -g.xy * mix(0.011, 0.020, clamp(ri.z, 0.0, 1.0));
	float vela = 0.0;
	if (colata > 0.001) {
		float bordo = 1.15 - colata * 1.3;
		vela = smoothstep(bordo - 0.25, bordo + 0.1, uv.y) * colata;
		off += vec2(sin(uv.x * 60.0 + uv.y * 9.0) + sin(uv.x * 23.0 - TIME * 3.0), cos(uv.y * 14.0 - TIME * 9.0)) * 0.010 * vela;
	}
	float m = clamp(g.z, 0.0, 1.0) * aria;
	off *= max(aria, vela);
	vec3 c = textureLod(schermo, clamp(uv + off, vec2(0.001), vec2(0.999)), m * 1.2 + vela * 1.5).rgb;
	vec3 larga = textureLod(schermo, vec2(mix(uv.x, 0.62, 0.4), uv.y * 0.6), 6.0).rgb;
	// il bordo in alto della goccia è scuro, in basso raccoglie la luce della cupola, e un puntino chiaro
	c *= 1.0 - m * 0.55 * smoothstep(0.1, -0.8, g.y);
	c += (larga * 2.6 + vec3(0.012, 0.018, 0.026)) * m * smoothstep(0.15, 0.85, g.y);
	float punto = smoothstep(0.30, 0.10, length(g.xy - vec2(-0.32, -0.42) * m)) * m * step(0.5, m);
	c += (larga * 3.0 + vec3(0.05, 0.07, 0.09)) * punto * ri.z;
	// --- il fiato, dalla sua parte
	if (fiato > 0.001 || ombra > 0.001) {
		float n = texture(rumore, uv * vec2(1.7, 1.0) * 1.3).r * 0.6 + texture(rumore, uv * 6.0).g * 0.4;
		float d = length((uv - fiato_da) * vec2(asp, 1.0)) / mix(0.10, 0.30, sqrt(fiato));
		float f = fiato * smoothstep(1.12, 0.45, d + (n - 0.5) * 0.55) * aria;
		vec2 su = (uv - posto_faccina.xy) / posto_faccina.zw + 0.5;
		float tratto = 0.0;
		float segno = 0.0;
		if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
			vec2 s = texture(faccina, su).rg;
			segno = smoothstep(0.25, 0.75, s.r);
			tratto = segno * step(s.g, disegno);
		}
		f *= 1.0 - tratto * 0.94;
		// il giocatore pulisce la sua parte, ma il disegno è di là: il velo si assottiglia e basta
		f *= 1.0 - texture(pulito, uv).r * 0.45;
		vec3 morbida = textureLod(schermo, uv + (vec2(h1(uv * 913.0), h1(uv * 571.0)) - 0.5) * 0.010, 4.2).rgb;
		vec3 appannata = morbida * 0.85 + vec3(0.62, 0.68, 0.76) * (0.085 + 0.20 * dot(morbida, vec3(0.33)));
		c = mix(c, appannata, f);
		c += vec3(0.010, 0.012, 0.014) * segno * ombra * (1.0 - fiato);
	}
	COLOR = vec4(c, 1.0);
	}
}
