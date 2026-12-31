shader_type spatial;
render_mode cull_disabled;
// La spugna: riccioli fitti, bordo che prende la luce di taglio, la riga azzurra. È l'unica cosa bianca e asciutta della nave.
// Colore dei vertici: R la riga, G umido.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.66, 0.645, 0.60);
uniform vec3 riga : source_color = vec3(0.25, 0.45, 0.62);
uniform float riccio = 1.0;
uniform bool disegno = false;      // la coperta: una conchiglia grande tono su tono
uniform sampler2D goffratura : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 q = UV;
	float lq = mip(dFdx(q), dFdy(q));
	// i riccioli: grumi di 6 mm e fili di 2 mm
	float a = vrum(q * 165.0) * 0.6 + ruml2(q * 2.3, lq + 1.202) * 0.4;
	float b = vrum(q * 480.0 + 3.7);
	float vicino = 1.0 - smoothstep(1.5, 5.0, length(VERTEX));
	vec3 alb = colore * mix(0.86, 1.04, ruml2(q * 1.3 + pz.xz * 0.7, lq + 0.7)) * mix(1.0, mix(0.88, 1.03, b), vicino);
	if (disegno) {
		alb *= mix(1.0, 1.55, texture(goffratura, q * 1.9).b);
	}
	alb = mix(alb, riga * mix(0.8, 1.1, b), smoothstep(0.35, 0.65, COLOR.r));
	float um = smoothstep(0.25, 0.75, COLOR.g + (a - 0.5) * 0.16);
	alb *= mix(1.0, 0.68, um);
	NORMAL = rilievo(NORMAL, VERTEX, (a * 0.0016 + b * 0.0010) * riccio * vicino);
	alb *= 1.0 - 0.72 * COLOR.b;       // il solco fra una piega e l'altra
	AO = 1.0 - 0.8 * COLOR.b;
	AO_LIGHT_AFFECT = 0.5;
	ALBEDO = alb;
	ROUGHNESS = mix(1.0, 0.62, um);
	SPECULAR = 0.2;
	RIM = 0.55 * (1.0 - um);
	RIM_TINT = 0.6;
	BACKLIGHT = vec3(0.05);
}
