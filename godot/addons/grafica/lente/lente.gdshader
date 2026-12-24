// La Lente asciutta: quasi sempre è questa. Vedi lente_comune.gdshaderinc.
shader_type canvas_item;
render_mode unshaded;
#include "lente_comune.gdshaderinc"

void fragment() {
	COLOR = vec4(lente(SCREEN_UV, SCREEN_PIXEL_SIZE, FRAGCOORD.xy), 1.0);
}
