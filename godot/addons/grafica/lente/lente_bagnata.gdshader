// La Lente con tutti gli effetti. Vedi lente_comune.gdshaderinc.
shader_type canvas_item;
render_mode unshaded;
#define BAGNATA
#include "lente_comune.gdshaderinc"

void fragment() {
	COLOR = vec4(lente(SCREEN_UV, SCREEN_PIXEL_SIZE, FRAGCOORD.xy), 1.0);
}
