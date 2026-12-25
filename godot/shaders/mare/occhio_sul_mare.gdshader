shader_type spatial;
// L'occhio nel mare visto dal cielo (l'anello delle condotte): lo stesso disegno di occhio_mare, ma i bordi si perdono
// nelle onde vere che ha sotto, invece che nel verde di chi sta sott'acqua.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "occhio_mare.gdshaderinc"
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	// il pelo dell'acqua ci passa sopra: lo muove e lo copre a chiazze
	float onda = nave_rumore(wp.xz * 0.16 + vec2(nave_moto.w * 0.5, 0.0));
	float onda2 = nave_rumore(wp.xz * 0.55 - vec2(0.0, nave_moto.w * 0.8));
	vec4 c = occhio_disegno(UV + (vec2(onda, onda2) - 0.5) * vec2(0.022, 0.045));
	float sfuma = smoothstep(1.0, 0.55, length(q));
	ALBEDO = c.rgb * mix(0.55, 1.1, onda);
	ALPHA = clamp(c.a * sfuma * smoothstep(0.0, 0.15, apre) * mix(0.72, 1.0, smoothstep(0.25, 0.6, onda2)), 0.0, 1.0);
}
