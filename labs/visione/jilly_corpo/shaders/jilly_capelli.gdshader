// Capelli fradici: scuri alla radice, pesanti, riflesso allungato lungo la fibra; in acqua si aprono e galleggiano (oggi sono un casco rigido: un osso solo).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/jilly_vivo.gdshaderinc"
uniform bool ciocche = true;
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bagnato : hint_range(0.0, 1.0) = 0.9;
uniform float galleggia : hint_range(0.0, 1.0) = 0.0;
uniform vec3 trascina = vec3(0.0);
uniform float luce_interna = 0.6;
uniform float polvere = 0.0;
varying vec3 r;
varying float lungo;
void vertex() {
	r = vec3(CUSTOM0.x, CUSTOM0.y, CUSTOM0.w);
	lungo = ciocche ? clamp(CUSTOM1.y, 0.0, 1.0) * smoothstep(4.25, 3.85, r.y) : smoothstep(4.02, 3.45, r.y);
	float h = lungo * lungo;
	vec3 fuori = normalize(vec3(r.x, 0.0, r.z) + vec3(1e-4, 0.0, 0.0));
	vec3 q = r * 3.0 + vec3(0.0, -tempo * 0.10, tempo * 0.06);
	float viva = smoothstep(0.02, 0.60, bagnato);                                                  // la bambola asciutta è immobile al pixel; la finta si tradisce di un millimetro
	vec3 onda = viva * vec3(sin(q.y * 4.1 + q.z * 2.0 + tempo * 0.8), 0.6 * sin(q.x * 3.0 + tempo * 0.55), cos(q.y * 3.6 + q.x * 2.3 + tempo * 0.7));
	VERTEX += (trascina + onda * mix(0.003, 0.050, galleggia) + (fuori * 0.13 + vec3(0.0, 0.24, 0.0)) * galleggia) * h;
	VERTEX -= (fuori * 0.030 * bagnato * (1.0 - galleggia)) * h;                              // fradici: cadono e si stringono al viso
}
void fragment() {
	vec4 t = texture(trama, r * 3.0);
	vec3 col = texture(tex_colore, UV).rgb * (ciocche ? COLOR.rgb : vec3(0.88, 0.88, 0.90));
	float mazzi = texture(trama, vec3(r.x * 6.0, r.y * 0.6, r.z * 6.0)).b;                      // ciocche che si incollano a mazzi
	float ombra = mix(0.30, 1.0, smoothstep(0.0, 0.55, lungo)) * mix(0.55, 1.15, mazzi);
	col *= mix(1.0, 0.42, bagnato) * ombra;
	col = mix(col, vec3(0.32, 0.31, 0.29), polvere * 0.5 * t.b);
	float ag = texture(trama, r * 10.0).a;
	float goccia = smoothstep(0.22, 0.10, ag) * bagnato * smoothstep(0.5, 0.7, t.b);
	NORMAL_MAP = texture(tex_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.6;
	NORMAL = rilievo(normalize(NORMAL), VERTEX, 0.0010 * goccia + 0.0022 * mazzi);
	float buio = 1.0 - scurisci;
	ALBEDO = col * buio;
	ROUGHNESS = clamp(mix(0.55, 0.30, bagnato) + 0.12 * (t.b - 0.5) - 0.2 * goccia, 0.1, 1.0);
	SPECULAR = 0.5 * buio;
	ANISOTROPY = 0.75; ANISOTROPY_FLOW = vec2(0.0, 1.0);
	float b = battito(1.55);
	float sotto = smoothstep(3.95, 3.45, r.y);
	EMISSION = rosa * luce_interna * sotto * lungo * 0.045 * (0.3 + 1.4 * b) * buio;             // le punte prendono la luce della gola
	SSS_STRENGTH = 0.25;
	SSS_TRANSMITTANCE_COLOR = vec4(1.0, 0.55, 0.78, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.05; SSS_TRANSMITTANCE_BOOST = 0.3;
	BACKLIGHT = rosa * 0.25 * lungo * buio;
}
