// La mano nuda del giocatore: pelle livida, bagnata quando serve, col segno di lei che brilla.
// Il segno (tex_segno): R puntini, G corsa della luce dal braccio alle dita, B carne sottile, A ossa.
// La luce ha una funzione sua: la pelle vicina al terminatore diventa rossa e le parti sottili lasciano passare la luce
// da dietro, senza il passaggio a tutto schermo della dispersione sotto la superficie.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normali : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_segno : hint_default_black, filter_linear_mipmap;
uniform vec3 tinta = vec3(0.90, 0.79, 0.73);
uniform float bagnato : hint_range(0.0, 1.0) = 0.0;
// Il segno: forza (0,04 a riposo, al più 1,2), fronte del battito lungo la mano (0 braccio, 1 dita), quanto batte.
uniform float segno_forza = 0.04;
uniform float segno_fronte = -1.0;
uniform vec3 segno_colore = vec3(1.0, 0.055, 0.27);
// La carne contro una luce forte (negatoscopio, tanica rosa): 0 niente, 1 piena.
uniform float carne = 0.0;
uniform vec3 carne_colore : source_color = vec3(1.0, 0.16, 0.07);
uniform float clip_vicino = 0.35;

varying float sottile;

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
}

void fragment() {
	vec3 col = texture(tex_colore, UV).rgb;
	vec3 orm = texture(tex_orm, UV).rgb;
	// il segno non è un braccialetto: una frustata. Si sposta, si allarga, in certi punti quasi manca
	vec3 caso = textureLod(tex_colore, UV * 2.3 + 0.17, 5.0).rgb;
	float n1 = clamp((caso.r - caso.b) * 3.0, 0.0, 1.0);
	vec2 storto = 0.0075 * vec2(sin(UV.y * 41.0 + 2.6 * sin(UV.x * 17.0)), sin(UV.x * 37.0 + 2.1 * sin(UV.y * 23.0 + 1.0)));
	vec4 s = texture(tex_segno, UV);
	s.r = texture(tex_segno, UV + storto).r;
	float colpita = smoothstep(-0.75, 0.55, sin(UV.x * 19.0 + 1.3) + sin(UV.y * 27.0 + 4.0 * n1) * 0.8);
	s.r *= mix(0.22, 1.15, colpita);
	sottile = s.b;
	float velo = bagnato * smoothstep(0.15, 0.75, bagnato + 0.25 * orm.b);
	float alone = textureLod(tex_segno, UV + storto, 5.0).r * 0.55 + textureLod(tex_segno, UV, 6.5).r * 0.5;
	alone *= mix(0.45, 1.2, colpita);
	// le pieghe e le nocche: più scure e più rosse nelle conche
	col *= mix(vec3(0.66, 0.42, 0.38), vec3(1.0), smoothstep(0.45, 0.95, orm.r));
	// la pelle gonfia e arrossata attorno alla frustata
	float gonfio = clamp(alone * 2.2, 0.0, 1.0);
	col *= mix(vec3(1.0), vec3(1.04, 0.60, 0.60), gonfio * 0.75);
	ALBEDO = col * tinta * mix(1.0, 0.86, velo);
	vec2 rialzo = vec2(textureLod(tex_segno, UV + storto + vec2(0.004, 0.0), 4.0).r, textureLod(tex_segno, UV + storto + vec2(0.0, 0.004), 4.0).r)
			- textureLod(tex_segno, UV + storto, 4.0).r;
	NORMAL_MAP = clamp(texture(tex_normali, UV).rgb + vec3(-rialzo.x, rialzo.y, 0.0) * 1.3 * colpita, 0.0, 1.0);
	NORMAL_MAP_DEPTH = mix(1.0, 0.72, velo);
	// asciutta è opaca (non tutta lucida uguale), sulla frustata è tesa e lucida
	ROUGHNESS = mix(mix(min(orm.g * 1.12, 1.0), orm.g * 0.72, gonfio), 0.17, velo * 0.85);
	SPECULAR = mix(0.42, 0.62, velo);
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	// il segno: i puntini, e un alone nella pelle (dalle mipmap: niente glow)
	float onda = segno_fronte < 0.0 ? 1.0 : 0.35 + 1.1 * exp(-(((s.g - segno_fronte) / 0.13) * ((s.g - segno_fronte) / 0.13)));
	float f = segno_forza * onda;
	vec3 e = segno_colore * f * (s.r * 1.05 + alone * 0.46);
	// il cuore dei puntini schiarisce appena quando è forte
	e += vec3(0.10, 0.05, 0.07) * s.r * max(f - 0.7, 0.0);
	// carne in controluce: le ossa restano scure, i puntini si leggono come ombre rosa
	float luce_c = carne * s.b * s.b * (1.0 - 0.72 * s.a);
	e += carne_colore * luce_c * 1.25 + vec3(1.0, 0.45, 0.30) * pow(luce_c, 3.0) * 0.35;
	EMISSION = e;
}

float ggx(float nh, float a) {
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	return a2 / (PI * d * d);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// avvolgimento diverso per colore: il rosso va più in là
	vec3 w = vec3(0.32, 0.10, 0.06);
	vec3 dif = clamp((vec3(ndl) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += dif * ATTENUATION * LIGHT_COLOR / PI;
	// da dietro, attraverso dita e pieghe sottili
	float dietro = pow(clamp(dot(VIEW, -normalize(LIGHT + NORMAL * 0.45)), 0.0, 1.0), 2.5) * smoothstep(0.35, 1.0, sottile);
	DIFFUSE_LIGHT += vec3(1.0, 0.22, 0.10) * dietro * 0.55 * ATTENUATION * LIGHT_COLOR / PI;
	if (ndl > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float nv = clamp(dot(NORMAL, VIEW), 0.03, 1.0);
		float vh = clamp(dot(VIEW, h), 0.0, 1.0);
		float a = max(ROUGHNESS * ROUGHNESS, 0.012);
		// due lobi: la pelle e il suo velo d'olio
		float d = mix(ggx(nh, a), ggx(nh, a * 0.42), 0.28);
		float g = 0.5 / mix(2.0 * ndl * nv, ndl + nv, a);
		float fr = 0.032 + 0.968 * pow(1.0 - vh, 5.0);
		SPECULAR_LIGHT += d * g * fr * ndl * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
	}
}
