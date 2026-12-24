// I cerchi dove la pioggia del buco tocca terra: una piastra piana per buco che segue il punto d'arrivo (lungo nave_giu).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled;
#include "res://nave/nave_comune.gdshaderinc"
varying vec3 v_w;
uniform float cella = 0.16;
void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	vec2 p = v_w.xz / cella;
	float acc = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 pk = p * (1.0 + 0.7 * float(k)) + float(k) * 5.3;
		vec2 c = floor(pk);
		float h = nave_hash(c);
		float giro = nave_moto.w * (1.6 + h) + h * 9.0;
		vec2 o = vec2(nave_hash(c + floor(giro) * 1.7), nave_hash(c + 3.1 + floor(giro) * 2.3)) * 0.6 + 0.2;
		float f = fract(giro);
		float d = length(fract(pk) - o);
		acc += smoothstep(0.07, 0.0, abs(d - f * 0.42)) * (1.0 - f) * (1.0 - f);
		acc += smoothstep(0.12, 0.0, d) * step(f, 0.12) * 1.5;
	}
	ALBEDO = vec3(0.6, 0.68, 0.75);
	ROUGHNESS = 0.1;
	EMISSION = vec3(0.6, 0.7, 0.85) * (0.03 + 0.9 * nave_cielo.x);
	ALPHA = clamp(acc, 0.0, 1.0) * smoothstep(1.0, 0.55, r) * nave_cielo.z * 0.6;
}
