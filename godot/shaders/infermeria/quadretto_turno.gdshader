shader_type spatial;
// Il quadretto che chiama i pazienti (TurnoInfermeria): un vetro opalino acceso da dietro col disegno di chi tocca. Quando
// cambia, il disegno vecchio scorre via verso l'alto e arriva il nuovo.
render_mode unshaded;

uniform sampler2D disegni : source_color, filter_linear_mipmap;
uniform float da = 0.0;
uniform float a = 0.0;
uniform float giro : hint_range(0.0, 1.0) = 1.0;
uniform float luce = 1.0;

vec4 figura(float quale, vec2 q) {
	float dentro = step(0.0, q.y) * step(q.y, 1.0);
	vec4 c = texture(disegni, vec2((quale + clamp(q.x, 0.01, 0.99)) / 7.0, clamp(q.y, 0.0, 1.0)));
	return vec4(c.rgb, c.a * dentro);
}

void fragment() {
	vec2 q = (UV - 0.5) * 1.12 + 0.5;
	float g = giro * giro * (3.0 - 2.0 * giro);
	vec4 d = figura(da, q + vec2(0.0, g));
	vec4 n = figura(a, q + vec2(0.0, g - 1.0));
	vec3 vetro = vec3(1.0, 0.90, 0.70) * (1.0 - 0.55 * smoothstep(0.15, 0.75, length(UV - 0.5)));
	vec3 c = mix(vetro, vetro * d.rgb, d.a);
	c = mix(c, vetro * n.rgb, n.a);
	ALBEDO = c * luce + vec3(0.012, 0.011, 0.009) * (1.0 - luce);
}
