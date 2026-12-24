shader_type spatial;
// La fiamma finta: due lembi di seta con un ventilatore sotto e una lampadina arancione. aria = 0: si affloscia.
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float aria = 1.0;
instance uniform float fase = 0.0;
varying float k;
void vertex() {
	k = UV.y; float t = TIME * 5.0 + fase * 17.0;
	vec3 su = VERTEX; su.x += (sin(t + k * 5.0) * 0.045 + sin(t * 1.7 + k * 9.0) * 0.022) * k * k * 2.0; su.z += sin(t * 1.3 + k * 6.0 + 2.0) * 0.05 * k * k; su.y *= 0.90 + 0.10 * sin(t * 0.8);
	vec3 giu = vec3(VERTEX.x * 1.1 + 0.14 * k, 0.07 * sin(k * 3.1) - 0.24 * k * k, VERTEX.z + 0.08 * k); VERTEX = mix(giu, su, aria);
}
void fragment() {
	vec3 c = mix(vec3(2.4, 0.85, 0.09), vec3(1.5, 0.16, 0.008), smoothstep(0.05, 0.95, k)); ALBEDO = c * (0.92 + 0.08 * sin(UV.x * 30.0)) * mix(0.02, 1.0, aria) * (0.5 + 0.7 * (1.0 - abs(UV.x - 0.5) * 2.0));
}
