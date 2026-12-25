// L'occhio di lei: iride 5 cm dietro la cornea (rifrazione vera), pupilla nera e profonda che si stringe con la luce, caustica
// sull'iride, tapeto (la lanterna puntata le accende la pupilla). "venatura"/"vene": i capillari che entrano dal bordo.
// "sorriso": la palpebra di sotto sale a mezzaluna. L'occhio dello spot (nuovo, del 1996) resta medusa_occhio_spot.gdshader.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "medusa_vivo.gdshaderinc"
uniform sampler2D tex_calmo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_venato : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float venatura : hint_range(0.0, 1.0) = 0.0;
uniform vec4 colore_palpebra : source_color = vec4(0.36, 0.42, 0.68, 1.0);
uniform float profondita_iride = 0.055;   // m dietro la cornea
uniform float pupilla_nera : hint_range(0.0, 1.0) = 1.0;
uniform float luce_iride = 0.20;
uniform float asciutto : hint_range(0.0, 1.0) = 0.0;   // la statua vera: occhio di plastica impolverato
varying vec2 lato;
varying float iride;
varying float nero;
varying float palp;
varying vec3 asse_u;
varying vec3 asse_v;
const vec2 CENTRO = vec2(0.51, 0.491);
const float R_PUPILLA = 0.14;
const float R_IRIDE = 0.33;

vec2 su_uv(vec3 t, vec3 p, vec2 uv) {
	vec3 px = dFdx(p), py = dFdy(p);
	float a = dot(px, px), b = dot(px, py), c = dot(py, py), d = dot(t, px), e = dot(t, py);
	float det = a * c - b * b;
	if (abs(det) < 1e-16) { return vec2(0.0); }
	return (dFdx(uv) * (d * c - e * b) + dFdy(uv) * (e * a - d * b)) / det;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec2 d0 = UV - CENTRO;
	float r0 = length(d0);
	// il raggio si piega nella cornea (indice 1,376) e scende fino all'iride: fondo al centro, niente al limbo
	vec3 dentro = refract(-v, n, 1.0 / 1.376);
	float fondo = profondita_iride * sqrt(max(1.0 - pow(r0 / 0.36, 2.0), 0.0));
	vec3 scivola = (dentro - n * dot(dentro, n)) / max(-dot(dentro, n), 0.3);
	vec2 per_metro = su_uv(scivola, VERTEX, UV);
	vec2 uv = UV + per_metro * fondo;
	vec2 d = uv - CENTRO;
	float rr = length(d);
	float k = clamp(pupilla, 0.4, 2.2);
	float rp = R_PUPILLA * k;
	float da = rr < rp ? rr / k : R_PUPILLA + (rr - rp) * (R_IRIDE - R_PUPILLA) / max(R_IRIDE - rp, 0.01);
	vec2 uvi = rr < R_IRIDE ? CENTRO + d * (da / max(rr, 1e-5)) : uv;
	vec3 calmo = texture(tex_calmo, uvi).rgb;
	vec3 venato = texture(tex_venato, uvi).rgb;
	// le vene entrano dal bordo e crescono verso l'iride (non una dissolvenza)
	float ve = max(vene, venatura);
	float arrivo = mix(0.75, 0.30, ve);
	float cresce = smoothstep(arrivo, arrivo + 0.10, rr);
	iride = 1.0 - smoothstep(0.325, 0.350, rr);
	float quanto = mix(cresce, ve, iride);
	vec3 c = mix(calmo, venato, quanto * step(0.001, ve));
	// sclera: non bianca, umida, più scura verso l'orbita e sotto la palpebra e la frangia
	float bordo = smoothstep(0.62, 0.36, r0);
	c *= mix(mix(vec3(0.50, 0.27, 0.36), vec3(0.92, 0.84, 0.84), bordo), vec3(1.0), iride);
	c *= mix(0.22, 1.0, smoothstep(0.02, 0.36, UV.y));
	// iride: fibre con più contrasto, anello scuro al limbo, la pupilla un pozzo
	c = mix(c, pow(c, vec3(1.7)) * 1.25, iride);
	c *= mix(1.0, 0.30, smoothstep(0.27, 0.335, rr) * iride);
	vec2 dp = d + per_metro * 0.018;                                   // la pupilla sta 18 mm più in fondo: si vede il bordo
	nero = (1.0 - smoothstep(rp * 0.90, rp * 1.02, length(dp))) * pupilla_nera;
	c = mix(c, vec3(0.0012, 0.0002, 0.0008), nero);
	lato = d / R_IRIDE;
	asse_u = normalize(dFdx(VERTEX) * dFdy(UV).y - dFdy(VERTEX) * dFdx(UV).y) * sign(dFdx(UV).x * dFdy(UV).y - dFdy(UV).x * dFdx(UV).y);
	asse_v = normalize(dFdy(VERTEX) * dFdx(UV).x - dFdx(VERTEX) * dFdy(UV).x) * sign(dFdx(UV).x * dFdy(UV).y - dFdy(UV).x * dFdx(UV).y);
	float b = battito(1.75);
	float buio = 1.0 - scurisci;
	float sporco = asciutto * (0.55 + 0.45 * texture(trama, vec3(UV * 1.3, 0.2)).b);
	c = mix(c, vec3(0.30, 0.29, 0.27), sporco * 0.45);
	// la palpebra di sotto, col sorriso
	float arco = 0.9 - sqrt(max(0.81 - d0.x * d0.x, 0.0));
	float bordo_p = mix(1.15, CENTRO.y + 0.12, sorriso) + arco * sorriso;
	palp = smoothstep(bordo_p - 0.004, bordo_p + 0.004, UV.y);
	c *= mix(1.0, 0.3, (1.0 - smoothstep(0.0, 0.03, bordo_p - UV.y)) * step(0.001, sorriso));
	iride *= 1.0 - palp;
	nero *= 1.0 - palp;
	c = mix(c, colore_palpebra.rgb * mix(0.7, 1.0, smoothstep(bordo_p, bordo_p + 0.08, UV.y)), palp);
	ALBEDO = c * buio;
	ROUGHNESS = mix(mix(0.07, 0.55, sporco), 0.26, palp);
	SPECULAR = 0.5 * buio;
	// la bombatura della cornea: il riflesso scivola sul limbo come su una lente
	float bomba = iride * smoothstep(0.05, 0.33, r0) * 0.55;
	NORMAL = normalize(n + (asse_u * d0.x + asse_v * d0.y) / max(r0, 1e-4) * bomba);
	float vena_rilievo = (1.0 - iride) * quanto * clamp(dot(calmo - venato, vec3(0.0, 1.0, 0.6)), 0.0, 1.0);
	NORMAL = rilievo(NORMAL, VERTEX, 0.0003 * vena_rilievo);
	float lontano = smoothstep(5.0, 13.0, length(VERTEX)) * faro;
	EMISSION = (lei_rosa * iride * (1.0 - nero) * lontano * (0.6 + 0.5 * b) + c * lei_rosa * luce_iride * iride * (1.0 - nero) * (0.35 + 1.3 * b) + lei_rosa * 0.020 * (1.0 - iride)) * buio;
	SSS_STRENGTH = 0.25 * (1.0 - iride);
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 l = LIGHT_COLOR * ATTENUATION;
	DIFFUSE_LIGHT += l * nl / PI * mix(1.0, 0.75, iride);
	// caustica: la luce che entra da una parte si raccoglie dall'altra parte dell'iride
	vec2 dir = vec2(dot(LIGHT, asse_u), dot(LIGHT, asse_v));
	float raccolta = clamp(-dot(lato, dir) * 1.6, 0.0, 1.0);
	DIFFUSE_LIGHT += l * iride * (1.0 - nero) * pow(raccolta, 2.5) * 1.6;
	// tapeto: la pupilla rimanda la luce a chi la tiene in mano
	float indietro = pow(clamp(dot(LIGHT, VIEW), 0.0, 1.0), 220.0) * exp(-dot(lato, lato) * 26.0);
	SPECULAR_LIGHT += l * lei_rosa * nero * indietro * 1.6;
	// riflesso bagnato
	vec3 hh = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, hh), 0.0, 1.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.002);
	float dd = nh * nh * (a * a - 1.0) + 1.0;
	float fr = 0.04 + 0.96 * pow(1.0 - clamp(dot(VIEW, hh), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += l * nl * fr * min(a * a / (PI * dd * dd), 60.0) * 0.25 * SPECULAR_AMOUNT;
}
