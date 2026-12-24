// La stampa della foto ricordo: cornice di Polaroid, pellicola istantanea bagnata. TEXTURE = la foto; UV della carta.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D foto : source_color, filter_linear;
uniform sampler2D rumore : repeat_enable, filter_linear;
uniform float seme = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seme) * 43758.5453); }
void fragment() {
	vec2 px = UV * vec2(1024.0, 1245.0);
	float n = texture(rumore, UV * vec2(1.0, 1.21) * 1.3 + seme * 0.13).r;
	vec3 carta = vec3(0.885, 0.87, 0.82) * mix(0.965, 1.02, n);
	// il bagnato ha gonfiato il bordo e lasciato l'alone
	float al = smoothstep(0.52, 0.56, n) * (1.0 - smoothstep(0.56, 0.62, n));
	carta *= 1.0 - 0.02 * al;
	vec2 q = (px - vec2(60.0, 66.0)) / 904.0;
	vec2 b = min(q, 1.0 - q);
	float dentro = smoothstep(-0.0012, 0.0012, min(b.x, b.y));
	vec3 f = texture(foto, q).rgb;
	// un velo di fuori registro sui bordi, come le istantanee vecchie
	f.r = mix(f.r, texture(foto, q + (q - 0.5) * 0.004).r, 0.8);
	f = mix(f, f * f * (3.0 - 2.0 * f), 0.45);
	f *= 1.0 - 0.72 * smoothstep(0.40, 0.80, length(q - 0.5));
	float g = (h(px) - 0.5) * 0.05;
	f = vec3(0.050, 0.040, 0.056) + f * vec3(0.95, 0.92, 0.86) + g;
	float m = texture(rumore, q * 0.9 + seme * 0.37).r;
	f += vec3(0.9, 0.95, 1.0) * 0.05 * smoothstep(0.62, 0.78, m);
	f += vec3(0.05) * smoothstep(0.0, 0.03, 0.03 - min(b.x, b.y));
	COLOR = vec4(mix(carta, f, dentro), 1.0);
}
