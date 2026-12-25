// La campana viva: gelatina vera (rifrange e separa i colori), canali che si biforcano e su cui corre il battito.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
#include "medusa_vivo.gdshaderinc"
uniform sampler2D dietro_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 pelle : source_color = vec3(0.56, 0.60, 0.80);
uniform vec3 assorbe = vec3(0.10, 0.95, 0.55);     // 1/spessore: di taglio diventa lei_rosa scuro, di fronte resta limpida
uniform float rifrazione = 0.022;
uniform float dispersione = 0.12;
uniform float canali = 20.0;                      // canali radiali; dal 55% in giu' ognuno si biforca (Halitrephes maasi)
uniform float luce_canali = 1.1;
uniform float pulsazione_al_secondo = 0.0;                  // (lo scrive MedusaStatue: qui il battito è quello del cuore)
uniform float giallo_in_alto : hint_range(0.0, 1.0) = 0.18;
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; }

float linea(float dist, float w) { float x = dist / w; return exp(-x * x); }

void fragment() {
	vec3 v = normalize(VIEW);
	vec4 t1 = texture(trama, r * 1.7);
	vec4 t2 = texture(trama, r * 5.0 + vec3(0.0, TIME * 0.01, 0.0));
	float raggio = max(length(r.xz), 0.02);
	float s = clamp((2.63 - r.y) / 0.84, 0.0, 1.0);                                   // 0 vita, 1 orlo
	float dritta = atan(r.z, r.x) / TAU * canali;
	float u = dritta + (t1.b - 0.5) * 0.55 * s;
	float cella = TAU * raggio / canali;
	float x = abs(fract(u) - 0.5);
	float apre = 0.23 * smoothstep(0.50, 0.95, s);
	float d1 = abs(x - apre) * cella;
	float d2 = abs(abs(x - apre) - 0.11 * smoothstep(0.78, 1.0, s)) * cella;
	float w = mix(0.0075, 0.0032, s);
	float canale = linea(min(d1, d2), w);
	float alone = exp(-min(d1, d2) / (w * 4.5));
	float anello = linea(abs(r.y - 1.815), 0.010);
	// superficie: coste, grinze e bolle nella gelatina
	float px = max(length(dFdx(r)), length(dFdy(r)));
	float h = 0.0055 * cos(dritta * TAU) * smoothstep(0.05, 0.4, s) + 0.0010 * canale * (1.0 - smoothstep(0.0008, 0.0025, px));
	// (le bolle: la pendenza presa su un passo più largo di un gradino della texture 3D. Con le derivate dello schermo ogni gradino
	// era una faccetta, e la gelatina, che è quasi uno specchio, luccicava a puntini quadrati)
	const float PASSO = 1.75 / 64.0;
	vec3 bolle = (vec3(texture(trama, r * 1.7 + vec3(PASSO, 0.0, 0.0)).b, texture(trama, r * 1.7 + vec3(0.0, PASSO, 0.0)).b,
			texture(trama, r * 1.7 + vec3(0.0, 0.0, PASSO)).b) - t1.b) * 1.7 / PASSO;
	vec3 n = rilievo_da(rilievo(normalize(NORMAL), VERTEX, h), VERTEX, r, 0.0060 * bolle);
	vec3 n0 = normalize(NORMAL);
	NORMAL = n;
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float fres = pow(1.0 - nv, 3.0);
	float spess = 1.0 / max(nv, 0.16);
	float vita = 1.0 - smoothstep(0.02, 0.17, s + 0.10 * (t1.b - 0.5));
	// quello che c'e' dentro e dietro, piegato, coi colori separati sui bordi
	vec2 off = mix(n0.xy, n.xy, 0.35) * rifrazione * (0.4 + 0.6 * nv);
	vec3 dietro;
	dietro.r = textureLod(dietro_tex, SCREEN_UV - off * (1.0 - dispersione), 0.6).r;
	dietro.g = textureLod(dietro_tex, SCREEN_UV - off, 0.6).g;
	dietro.b = textureLod(dietro_tex, SCREEN_UV - off * (1.0 + dispersione), 0.6).b;
	dietro *= exp(-assorbe * spess * 0.55);
	float b = battito(s * 0.85);
	float lume = 0.35 + 1.5 * b;
	vec3 tinta_c = mix(lei_rosa, vec3(1.0, 0.70, 0.36), giallo_in_alto * (1.0 - s));
	float venule = pow(t2.g, 3.0) * smoothstep(0.15, 0.6, s) * exp(-min(d1, d2) / 0.045);
	vec3 acceso = (lei_rosa * 0.35 * venule + mix(tinta_c, vec3(1.0, 0.74, 0.82), 0.25) * canale + tinta_c * 0.30 * alone + lei_rosa * 0.5 * anello) * 0.62 * luce_canali * lume;
	vec3 gelatina = lei_rosa * luce * (0.018 + 0.060 * b) * spess * (0.6 + 0.8 * t1.b);
	vec3 irid = 0.5 + 0.5 * cos(TAU * (vec3(0.0, 0.33, 0.62) + fres * 1.3 + t1.b * 0.7));
	float buio = 1.0 - scurisci;
	ALBEDO = mix(vec3(0.05, 0.02, 0.045), pelle, vita) * buio;
	ROUGHNESS = mix(0.07, 0.28, vita);
	SPECULAR = 0.55 * buio;
	CLEARCOAT = 0.6 * buio;
	CLEARCOAT_ROUGHNESS = 0.05;
	// la giunta con la pelle (un bordo di triangoli seghettato): stessa luce della vita di jilly_pelle, cosi' non si vede
	float bv = battito(length(r - vec3(0.0, 2.30, 0.0)));
	vec3 giunta = lei_rosa * vec3(1.0, 0.55, 0.85) * luce * (0.30 + 0.80 * bv) * 0.80;
	// scurisci: resta solo quello che c'è dietro (lei che sparisce nel buio)
	EMISSION = mix(dietro + (acceso + gelatina + irid * lei_rosa * fres * 0.05 * (0.4 + b)) * buio, mix(dietro, giunta, buio), vita);
	// il soffitto della sottombrella (dove nascono i tentacoli) si vede solo guardandola da sotto: di fronte erano schegge
	float soffitto = (1.0 - smoothstep(0.63, 0.665, length(r.xz))) * smoothstep(1.90, 1.985, r.y) * step(r.y, 2.13);
	float da_sotto = smoothstep(0.15, 0.40, -(INV_VIEW_MATRIX * vec4(v, 0.0)).y);
	ALPHA = 1.0 - soffitto * (1.0 - da_sotto);
}
