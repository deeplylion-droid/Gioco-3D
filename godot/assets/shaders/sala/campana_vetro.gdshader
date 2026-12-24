// Il vetro della cupola dopo il blackout: vetro bagnato che, quando la campana respira, diventa una membrana con le vene.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
#include "res://assets/shaders/sala/campana.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform float opacita = 0.14;
uniform float lampo = 0.0;      // lo muove Tempesta, come il vetro di prima
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	Campana c = campana(wp);
	vec2 q = wp.xz - centro;
	// vene sottili che si dividono scendendo
	float piega = cm_n(q * 0.9) * 2.0;
	float v1 = 1.0 - smoothstep(0.0, 0.055, abs(cm_n(q * 1.15 + piega) - 0.5));
	float v2 = 1.0 - smoothstep(0.0, 0.07, abs(cm_n(q * 2.9 - piega) - 0.5));
	float velo = pow(1.0 - c.lastra, 3.0) * 0.75 + v1 * 0.34 + v2 * 0.12 * c.r + 0.07;
	ALBEDO = mix(colore, vec3(0.003), c.buio);
	ALPHA = clamp(opacita + min(c.luce, 1.0) * 0.3 + 0.75 * iride * clamp(c.occhio, 0.0, 1.0) + 0.93 * c.buio, 0.0, 1.0);
	ROUGHNESS = mix(0.08, 0.6, max(c.buio, min(c.luce, 1.0) * 0.5));
	SPECULAR = 0.5 * (1.0 - c.buio);
	vec3 respiro = mix(rosa, cuore, v1 * c.onda * 0.5) * c.luce * velo * 0.55;
	vec3 occhio = mix(rosa, vec3(1.0, 0.66, 0.84), pow(1.0 - c.dentro, 2.5)) * c.occhio * 1.25;
	EMISSION = mix(respiro, occhio, iride) + colore_lampo * lampo * 0.02 * (1.0 - c.buio);
}
