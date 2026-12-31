shader_type spatial;
render_mode cull_disabled;
// Il ferro della nave: vernice, minio arancio, ruggine, lamiera. Dove uno strato finisce c'è un bordo in rilievo.
// Colore dei vertici: R angolo (buio e sporco), G muffa, B ruggine.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform vec3 vernice : source_color = vec3(0.52, 0.55, 0.47);
uniform vec3 vernice_sotto : source_color = vec3(0.20, 0.30, 0.28);   // la mano di colore più vecchia
uniform vec3 minio : source_color = vec3(0.52, 0.17, 0.06);
uniform sampler2D ruggine_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruggine_rgh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lucido : hint_range(0.0, 1.0) = 0.36;
uniform float scrostato : hint_range(0.0, 1.0) = 0.5;
uniform float bagnato : hint_range(0.0, 1.0) = 0.35;
uniform float metallo : hint_range(0.0, 1.0) = 0.0;   // 1: ottone, cromo (la vernice è il metallo)
uniform bool linea = true;

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 uv = UV;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float lq = mip(dx, dy);
	vec4 c = COLOR;
	float vert = 1.0 - abs(nz.y);
	float grande = ruml2(uv * 0.31 + 0.13, lq - 1.690);
	float medio = ruml2(uv * 1.7 + 0.61, lq + 0.766);
	float fine = ruml(uv * 7.3, lq + 2.868);
	float dist;
	float sotto = linea ? sotto_linea(pz, dist) : 0.0;
	if (!linea) { dist = 9.0; }
	// --- quanto la vernice ha ceduto
	float finissimo = ruml(uv * 23.0, lq + 4.524);
	// a chiazze rare e grandi dove il ferro lavora (B), a schegge minute sul bordo: non una mimetica
	float cede = c.b * 0.62 + (grande - 0.5) * 0.46 + (medio - 0.5) * 0.20 + (fine - 0.5) * 0.26 + (finissimo - 0.5) * 0.16 + (scrostato - 0.5) * 0.7 + sotto * 0.04;
	float m_sotto = smoothstep(0.40, 0.425, cede);
	float m_minio = smoothstep(0.485, 0.51, cede);
	float m_rug = smoothstep(0.545, 0.60, cede + (fine - 0.5) * 0.12);
	// --- colori
	vec3 v = vernice * mix(0.80, 1.10, grande) * mix(0.93, 1.04, fine);
	float ragno = smoothstep(0.022, 0.0, abs(medio - 0.52)) * smoothstep(0.30, 0.45, cede);   // la vernice crettata
	v *= 1.0 - 0.45 * ragno;
	vec3 rug = vec3(0.0);
	float rug_rgh = 0.0;
	if (m_rug > 0.0) {
		rug = textureGrad(ruggine_col, uv * 1.1, dx * 1.1, dy * 1.1).rgb * mix(vec3(0.75, 0.62, 0.55), vec3(1.7, 1.25, 0.95), smoothstep(0.3, 0.9, medio));
		rug_rgh = textureGrad(ruggine_rgh, uv * 1.1, dx * 1.1, dy * 1.1).g;
	}
	vec3 alb = mix(v, vernice_sotto * mix(0.8, 1.1, medio), m_sotto);
	alb = mix(alb, minio * mix(0.65, 1.15, fine), m_minio);
	alb = mix(alb, rug, m_rug);
	// --- le lacrime di ruggine sotto i punti dove il ferro è nudo
	float lung = (abs(nz.x) > abs(nz.z)) ? pz.z : pz.x;
	vec2 lx = dFdx(vec2(lung, pz.y));
	vec2 ly = dFdy(vec2(lung, pz.y));
	float lacrime = vert * (1.0 - m_rug);
	if (lacrime > 0.0) {
		lacrime *= smoothstep(0.30, 0.85, c.b + (ruml2(vec2(lung * 1.3, 0.2 + pz.y * 0.05), mip(lx * vec2(1.3, 0.05), ly * vec2(1.3, 0.05))) - 0.5) * 0.9);
	}
	if (lacrime > 0.0) {
		lacrime *= textureLod(colature, vec2(lung * 0.55, pz.y * 0.16 + 0.1), mip(lx * vec2(0.55, 0.16), ly * vec2(0.55, 0.16))).r;
	}
	alb = mix(alb, alb * vec3(0.62, 0.34, 0.19), clamp(lacrime * 0.95, 0.0, 0.85));
	// --- muffa e sporco negli angoli
	float muf = smoothstep(0.50, 0.78, c.g * 0.6 + (medio - 0.5) * 0.7 + (fine - 0.5) * 0.5 + 0.22);
	alb = mix(alb, vec3(0.035, 0.045, 0.030), muf * 0.72);
	alb *= mix(1.0, 0.42, c.r);
	float rgh = mix(lucido + (1.0 - grande) * 0.12, 0.62, m_sotto);
	rgh = mix(rgh, rug_rgh * 0.35 + 0.62, m_rug);
	rgh = mix(rgh, 0.85, muf * 0.6);
	// --- la vecchia linea del mare: sale sul bordo, alghe e limo sotto
	float sale = (smoothstep(0.045, 0.0, abs(dist - 0.012)) * 0.75 + smoothstep(0.16, 0.0, abs(dist - 0.05)) * 0.28) * smoothstep(0.32, 0.6, medio + fine * 0.3);
	alb = mix(alb, alb * vec3(0.50, 0.58, 0.47), sotto * 0.75);
	float alghe = sotto * smoothstep(-0.55, -0.02, dist);
	if (alghe > 0.0) {
		alghe *= smoothstep(0.42, 0.75, ruml2(uv * vec2(3.1, 1.1) + 4.0, mip(dx * vec2(3.1, 1.1), dy * vec2(3.1, 1.1))));
	}
	alb = mix(alb, vec3(0.045, 0.075, 0.030), alghe * 0.7);
	alb = mix(alb, vec3(0.62, 0.62, 0.56), sale * 0.6);
	rgh = mix(rgh, 0.92, sale * 0.8);
	// --- altezze: ogni strato ha il suo spessore, col labbro alzato
	float labbro = smoothstep(0.34, 0.40, cede) * (1.0 - m_sotto);
	float h = 0.0009 * (1.0 - m_sotto) + 0.0006 * labbro + 0.0005 * (1.0 - m_minio) + m_rug * (fine * 0.0016 + medio * 0.0010) + sale * fine * 0.0010 - ragno * 0.0006;
	h += (fine - 0.5) * 0.0003;
	// --- acqua: velo lucido e goccioline
	float um = smoothstep(0.50, 0.72, ruml2(vec2(lung * 0.45, pz.y * 0.10) + 0.7, mip(lx * vec2(0.45, 0.10), ly * vec2(0.45, 0.10))) + (bagnato - 0.5) * 0.7) * (1.0 - sale);
	vec2 gocce = vec2(0.0);
	float lontano = smoothstep(1.8, 4.0, length(VERTEX));
	if (um * (1.0 - lontano) > 0.0) {
		gocce = condensa(uv, um * 0.45) * (1.0 - m_rug * 0.6) * (1.0 - lontano);
	}
	h += gocce.x * 0.0011;
	rgh = mix(rgh, rgh * 0.45, um * 0.75);
	rgh = mix(rgh, 0.06, gocce.y);
	alb *= 1.0 - um * 0.22;
	NORMAL = rilievo(NORMAL, VERTEX, h);
	ALBEDO = alb;
	METALLIC = metallo * (1.0 - max(m_sotto, max(muf * 0.6, sale)));
	ROUGHNESS = clamp(rgh, 0.05, 1.0);
	SPECULAR = 0.5;
	AO = 1.0 - c.r * 0.55;
	AO_LIGHT_AFFECT = 0.35;
}
