// La cupola capovolta nell'acqua: il raggio riflesso incontra la calotta vera (sfera di raggio 18,11 m centrata a y -0,11
// sotto l'oculo) e si disegna quello che c'è lì: costoloni, anelli, cielo, lampo, la campana di lei. Nitida a ogni preset,
// senza sonde e senza una seconda scena.
#include "res://assets/shaders/sala/campana.gdshaderinc"
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float energia_campana = 2.4;
uniform float chiarore = 1.0;     // quanto è chiaro il cielo dietro la cupola
uniform vec3 cielo_colore : source_color = vec3(0.085, 0.115, 0.17);
uniform vec3 lampo_colore : source_color = vec3(0.72, 0.80, 1.0);
uniform float lampo = 0.0;        // lo muove Tempesta

const vec3 CR_C = vec3(0.0, -0.1136, -5.0);
const float CR_R = 18.1136;

// Dal punto p, verso d (in su): il colore della cupola; w: 1 dentro la cupola, 0 sul soffitto.
vec4 cupola_riflessa(vec3 p, vec3 d, float mosso) {
	vec3 o = p - CR_C;
	float b = dot(o, d);
	float disc = b * b - dot(o, o) + CR_R * CR_R;
	if (disc <= 0.0) { return vec4(0.0); }
	vec3 q = p + d * (-b + sqrt(disc));
	vec2 v = q.xz - centro;
	float m = length(v);
	float dentro = 1.0 - smoothstep(raggio - 0.15, raggio + 0.05, m);
	if (dentro <= 0.0) { return vec4(0.0); }
	Campana c = campana(q);
	float k = atan(v.y, v.x) * COSTOLONI / TAU;
	float px = length(fwidth(v)) * 0.75;           // un pixel, in metri di cupola
	float largo = 0.07;
	float morbido = 0.05 + px + mosso * 0.25;
	float costola = 1.0 - smoothstep(largo - morbido * 0.5, largo + morbido, abs(fract(k + 0.5) - 0.5) / COSTOLONI * TAU * m);
	// gli anelli stanno dove sono nel modello
	float anello = 0.0;
	for (int i = 0; i < 6; i++) {
		float r = 1.3 + 2.05 * float(i);
		anello = max(anello, 1.0 - smoothstep(0.06 - morbido * 0.5, 0.06 + morbido, abs(m - r)));
	}
	float ferro = max(costola, anello) * dentro;
	float nuvole = nave_fbm3(q.xz * 0.11 + vec2(nave_moto.w * 0.05, 3.0));
	vec3 cielo = cielo_colore * (0.12 + 2.2 * smoothstep(0.32, 0.72, nuvole)) * chiarore + lampo_colore * lampo * (0.03 + 0.62 * nuvole * nuvole);
	vec3 col = mix(cielo * (1.0 - 0.85 * iride) * mix(1.0, 0.45, smoothstep(0.55, 1.0, m / raggio)), vec3(0.004), ferro * 0.94);
	col += mix(rosa, cuore, c.onda * c.costola * 0.8) * c.luce * mix(0.10, 1.0, costola) * energia_campana * 0.6;
	col += rosa * c.occhio * 1.2;
	return vec4(col * dentro, dentro);
}
