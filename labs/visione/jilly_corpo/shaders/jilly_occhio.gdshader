shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/jilly_vivo.gdshaderinc"
uniform sampler2D tex_calmo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_venato : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float profondita_iride = 0.055;   // m dietro la cornea
uniform float pupilla_nera : hint_range(0.0, 1.0) = 1.0;
uniform float luce_iride = 0.20;
uniform float faro : hint_range(0.0, 2.0) = 0.7;         // da lontano resta un anello rosa acceso: la sagoma ha sempre un occhio
uniform float asciutto : hint_range(0.0, 1.0) = 0.0;   // la statua vera: occhio di plastica impolverato
uniform float lanterna = 0.0;                              // 0..1: la luce del giocatore puntata su di lei (tapeto)
instance uniform float pupilla : hint_range(0.4, 2.2) = 1.0;
instance uniform float vene : hint_range(0.0, 1.0) = 0.0;
instance uniform float sorriso : hint_range(0.0, 1.0) = 0.0;    // la palpebra di sotto a mezzaluna (spot): stesso arco di oggi
uniform float venatura : hint_range(0.0, 1.0) = 0.0;            // nome di oggi (MedusaStatue.attacca): vale la più alta con vene
uniform vec4 colore_palpebra : source_color = vec4(0.514, 0.581, 0.880, 1.0);
varying vec2 lato;
varying float iride;
varying float nero;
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
	ALBEDO = c * buio;
	ROUGHNESS = mix(0.07, 0.55, sporco);
	SPECULAR = 0.5 * buio;
	// la bombatura della cornea: il riflesso scivola sul limbo come su una lente
	float bomba = iride * smoothstep(0.05, 0.33, r0) * 0.55;
	NORMAL = normalize(n + (asse_u * d0.x + asse_v * d0.y) / max(r0, 1e-4) * bomba);
	float vena_rilievo = (1.0 - iride) * quanto * clamp(dot(calmo - venato, vec3(0.0, 1.0, 0.6)), 0.0, 1.0);
	NORMAL = rilievo(NORMAL, VERTEX, 0.0003 * vena_rilievo);
	float lontano = smoothstep(5.0, 13.0, length(VERTEX)) * faro;
	EMISSION = (rosa * iride * (1.0 - nero) * lontano * (0.6 + 0.5 * b) + c * rosa * luce_iride * iride * (1.0 - nero) * (0.35 + 1.3 * b) + rosa * 0.020 * (1.0 - iride)) * buio;
	SSS_STRENGTH = 0.25 * (1.0 - iride);
	// il sorriso dello spot: stesso arco e stesso bordo dello shader di oggi
	float du = UV.x - CENTRO.x;
	float arco = 0.9 - sqrt(max(0.81 - du * du, 0.0));
	float orlo = mix(1.15, CENTRO.y + 0.12, sorriso) + arco * sorriso;
	float palpebra = smoothstep(orlo - 0.004, orlo + 0.004, UV.y);
	float ciglia = (1.0 - smoothstep(0.0, 0.03, orlo - UV.y)) * step(0.001, sorriso) * (1.0 - palpebra);
	ALBEDO = mix(ALBEDO * (1.0 - 0.7 * ciglia), colore_palpebra.rgb * mix(0.8, 1.0, smoothstep(orlo, orlo + 0.08, UV.y)) * buio, palpebra);
	EMISSION *= 1.0 - palpebra;
	ROUGHNESS = mix(ROUGHNESS, 0.24, palpebra);
	NORMAL = normalize(mix(NORMAL, n, palpebra));
	iride *= 1.0 - palpebra; nero *= 1.0 - palpebra;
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
	float indietro = pow(clamp(dot(LIGHT, VIEW), 0.0, 1.0), 48.0);
	SPECULAR_LIGHT += l * rosa * nero * indietro * 2.2;
	// riflesso bagnato
	vec3 hh = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, hh), 0.0, 1.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.002);
	float dd = nh * nh * (a * a - 1.0) + 1.0;
	float fr = 0.04 + 0.96 * pow(1.0 - clamp(dot(VIEW, hh), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += l * nl * fr * min(a * a / (PI * dd * dd), 60.0) * 0.25 * SPECULAR_AMOUNT;
}
