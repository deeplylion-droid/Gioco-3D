// La mano dei bambini: il disegno si traccia da solo (mappa del tempo dei tratti) e il segno "bolle" a 6 fotogrammi al
// secondo fra tre varianti dello stesso disegno. Si toglie consumandosi dalla stessa parte da cui e nato.
shader_type canvas_item;
uniform sampler2D variante_b : source_color, filter_linear_mipmap;
uniform sampler2D variante_c : source_color, filter_linear_mipmap;
uniform sampler2D quando : filter_linear_mipmap;     // 0..1: l'ordine dei tratti
uniform float traccia : hint_range(0.0, 1.0) = 1.0;  // 0 niente, 1 tutto
uniform float via : hint_range(0.0, 1.0) = 0.0;      // 1 = sparito
uniform float tempo = 0.0;
uniform float bolle_al_secondo = 6.0;                // 0 con "meno movimento"
void fragment() {
	float k = mod(floor(tempo * bolle_al_secondo), 3.0);
	vec4 a = texture(TEXTURE, UV);
	vec4 b = texture(variante_b, UV);
	vec4 c = texture(variante_c, UV);
	vec4 t = k < 0.5 ? a : (k < 1.5 ? b : c);
	float q = texture(quando, UV).r;
	float su = smoothstep(q - 0.015, q + 0.015, traccia * 1.03);
	float giu = 1.0 - smoothstep(q - 0.02, q + 0.02, via * 1.04);
	COLOR = vec4(t.rgb, t.a * su * giu);
}
