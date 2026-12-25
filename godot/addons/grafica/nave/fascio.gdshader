// Il cono di luce nell'aria di una lampada o di una fessura, finto (nessuna nebbia volumetrica): si somma, sfuma sui bordi,
// lontano dalla lampada e vicino agli occhi, con la polvere che ci passa dentro. È l'unica aria del preset basso.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.2, 0.1);
uniform float forza = 0.25;
uniform sampler2D profondita_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 v_w;
void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// UV.y: 0 alla lampada, 1 in fondo
	float taglio = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = pow(taglio, 1.8) * pow(max(1.0 - UV.y, 0.0), 1.5) * smoothstep(0.0, 0.04, UV.y);
	vec3 p = v_w * 1.7 + nave_giu.xyz * nave_moto.w * -0.05;
	float fumo = 0.55 + 0.9 * nave_fbm3(vec2(p.x + p.z * 0.7, p.y + p.z * 0.4 + nave_moto.w * 0.03));
	float raw = textureLod(profondita_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	a *= smoothstep(0.0, 0.5, VERTEX.z - v.z / v.w);          // niente bordo dove entra nel pavimento
	a *= smoothstep(0.4, 2.2, -VERTEX.z);                     // sfuma quando ci si entra
	ALBEDO = colore * a * fumo * forza;
}
