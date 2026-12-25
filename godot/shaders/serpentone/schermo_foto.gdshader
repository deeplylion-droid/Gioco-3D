// Il televisore del baracchino: neve, poi la foto ricordo in bianco e nero caldo.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform float c_e = 0.0;
uniform float acceso = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 q = UV - 0.5;
	q *= 1.0 + 0.10 * dot(q, q);
	float salto = step(0.985, h(vec2(floor(TIME * 9.0), 1.0))) * 0.05;
	vec2 u = q + 0.5 + vec2(salto + 0.004 * sin(UV.y * 60.0 + TIME * 7.0), 0.0);
	float neve = h(floor(u * vec2(150.0, 110.0)) + floor(TIME * 24.0));
	// la foto (il riquadro dentro la cornice della stampa), in bianco e nero caldo da televisore
	vec3 f = texture(foto, vec2(0.0586, 0.053) + clamp(u, 0.0, 1.0) * vec2(0.883, 0.726)).rgb;
	vec3 col = mix(vec3(neve * 0.35), mix(vec3(dot(f, vec3(0.3, 0.55, 0.15))) * vec3(1.0, 0.82, 0.72), f, 0.45) + (neve - 0.5) * 0.14, c_e);
	col *= 0.78 + 0.22 * sin(UV.y * 420.0);
	col *= smoothstep(0.56, 0.44, max(abs(q.x), abs(q.y)));
	ALBEDO = col * acceso * 1.3;
}
