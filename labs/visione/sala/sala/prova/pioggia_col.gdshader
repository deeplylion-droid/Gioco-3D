// La colonna di pioggia sotto una lastra rotta: si vede solo quando qualcosa la illumina (respiro, lampo, luna).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 colore : source_color = vec3(0.7, 0.8, 0.95);
uniform float forza = 0.2;
uniform float tempo = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float u = UV.x * 46.0; float k = floor(u); float f = h(vec2(k, 1.0));
	float v = fract(UV.y * 4.0 * (0.7 + 0.6 * f) - tempo * (2.0 + f) + f * 7.0);
	float s = smoothstep(0.0, 0.02, v) * smoothstep(0.45, 0.1, v);
	float w = smoothstep(0.35, 0.0, abs(fract(u) - 0.5)) * step(0.25, h(vec2(k, 3.0)));
	ALBEDO = colore * forza * s * w;
}
