shader_type spatial;
render_mode specular_schlick_ggx;
uniform float pupilla = 0.32;
uniform float luce = 0.9;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
varying vec3 o;
void vertex() { o = normalize(VERTEX); }
void fragment() {
	float r = acos(clamp(o.z, -1.0, 1.0)) / 0.95; float a = atan(o.y, o.x);
	float f = texture(rumore, vec2(a * 1.6, r * 0.10)).r;
	float ir = smoothstep(0.80, 0.77, r); float pu = smoothstep(pupilla + 0.03, pupilla, r);
	vec3 c = mix(vec3(0.72, 0.62, 0.66), vec3(0.95, 0.30, 0.52) * (0.45 + 0.9 * f), ir);
	c = mix(c, vec3(0.12, 0.02, 0.06), smoothstep(0.70, 0.79, r) * ir); c = mix(c, vec3(0.0), pu);
	ALBEDO = c * 0.7; EMISSION = c * (ir * (1.0 - pu) + 0.10 * (1.0 - ir)) * luce; ROUGHNESS = 0.04; SPECULAR = 0.7;
}
