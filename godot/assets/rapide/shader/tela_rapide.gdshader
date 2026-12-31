shader_type spatial;
// La tela del tramonto (e la calotta nera sopra): solo emissione, si muove appena.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://assets/rapide/shader/cielo_rapide.gdshaderinc"
uniform float forza = 1.0;
varying vec3 v_r;
// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	v_r = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - rap_origine;
	float a = atan(v_r.z - RAP_C.y, v_r.x - RAP_C.x);
	VERTEX += NORMAL * 0.07 * sin(adesso() * 0.5 + a * 9.0) * sin(v_r.y * 0.5);
}
void fragment() {
	float a = atan(v_r.z - RAP_C.y, v_r.x - RAP_C.x);
	vec3 c = cielo_rapide(a, v_r.y, 1.0) * forza;
	c *= smoothstep(9.6, 8.2, v_r.y);
	ALBEDO = c;
}
