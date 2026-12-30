// La nebbia bassa del corridoio del risveglio: banchi scuri che strisciano sul pavimento. È quasi nera, quindi non schiarisce:
// copre, e si vede solo dove la luce di una lampada ci passa dentro.
shader_type fog;

uniform sampler3D rumore : filter_linear, repeat_enable;
uniform float densita = 0.55;
uniform vec3 colore : source_color = vec3(0.34, 0.38, 0.42);

void fog() {
	float alto = (WORLD_POSITION.y - (OBJECT_POSITION.y - SIZE.y * 0.5)) / SIZE.y;
	vec3 p = WORLD_POSITION * vec3(0.20, 0.45, 0.20);
	float n = texture(rumore, p + vec3(TIME * 0.010, -TIME * 0.005, TIME * 0.016)).r;
	float m = texture(rumore, p * 2.7 - vec3(TIME * 0.017, 0.0, TIME * 0.009)).r;
	float banco = smoothstep(0.36, 0.70, n * 0.7 + m * 0.3);
	float cima = smoothstep(1.0, 0.05, alto + (0.5 - n) * 0.8);
	vec2 q = abs(UVW.xz - 0.5) * 2.0;
	DENSITY = densita * banco * cima * smoothstep(1.0, 0.92, max(q.x, q.y));
	ALBEDO = colore;
}
