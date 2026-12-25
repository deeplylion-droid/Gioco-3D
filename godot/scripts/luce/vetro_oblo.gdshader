// Il vetro di un oblò: fuori c'è la tempesta. Nero e bagnato, si accende col respiro e col lampo.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

global uniform float nave_lampo;
uniform float respiro = 0.1;
uniform float sotto = 0.0;       // 1: sotto il pelo dell'acqua, verde
uniform vec3 cielo : source_color = vec3(0.30, 0.42, 0.62);
uniform vec3 mare : source_color = vec3(0.10, 0.36, 0.30);

float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	// gocce ferme e gocce che scendono
	vec2 g = vec2(UV.x * 9.0, UV.y * 7.0 - TIME * 0.12 * (0.4 + caso(vec2(floor(UV.x * 9.0), 3.0))));
	vec2 c = fract(g) - 0.5;
	float goccia = (1.0 - smoothstep(0.1, 0.32, length(c + (caso(floor(g)) - 0.5) * 0.4))) * step(0.55, caso(floor(g) + 7.0));
	vec3 fuori = mix(cielo * mix(1.0, 0.35, UV.y), mare * mix(1.0, 0.25, UV.y), sotto);
	float luce = respiro * 0.8 + nave_lampo * 2.2;
	ALBEDO = vec3(0.02, 0.025, 0.03);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	NORMAL = normalize(NORMAL + vec3(c * goccia * 1.2, 0.0));
	EMISSION = fuori * luce * (0.55 + goccia * 0.9) * (1.0 - smoothstep(0.75, 1.0, r));
}
