shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Il nastro dei segni: nastro isolante turchese fosforescente, consumato dagli stivali.
instance uniform float acceso = 0.0;
varying vec3 v_p;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y); }
void vertex() { v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(v_p.xz * 34.0) * 0.6 + noise(v_p.xz * 120.0) * 0.4;
	float sano = smoothstep(0.24, 0.40, n);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = sano;
	ALBEDO = vec3(0.08, 0.42, 0.42) * (0.7 + 0.3 * n);
	ROUGHNESS = 0.6;
	EMISSION = vec3(0.05, 0.85, 0.80) * acceso * (0.75 + 0.25 * sin(TIME * 2.2)) * (0.6 + 0.4 * n);
}
