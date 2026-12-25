// I cerchi e gli schizzi dove la pioggia dei buchi tocca terra: una piastra per buco (stessa MultiMesh per tutti), che segue
// il punto d'arrivo lungo nave_giu. La base dell'istanza: x e z le misure, y quanto è alta la caduta sopra la piastra.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
varying vec3 v_w;
uniform float cella = 0.16;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 via = nave_giu.xz / max(-nave_giu.y, 0.2) * MODEL_MATRIX[1].y;
	v_w = o + vec3(VERTEX.x * MODEL_MATRIX[0].x + via.x, 0.0, VERTEX.z * MODEL_MATRIX[2].z + via.y);
	VERTEX = (VIEW_MATRIX * vec4(v_w, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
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
	// da lontano le celle sono più piccole di due pixel: sfumano invece di scintillare
	float px = 1.0 / max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	acc *= smoothstep(1.5, 5.0, px);
	ALBEDO = vec3(0.6, 0.68, 0.75);
	ROUGHNESS = 0.1;
	EMISSION = vec3(0.6, 0.7, 0.85) * (0.05 + 1.5 * nave_lampo);
	ALPHA = clamp(acc, 0.0, 1.0) * smoothstep(1.0, 0.55, r) * nave_acqua.x * (1.0 - nave_acqua.w) * 0.6;
}
