// Il lembo dell'asciugamano sotto il mento, nel bordo basso dell'inquadratura (NinnaNanna): due dita di spugna fuori fuoco. Un rettangolo
// attaccato alla camera: la spugna bianca con la riga blu, sfocata, nel rosa di lei come il resto dell'asciugamano.
shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, unshaded;

uniform sampler2D spugna : source_color, filter_linear_mipmap, repeat_enable;
uniform float forza = 0.0;

void fragment() {
	// l'orlo: una piega larga che sale verso i lati e due piccole, molto morbido
	float x = UV.x - 0.5;
	float orlo = 0.10 + 0.9 * x * x + 0.05 * sin(x * 11.0 + 0.7) + 0.02 * sin(x * 29.0);
	float giu = UV.y - orlo;
	float grana = textureLod(spugna, UV * vec2(0.9, 0.22) + 0.05, 1.0).g;
	float riga = smoothstep(0.13, 0.19, giu) * (1.0 - smoothstep(0.30, 0.36, giu));
	vec3 c = mix(vec3(0.62, 0.40, 0.60), vec3(0.07, 0.07, 0.34), riga) * (0.75 + 0.5 * grana);
	// la luce viene da lei, a destra; l'orlo gira e si scurisce
	c *= mix(0.45, 1.0, UV.x) * mix(0.55, 1.0, smoothstep(0.0, 0.10, giu));
	ALBEDO = c * 0.55;
	ALPHA = smoothstep(-0.05, 0.06, giu) * forza;
}
