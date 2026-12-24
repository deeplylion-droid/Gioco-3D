// Il nastro d'acqua di lei: un cordone rosa, lucido e pieno di puntini, che stringe e lascia il polso del giocatore.
// UV.x attorno, UV.y lungo il nastro in metri. COLOR.r = quanto è sottile.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 rosa = vec3(1.0, 0.055, 0.27);
uniform float forza = 0.5;
uniform float clip_vicino = 0.35;

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
}

void fragment() {
	float l = UV.y;
	// l'acqua che scorre dentro, verso di lei
	float onda = 0.5 + 0.5 * sin(l * 62.0 - TIME * 6.0 + sin(l * 23.0 + TIME * 1.7) * 1.6);
	vec2 g = vec2(UV.x * 6.0, l / 0.0074);
	g.x += 0.5 * step(1.0, mod(g.y, 2.0));
	float p = 1.0 - smoothstep(0.10, 0.26, length(fract(g) - 0.5));
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(sin(l * 260.0 + TIME * 3.0) * 0.16, sin(l * 190.0 - TIME * 4.0) * 0.16, sin(l * 120.0) * 0.1, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.4);
	NORMAL = n;
	ALBEDO = vec3(0.10, 0.004, 0.025);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	EMISSION = rosa * forza * (0.035 + 0.10 * onda + 0.42 * fr + 0.75 * p * (0.35 + 0.65 * onda));
	// al centro si vede attraverso, al bordo è piena
	ALPHA = clamp(0.42 + 0.5 * fr + 0.45 * p, 0.0, 1.0);
}
