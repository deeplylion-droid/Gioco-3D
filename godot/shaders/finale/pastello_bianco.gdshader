shader_type spatial;
// Il pastello bianco: la cera respinge l'acqua, e dove il muro si bagna il disegno esce. Segnaposto della squadra tunnel
// per il finale, finche' materiali non consegna la sua cera (stessi parametri: fronte, bagnato).
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_disabled;
uniform sampler2D disegno : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/** la quota (m, mondo) a cui e' arrivata l'acqua che scende */
uniform float fronte = 1000.0;
varying vec3 wp;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(disegno, UV);
	float lungo = wp.x + wp.z;
	float lingua = (nave_rumore(vec2(lungo * 2.6, 1.0)) * 0.55 + nave_rumore(vec2(lungo * 9.0, 4.0)) * 0.25) - 0.4;
	float sotto = smoothstep(0.0, 0.16, wp.y - fronte - lingua);
	// la cera sulla grana del muro
	float grana = 0.45 + 0.75 * nave_rumore(vec2(lungo, wp.y) * 160.0);
	ALBEDO = vec3(0.90, 0.92, 0.88);
	ROUGHNESS = 0.8;
	ALPHA = clamp(t.a * grana, 0.0, 1.0) * sotto * 0.92;
}
