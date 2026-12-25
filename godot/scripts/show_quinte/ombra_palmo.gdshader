shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// La tua ombra rubata, viva dentro il palmo di lei: una brace rosa e davanti una figurina nera con lo zaino che si dibatte.
// Il quadrato guarda sempre il giocatore (lo gira RubaOmbra). Niente texture.

uniform float acceso : hint_range(0.0, 1.0) = 0.0;
uniform vec3 brace : source_color = vec3(1.0, 0.24, 0.50);

float cap(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float t = TIME;
	// si dibatte: a scatti, poi si ferma a guardare in su, poi ricomincia
	float forza = smoothstep(0.15, 0.6, sin(t * 0.9) * 0.5 + 0.5);
	vec2 q = p - vec2(0.05 * sin(t * 7.0) * forza, -0.04 + 0.03 * sin(t * 5.0) * forza);
	float a = 0.10 * sin(t * 6.0) * forza;
	q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float s1 = sin(t * 9.0) * forza;
	float s2 = sin(t * 8.1 + 1.7) * forza;
	float d = length(q - vec2(0.0, 0.40)) - 0.095;
	d = min(d, cap(q, vec2(0.0, 0.22), vec2(0.0, -0.06), 0.115));
	d = min(d, cap(q, vec2(0.13, 0.17), vec2(0.13, -0.02), 0.06));
	d = min(d, cap(q, vec2(-0.09, 0.23), vec2(-0.31, 0.30 + 0.16 * s1), 0.036));
	d = min(d, cap(q, vec2(0.09, 0.23), vec2(0.31, 0.34 + 0.16 * s2), 0.036));
	d = min(d, cap(q, vec2(-0.05, -0.10), vec2(-0.12 - 0.07 * s2, -0.46), 0.048));
	d = min(d, cap(q, vec2(0.05, -0.10), vec2(0.12 + 0.07 * s1, -0.46), 0.048));
	float figura = 1.0 - smoothstep(-0.01, 0.02, d);
	float alone = pow(max(1.0 - r, 0.0), 1.4);
	ALBEDO = brace * (0.6 + 1.6 * alone) * (1.0 - figura) + vec3(0.004, 0.001, 0.003) * figura;
	ALPHA = acceso * max(figura * smoothstep(1.0, 0.7, r), alone * 0.85);
}
