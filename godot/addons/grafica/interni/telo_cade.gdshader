shader_type spatial;
render_mode cull_disabled;
// Il telo del regalo che scivola giù: cede dall'alto, si allarga e si affloscia sul pavimento. cade va da 0 a 1.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform float cade : hint_range(0.0, 1.0) = 0.0;
uniform float alto = 0.86;
uniform float suolo = -0.64;      // il pavimento, rispetto all'origine del modello
uniform vec3 verso = vec3(-0.42, 0.0, 0.0);

void vertex() {
	float h = clamp(VERTEX.y / alto, 0.0, 1.0);
	float parte = (1.0 - h) * 0.22 + 0.05 * sin(VERTEX.x * 17.0 + VERTEX.z * 23.0);
	float t = clamp((cade - parte) / max(1.0 - parte, 0.05), 0.0, 1.0);
	float giu = t * t;
	vec3 fine = vec3(VERTEX.x * 1.35, suolo + 0.02 + 0.10 * h * (0.6 + 0.4 * sin(VERTEX.x * 31.0 + VERTEX.z * 19.0)), VERTEX.z * 1.35) + verso;
	vec3 mezzo = vec3(sin(VERTEX.y * 9.0 + cade * 8.0) * 0.05, 0.0, cos(VERTEX.y * 7.0 + cade * 6.0) * 0.05) * sin(3.1416 * t);
	VERTEX = mix(VERTEX, fine, giu) + mezzo;
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	NORMAL_MAP = texture(normale_tex, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
