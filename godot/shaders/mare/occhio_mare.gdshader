shader_type spatial;
// L'occhio nel mare (squadra tunnel, lo usano anche torre e sala): la palpebra e' il nero del mare che ha delle pieghe.
// Lo muove OcchioMare (scripts/game/occhio_mare.gd). UV 0..1 sulla calotta.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "occhio_mare.gdshaderinc"
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	vec3 c = occhio_disegno(UV).rgb;
	// ai margini la pelle e' il mare: nessun bordo del disco
	float sfuma = smoothstep(1.0, 0.62, length(q * vec2(1.0, 0.98)));
	if (velo > 0.5) {
		vec3 o = CAMERA_POSITION_WORLD;
		vec3 v = wp - o;
		float dist = length(v);
		vec3 d = v / dist;
		vec3 mare = mare_dentro(o, d, 95.0, 8, FRAGCOORD.xy);
		vec3 davanti = mare_dentro(o, d, dist, 5, FRAGCOORD.xy) * densita;
		// (il rosso di questa cosa passa nell'acqua: e' suo)
		vec3 resta = mare_resta(dist * densita);
		resta.r = mix(resta.r, 0.78, 0.8);
		ALBEDO = mix(mare, c * resta + davanti * (0.35 + 0.65 * (1.0 - apre)), sfuma);
	} else {
		ALBEDO = c;
	}
}
