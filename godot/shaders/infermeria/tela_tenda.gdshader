shader_type spatial;
// La tela della tenda dell'infermeria: la luce che le arriva da dietro passa, coi suoi buchi d'ombra (RicoveroInfermeria).
render_mode cull_disabled;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float passa = 0.85;

void fragment() {
	vec3 c = texture(colore, UV).rgb * tinta.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = c * passa;
}
