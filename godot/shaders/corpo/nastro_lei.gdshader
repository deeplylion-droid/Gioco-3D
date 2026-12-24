// Il nastro d'acqua di lei: un cordone rosa, lucido e pieno di puntini, che stringe e lascia il polso del giocatore.
// UV.x attorno, UV.y lungo il nastro in metri. COLOR.r = quanto è sottile.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 rosa = vec3(1.0, 0.12, 0.36);
uniform float forza = 0.5;
uniform float clip_vicino = 0.35;

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
}

void fragment() {
	float l = UV.y;
	float onda = 0.5 + 0.5 * sin(l * 46.0 - TIME * 7.0 + sin(l * 17.0 + TIME * 2.0) * 1.4);
	// i puntini a scaletta: gli stessi che lascia sulla pelle
	vec2 g = vec2(UV.x * 7.0, l / 0.0058);
	g.x += 0.5 * step(1.0, mod(g.y, 2.0));
	float p = 1.0 - smoothstep(0.16, 0.28, length(fract(g) - 0.5));
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(vec3(0.20, 0.015, 0.06), vec3(0.55, 0.12, 0.24), onda * 0.5);
	ROUGHNESS = 0.07;
	SPECULAR = 0.75;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(sin(l * 240.0 + TIME * 3.0) * 0.10, sin(l * 170.0 - TIME * 4.0) * 0.10, 0.0, 0.0)).xyz);
	EMISSION = rosa * forza * (0.16 + 0.22 * onda + 0.55 * bordo + 0.9 * p * (0.6 + 0.4 * onda));
}
