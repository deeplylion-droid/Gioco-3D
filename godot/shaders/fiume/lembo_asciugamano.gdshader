// Il lembo dell'asciugamano sotto il mento, nel bordo basso dell'inquadratura (NinnaNanna): due dita di spugna fuori fuoco. Un rettangolo
// attaccato alla camera; la spugna è la texture vera dell'asciugamano, sfocata, e prende la luce della scena.
shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D spugna : source_color, filter_linear_mipmap, repeat_enable;
uniform float forza = 0.0;

void fragment() {
	// il bordo: una piega larga e una piccola, molto morbido
	float x = UV.x - 0.5;
	float orlo = 0.22 + 0.55 * x * x + 0.035 * sin(x * 9.0 + 0.7) + 0.012 * sin(x * 31.0);
	vec3 c = textureLod(spugna, vec2(UV.x * 0.8 + 0.1, UV.y * 0.35 + 0.05), 4.0).rgb;
	float giu = UV.y - orlo;
	ALBEDO = c * mix(0.75, 1.0, smoothstep(0.0, 0.2, giu));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * vec3(0.05, 0.05, 0.13);
	ALPHA = smoothstep(-0.06, 0.10, giu) * forza;
}
