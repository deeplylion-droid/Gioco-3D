// La luce delle pozze sull'arredo della stanza (material_overlay): additiva, sopra il materiale vero.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/pozze/pozze_luce.gdshaderinc"

uniform float resa = 0.22;
varying vec3 v_mondo;
varying vec3 v_norm;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_norm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 p = (mondo_a_griglia * vec4(v_mondo, 1.0)).xyz;
	vec3 n = normalize(v_norm);
	ALBEDO = (pozze_somma(p, n) + media * 0.03) * resa * forza;
}
