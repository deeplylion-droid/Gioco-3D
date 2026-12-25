shader_type spatial;
// Plastica scolorita dal sale; con la luce di lei sotto si accende del suo rosa, dal basso.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float rosa = 0.0;
varying float alto;
void vertex() { alto = VERTEX.y; }
void fragment() {
	vec3 a = texture(tex, UV).rgb; float l = dot(a, vec3(0.3, 0.6, 0.1)); float plastica = smoothstep(0.08, 0.25, l);
	a = mix(a, vec3(l) * vec3(1.0, 0.96, 0.88), 0.7); ALBEDO = mix(a, vec3(0.95, 0.25, 0.45) * l * 1.2, rosa * plastica); ROUGHNESS = 0.55; SPECULAR = 0.4;
	EMISSION = vec3(1.0, 0.17, 0.48) * rosa * plastica * l * (0.35 + 0.9 * exp(-alto * 1.6));
}
