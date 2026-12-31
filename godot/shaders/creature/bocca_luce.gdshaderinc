// La luce sul mostro-squalo nuovo (mostro_squalo_A2). La controluce viola della scena sta dietro di lui e non fa ombra: con la luce di serie passava
// attraverso la testa e accendeva di bianco l'orlo della gengiva, la lingua e il bordo del labbro. Qui, dove c'è altra carne dietro, passa solo la luce che
// arriva da dove la bocca si apre. A bocca spalancata passa anche quella di taglio: nei morsi la testa supera le luci che ha davanti, e i denti di sopra
// diventavano neri. Il resto è la luce di Godot (Burley e GGX), rifatta uguale perché light() la sostituisce.

/// Dove si apre la bocca, nel mondo (lo dice risveglio_squalo.gd a ogni fotogramma); zero: le luci passano tutte.
uniform vec3 avanti = vec3(0.0);
/// Quanto è spalancata (0-1): da 0, a bocca chiusa, la luce di taglio non passa.
uniform float spalancata : hint_range(0.0, 1.0) = 0.0;
/// Quanta luce passa lo stesso da dietro (i denti si accendono un filo sui bordi).
uniform float da_dietro : hint_range(0.0, 1.0) = 0.0;

varying flat vec3 avanti_vista;
/// Quanto questo punto è coperto da altra carne verso dietro (0-1): dentro la bocca 1, sulla pelle lo dice il modello (UV2.x).
varying float coperto;

void light() {
	float davanti = dot(avanti_vista, avanti_vista) < 0.1 ? 1.0 : mix(da_dietro, 1.0, smoothstep(mix(-0.10, -0.60, spalancata), mix(0.45, -0.05, spalancata), dot(LIGHT, avanti_vista)));
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float nv = max(dot(NORMAL, VIEW), 0.0001);
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	vec3 luce = LIGHT_COLOR * ATTENUATION * nl * mix(1.0, davanti, coperto);
	float f90 = 2.0 * lh * lh * ROUGHNESS - 0.5;
	DIFFUSE_LIGHT += luce / PI * (1.0 + f90 * pow(1.0 - nv, 5.0)) * (1.0 + f90 * pow(1.0 - nl, 5.0));
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float dg = a2 / (PI * d * d) * 0.5 / mix(2.0 * nl * nv, nl + nv, a);
	SPECULAR_LIGHT += luce * SPECULAR_AMOUNT * dg * (0.04 + 0.96 * pow(1.0 - lh, 5.0));
}
