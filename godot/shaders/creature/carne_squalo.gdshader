shader_type spatial;
// Gengiva, lingua e cavità del mostro-squalo nuovo: le texture del modello (assets_src/mascotte/squalo2/carne.py), carne bagnata, con la luce che entra
// solo dall'apertura (bocca_luce.gdshaderinc).
render_mode cull_disabled;

#include "bocca_luce.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normali : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rugosita : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float quanto_rugosa : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	avanti_vista = (VIEW_MATRIX * vec4(avanti, 0.0)).xyz;
	coperto = 1.0;
}

void fragment() {
	ALBEDO = texture(colore, UV).rgb;
	NORMAL_MAP = texture(normali, UV).rgb;
	ROUGHNESS = quanto_rugosa * texture(rugosita, UV).g;
}
