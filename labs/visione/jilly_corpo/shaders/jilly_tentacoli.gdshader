// I tentacoli approvati (colore, vena, normal, traslucenza uguali) con in piu': l'onda del battito che scende, il velo d'acqua, le punte che scintillano.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/jilly_vivo.gdshaderinc"
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_luce : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bagnato : hint_range(0.0, 1.0) = 0.9;
uniform float luce_vena = 1.5;
uniform float fame : hint_range(0.0, 1.0) = 0.0;
varying vec3 r;
varying vec4 dati;
void vertex() { r = vec3(CUSTOM0.x, CUSTOM0.y, CUSTOM0.w); dati = CUSTOM1; }
void fragment() {
	float lungo = clamp(1.95 - r.y, 0.0, 2.2);                                          // m dalla campana (posa di riposo)
	vec4 t = texture(trama, r * 4.0);
	float b = battito(0.9 + lungo);
	vec3 col = texture(tex_colore, UV).rgb;
	vec3 vena = texture(tex_luce, UV).rgb;
	float rg = mix(0.08, 0.38, smoothstep(0.35, 0.75, t.b)) * bagnato;
	float ag = texture(trama, r * 9.0 + 0.3).a;
	float goccia = rg > 0.03 ? sqrt(max(1.0 - (ag * ag) / (rg * rg), 0.0)) : 0.0;
	float velo = smoothstep(0.45, 0.95, texture(trama, vec3(r.x * 4.0, r.y * 0.5 + tempo * 0.05, r.z * 4.0)).g) * bagnato;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8 * (1.0 - 0.7 * velo);
	NORMAL = rilievo(normalize(NORMAL), VERTEX, 0.0010 * goccia + 0.0006 * velo);
	float buio = 1.0 - scurisci;
	// cellule urticanti: puntini che si accendono quando ha fame
	float punti = smoothstep(0.20, 0.05, texture(trama, r * 13.0 + 0.6).a) * step(0.55, t.b) * fame * (0.35 + 0.65 * sin(tempo * 9.0 + t.b * 60.0));
	ALBEDO = col * mix(1.0, 0.72, bagnato * 0.5) * buio;
	ROUGHNESS = clamp(0.26 + 0.18 * (t.b - 0.5) - 0.18 * velo - 0.2 * step(0.02, goccia), 0.07, 1.0);
	SPECULAR = 0.5 * buio;
	RIM = 0.35; RIM_TINT = 0.7;
	CLEARCOAT = 0.7 * bagnato * buio; CLEARCOAT_ROUGHNESS = 0.10 + 0.20 * t.b;
	EMISSION = (vena * luce_vena * (0.45 + 1.9 * b) + rosa * max(punti, 0.0) * 1.2) * buio;
	SSS_STRENGTH = 0.6;
	SSS_TRANSMITTANCE_COLOR = vec4(1.0, 0.32, 0.58, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.12; SSS_TRANSMITTANCE_BOOST = 0.35;
	BACKLIGHT = vec3(0.6, 0.1, 0.3) * buio;
}
