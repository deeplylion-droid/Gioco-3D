// Il ferro della cupola dopo il blackout: le texture di sempre, più la luce di lei nei costoloni (campana.gdshaderinc).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://assets/shaders/sala/campana.gdshaderinc"
uniform sampler2D tinta : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// senza texture (il ferro delle Superfici): vernice scura, piena
uniform float liscio = 0.0;
uniform vec3 vernice : source_color = vec3(0.26, 0.27, 0.26);
uniform float energia = 2.4;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	Campana c = campana(wp);
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = mix(texture(tinta, UV).rgb, vernice, liscio) * COLOR.rgb * (1.0 - 0.9 * c.buio);
	ROUGHNESS = mix(o.g, 0.5, liscio);
	METALLIC = o.b * (1.0 - liscio);
	NORMAL_MAP = texture(rilievo, UV).rgb;
	// i costoloni accesi, gli anelli appena; da occhio il ferro è solo una venatura dell'iride
	vec3 respiro = mix(rosa, cuore, clamp(c.onda * c.costola * 0.8, 0.0, 1.0)) * c.luce * mix(0.07, 1.0, c.costola);
	vec3 occhio = mix(rosa, cuore, pow(1.0 - c.dentro, 2.5) * 0.7) * c.occhio * mix(0.35, 0.75, c.costola);
	EMISSION = mix(respiro * energia, occhio * 1.5, iride);
}
