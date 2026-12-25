shader_type spatial;
render_mode unshaded, cull_back;
// La Polaroid di sempre finche' finestra = 0; una finestra sulla stanza di allora con finestra = 1.
uniform sampler2D allora : source_color, filter_linear_mipmap, repeat_disable;   // ripresa dal punto della foto
uniform vec3 base_x; uniform vec3 base_y; uniform vec3 base_z;                    // la camera di allora, nel mondo
uniform float mezzo_campo = 0.4112;     // tan(campo / 2) dell'immagine
uniform float finestra : hint_range(0.0, 1.0) = 0.0;
uniform float sviluppo : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D soglie : filter_linear, repeat_disable;                          // 0 compare subito, 1 per ultimo
void fragment() {
	vec3 d = mat3(INV_VIEW_MATRIX) * normalize(VERTEX);
	vec2 p = vec2(dot(d, base_x), -dot(d, base_y)) / dot(d, base_z);
	vec2 uv = mix(UV, p / (2.0 * mezzo_campo) + 0.5, finestra);
	vec3 c = textureLod(allora, uv, 0.0).rgb;
	ALBEDO = c;
}
