shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Le lampadine della ribalta: vetro sporco, dentro un filamento. INSTANCE_CUSTOM.x = quanto e' accesa.
varying float acc;
void vertex() { acc = INSTANCE_CUSTOM.x; }
void fragment() {
	float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(vec3(0.20, 0.16, 0.10), vec3(0.35, 0.22, 0.10), f);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	vec3 brace = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.68, 0.30), smoothstep(0.1, 0.9, acc));
	EMISSION = brace * acc * (0.8 + 4.5 * f);
}
