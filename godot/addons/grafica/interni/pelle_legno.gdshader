shader_type spatial;
// Mogano lucidato della vacanza: vernice a specchio dove ha retto, grigio e gonfio sotto la vecchia linea del mare.
// A 85 cm una fascia scura e lucida larga una mano: anni di dita di bambini che strusciano passando.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform sampler2D vena : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.46, 0.165, 0.070);
uniform float lucido : hint_range(0.0, 1.0) = 0.24;
uniform float consumo : hint_range(0.0, 1.0) = 0.30;
uniform float quota_mani = 0.85;

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 q = UV;
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	float lq = mip(dx, dy);
	float fine = ruml(q * 8.0, lq + 3.000);
	float grande = ruml2(q * 0.37 + 0.9, lq - 1.434);
	vec3 t = texture(vena, q * vec2(0.8, 1.15)).rgb;
	float l = clamp(dot(t, vec3(0.33)) * 14.0, 0.0, 1.6);
	vec3 alb = tinta * mix(0.45, 1.35, l) * mix(0.75, 1.15, grande);
	float dist;
	float sotto = sotto_linea(pz, dist);
	float lung = (abs(nz.x) > abs(nz.z)) ? pz.z : pz.x;
	// la vernice che si è ritirata: legno grigio e asciutto, a scaglie
	float scaglia = ruml(q * vec2(1.1, 13.0), mip(dx * vec2(1.1, 13.0), dy * vec2(1.1, 13.0))) * 0.6 + ruml(q * vec2(3.7, 31.0), mip(dx * vec2(3.7, 31.0), dy * vec2(3.7, 31.0))) * 0.4;     // si stacca lungo la vena
	float via = smoothstep(0.54, 0.60, scaglia * 0.62 + grande * 0.22 + COLOR.g * 0.20 + sotto * 0.12 * smoothstep(0.0, -0.5, dist) + (consumo - 0.5) * 0.6);
	alb = mix(alb, vec3(0.17, 0.125, 0.09) * mix(0.55, 1.25, l), via * 0.85);
	float bianc = smoothstep(0.5, 0.85, ruml2(q * 0.9 + 3.0, lq - 0.152)) * (1.0 - via) * 0.18;    // l'alone bianco dell'umido sotto la vernice
	alb = mix(alb, vec3(0.34, 0.29, 0.23), bianc);
	float rgh = mix(lucido + fine * 0.10, 0.80, via);
	// la linea del mare e il limo sotto
	alb = mix(alb, alb * vec3(0.50, 0.56, 0.45), sotto * 0.8);
	float sale = smoothstep(0.035, 0.0, abs(dist - 0.010));
	if (sale > 0.0) {
		sale *= smoothstep(0.35, 0.62, ruml2(q * 1.6 + 0.2, lq + 0.678) + fine * 0.3);
	}
	alb = mix(alb, vec3(0.55, 0.53, 0.46), sale * 0.6);
	rgh = mix(rgh, 0.9, sale);
	// la riga delle mani: grasso scuro, lustro, coi bordi che si perdono; più forte dove si svolta
	vec2 lx = dFdx(vec2(lung, pz.y));
	vec2 ly = dFdy(vec2(lung, pz.y));
	float mano = 0.0;
	if (abs(pz.y - quota_mani) < 0.07) {
		mano = smoothstep(0.052, 0.018, abs(pz.y - quota_mani - (ruml(vec2(lung * 0.7, 0.5), mip(lx * vec2(0.7, 0.0), ly * vec2(0.7, 0.0))) - 0.5) * 0.035));
		mano *= 0.55 + 0.45 * ruml2(vec2(lung * 2.3, pz.y * 9.0), mip(lx * vec2(2.3, 9.0), ly * vec2(2.3, 9.0)));
	}
	alb = mix(alb, alb * vec3(0.34, 0.32, 0.30), mano * 0.85);
	rgh = mix(rgh, 0.13, mano * 0.8);
	float h = -via * 0.0006 + l * 0.00022 * mix(0.4, 1.6, via) + sale * fine * 0.0008 - mano * 0.0002;
	NORMAL = rilievo(NORMAL, VERTEX, h);
	ALBEDO = alb;
	ROUGHNESS = clamp(rgh, 0.08, 1.0);
	SPECULAR = 0.5;
	CLEARCOAT = 0.55 * (1.0 - via) * (1.0 - sale);
	CLEARCOAT_ROUGHNESS = 0.12 + 0.3 * grande;
}
