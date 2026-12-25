// I tentacoli di lei nel titolo: quelli vivi (medusa_tentacoli.gdshader, stesso aspetto), ma le vene si accendono solo sotto
// il pelo dell'acqua (più `sale` metri nella possessione); sopra resta la bambola. Se quello cambia, si rifà da lì.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://assets/models/medusa/medusa_vivo.gdshaderinc"
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_luce : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float pelo = 2.0;
uniform float vita = 5.0;
uniform float sale = 0.0;
uniform float luce_ferma = 0.22;
uniform vec3 tinta = vec3(1.0, 0.30, 0.58);
varying float y_mondo;
varying vec3 r;
varying float mezzo;                                                                  // mezza larghezza (m); 0: la frangia della campana
varying vec4 giro;                                                                    // lungo, occlusione, ventose dalla radice, giro (0 sotto, 1 dorso)
void vertex() {
	r = CUSTOM0.xyz;
	mezzo = CUSTOM0.w;
	giro = CUSTOM1;
	y_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float lungo = clamp(1.95 - r.y, 0.0, 2.2);                                          // m dalla campana (posa di riposo)
	vec4 t = texture(trama, r * 4.0);
	float b = battito(0.9 + lungo);
	vec3 col = texture(tex_colore, UV).rgb;
	vec3 vena = texture(tex_luce, UV).rgb;
	float rg = mix(0.08, 0.38, smoothstep(0.35, 0.75, t.b)) * bagnato;
	float ag = texture(trama, r * 9.0 + 0.3).a;
	float goccia = rg > 0.03 ? sqrt(max(1.0 - (ag * ag) / (rg * rg), 0.0)) : 0.0;
	float velo = smoothstep(0.45, 0.95, texture(trama, vec3(r.x * 4.0, r.y * 0.5 + TIME * 0.05, r.z * 4.0)).g) * bagnato;
	// le ventose: due file alternate, piccole verso la punta; un orlo che si alza e un pozzetto più chiaro
	float vent = 0.0;
	float orlo = 0.0;
	float pozzo = 0.0;
	float vicino = 1.0 - smoothstep(5.0, 9.0, length(VERTEX));
	if (mezzo > 0.001 && giro.w < 0.42 && vicino > 0.0) {
		vec2 c = vec2(fract(giro.z * 1.25) - 0.5, 0.0) / 1.25;
		float lato = giro.w * 2.55;                                                       // in mezze larghezze, da metà
		float fila = abs(lato - 0.42);
		float dv = length(vec2(c.x, fila));
		vent = (1.0 - smoothstep(0.30, 0.36, dv)) * smoothstep(0.98, 0.88, giro.x) * vicino;
		orlo = exp(-pow((dv - 0.25) / 0.060, 2.0)) * vent;
		pozzo = (1.0 - smoothstep(0.04, 0.22, dv)) * vent;
	}
	float ventre = (1.0 - smoothstep(0.30, 0.55, giro.w)) * step(0.001, mezzo);
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8 * (1.0 - 0.7 * velo);
	NORMAL = rilievo(normalize(NORMAL), VERTEX, 0.0010 * goccia + 0.0006 * velo + mezzo * (0.13 * orlo - 0.16 * pozzo) + mezzo * 0.05 * t.b);
	float buio = 1.0 - scurisci;
	// cellule urticanti: puntini che si accendono quando ha fame
	float punti = smoothstep(0.20, 0.05, texture(trama, r * 13.0 + 0.6).a) * step(0.55, t.b) * fame * (0.35 + 0.65 * sin(TIME * 9.0 + t.b * 60.0));
	col = mix(col, col * vec3(1.35, 1.7, 1.55) + vec3(0.05, 0.012, 0.025), 0.75 * ventre);         // sotto è più chiaro, come nei polpi
	col = mix(col, vec3(0.62, 0.24, 0.34), 0.55 * orlo);
	col *= 1.0 - 0.72 * pozzo;
	col *= mix(0.45, 1.0, smoothstep(0.0, 0.65, giro.y));
	vena *= 1.0 - ventre;
	ALBEDO = col * mix(1.0, 0.72, bagnato * 0.5) * buio;
	ROUGHNESS = clamp(0.26 + 0.18 * (t.b - 0.5) - 0.18 * velo - 0.2 * step(0.02, goccia), 0.07, 1.0);
	SPECULAR = 0.5 * buio;
	RIM = 0.35; RIM_TINT = 0.7;
	CLEARCOAT = 0.7 * bagnato * buio; CLEARCOAT_ROUGHNESS = 0.10 + 0.20 * t.b;
	// la carne sottile lascia passare la sua luce: gli orli e le punte
	float fino = 1.0 - smoothstep(0.004, 0.050, mezzo);
	float taglio = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	vena += lei_rosa * vec3(0.55, 0.30, 0.45) * luce * step(0.001, mezzo) * (0.10 * taglio + 0.05 * fino + 0.22 * pozzo * b);
	// la quota della luce: sotto è viva, sopra spenta, e il fronte che sale è il più chiaro
	float q = pelo + sale;
	float m = 1.0 - smoothstep(q - 0.14, q + 0.02, y_mondo);
	float fronte = exp(-abs(y_mondo - q + 0.08) * 14.0) * smoothstep(0.0, 0.05, sale);
	float onda = 0.72 + 0.28 * sin(y_mondo * 8.0 - TIME * 2.2) + 0.8 * b;
	// una riga bagnata subito sopra il pelo
	float umido = 1.0 - smoothstep(0.0, 0.10, y_mondo - pelo);
	ROUGHNESS = mix(ROUGHNESS, 0.07, umido);
	EMISSION = (vena * (luce_ferma + tinta * (m * onda + fronte * 1.6) * vita) + lei_rosa * max(punti, 0.0) * 1.2) * buio;
	SSS_STRENGTH = 0.6;
	SSS_TRANSMITTANCE_COLOR = vec4(1.0, 0.32, 0.58, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.12; SSS_TRANSMITTANCE_BOOST = 0.35;
	BACKLIGHT = vec3(0.6, 0.1, 0.3) * (0.6 + 0.8 * fino) * buio;
}
