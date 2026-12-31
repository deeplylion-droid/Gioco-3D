shader_type spatial;
// La pelle del mostro-squalo nuovo: come il materiale di serie (le stesse texture, la stessa luce), ma labbra e denti scolpiti non si accendono con la luce che
// sta dietro la testa (bocca_luce.gdshaderinc; quanto sono coperti lo dice il modello, UV2.x: assets_src/mascotte/squalo2/ombra.py).
render_mode cull_back;

#include "bocca_luce.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normali : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rugosita : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float quanto_rugosa : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	avanti_vista = (VIEW_MATRIX * vec4(avanti, 0.0)).xyz;
	coperto = UV2.x;
}

void fragment() {
	ALBEDO = texture(colore, UV).rgb;
	NORMAL_MAP = texture(normali, UV).rgb;
	ROUGHNESS = quanto_rugosa * texture(rugosita, UV).g;
}
