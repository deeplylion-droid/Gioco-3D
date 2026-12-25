// I muri che piangono sopra un materiale qualsiasi (material_overlay): per le zone che non usano le superfici della nave. Scurisce
// e lucida dove scorrono i rivoli, e basta. Quanto lo dice la ZonaNave della stanza (nave_acqua.y).
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
varying vec3 v_w;
varying vec3 v_n;
void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 velo = nave_velo(v_w, v_n, nave_acqua.y, length(fwidth(v_w)));
	ALBEDO = vec3(0.012, 0.015, 0.016);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, velo.y * 0.9, 0.0, 0.0)).xyz);
	ALPHA = clamp(velo.x * 0.5 + velo.y * 0.25, 0.0, 0.7);
}
