// Il guanto di cotone e la manica di tela cerata: due stoffe, uno shader. Bagnate scuriscono e si lucidano.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normali : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_trama : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 trama_scala = vec2(60.0);
uniform float trama_forza = 0.0;
uniform float bagnato : hint_range(0.0, 1.0) = 0.0;
// Quanto la stoffa beve: 1 il cotone, 0 la cerata (l'acqua ci scivola sopra).
uniform float beve : hint_range(0.0, 1.0) = 1.0;
uniform float ruvido = 1.0;
// Il rovescio della stoffa: quasi nero dentro la manica, chiaro nell'orlo arrotolato del guanto.
uniform float rovescio = 0.12;
uniform float clip_vicino = 0.35;

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
}

void fragment() {
	vec3 col = texture(tex_colore, UV).rgb;
	vec3 orm = texture(tex_orm, UV).rgb;
	vec3 n = texture(tex_normali, UV).rgb;
	vec2 t = texture(tex_trama, UV * trama_scala).rg - 0.5;
	n.rg += t * trama_forza;
	float velo = smoothstep(0.05, 0.9, bagnato + 0.3 * orm.b * bagnato);
	ALBEDO = col * mix(1.0, mix(0.93, 0.50, beve), velo);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = clamp(orm.g * ruvido * mix(1.0, mix(0.42, 0.58, beve), velo), 0.08, 1.0);
	SPECULAR = mix(0.35, 0.55, velo * (1.0 - 0.5 * beve));
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.45;
	RIM = 0.25 * beve * (1.0 - velo);
	RIM_TINT = 0.6;
	if (!FRONT_FACING) {
		ALBEDO *= rovescio;
		SPECULAR *= rovescio;
	}
}
