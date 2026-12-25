// La mano dei bambini: il disegno si traccia da solo (mappa del tempo dei tratti), poi «bolle» a 6 disegni al secondo fra
// tre varianti fatte dalla stessa mano, e se ne va consumandosi dallo stesso capo da cui è nato. La usa DisegnoPastello.
shader_type canvas_item;

uniform sampler2D variante_b : filter_linear_mipmap;
uniform sampler2D variante_c : filter_linear_mipmap;
uniform sampler2D quando : filter_linear;             // 0-1: l'ordine dei tratti
uniform float traccia : hint_range(0.0, 1.0) = 1.0;   // 0 niente, 1 tutto
uniform float via : hint_range(0.0, 1.0) = 0.0;       // 1 sparito
uniform float mano = 0.0;                             // 0, 1 o 2: quale delle tre
uniform float buio : hint_range(0.0, 1.0) = 0.0;      // un'ombra morbida dietro, per staccarlo dal chiaro

void fragment() {
	vec4 t;
	if (mano < 0.5) {
		t = texture(TEXTURE, UV);
	} else if (mano < 1.5) {
		t = texture(variante_b, UV);
	} else {
		t = texture(variante_c, UV);
	}
	float q = texture(quando, UV).r;
	float su = smoothstep(q - 0.02, q + 0.02, traccia * 1.05 - 0.02);
	float giu = 1.0 - smoothstep(q - 0.03, q + 0.03, via * 1.08 - 0.03);
	float a = t.a * su * giu;
	float d = length(UV - 0.5) * 2.0;
	float ombra = buio * (1.0 - smoothstep(0.35, 1.0, d)) * min(traccia, 1.0 - via);
	float tot = a + ombra * (1.0 - a);
	// (COLOR parte già con la texture dentro: si riscrive, non si moltiplica; modulate lo mette il motore dopo)
	COLOR = vec4(mix(vec3(0.03, 0.028, 0.04), t.rgb, a / max(tot, 0.0001)), tot);
}
