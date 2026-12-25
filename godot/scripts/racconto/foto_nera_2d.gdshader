shader_type canvas_item;
// La foto nera nelle schermate (album, foto appena raccolta): lo stesso sviluppo di foto_nera.gdshader, senza la finestra. Con la luce della
// schermata, non della stanza: per questo i neri sono un poco più alti.
uniform sampler2D allora : source_color, hint_default_black, filter_linear_mipmap;
uniform sampler2D senza : source_color, hint_default_black, filter_linear_mipmap;
uniform sampler2D soglie : hint_default_white, filter_linear_mipmap;
uniform float sviluppo : hint_range(0.0, 1.0) = 0.0;
varying vec4 tinta;     // (COLOR nel fragment ha già dentro la texture: qui serve solo la modulazione)
void vertex() { tinta = COLOR; }
void fragment() {
	vec3 s = texture(soglie, UV).rgb;
	vec3 b = texture(senza, UV).rgb;
	vec3 a = texture(allora, UV).rgb;
	vec3 c = mix(b, a, clamp(s.g * smoothstep(0.80, 0.97, sviluppo) + smoothstep(0.88, 0.99, sviluppo), 0.0, 1.0));
	float m = smoothstep(-0.07, 0.07, sviluppo - s.r) * step(0.004, sviluppo);
	float eta = clamp((sviluppo - s.r) / 0.30, 0.0, 1.0);
	c = mix(dot(c, vec3(0.33)) * 0.55 * vec3(0.93, 1.02, 0.86) + 0.10, c, eta);
	c = mix(c, vec3(0.80, 0.76, 0.75) * (0.5 + 0.5 * eta), s.b * (1.0 - smoothstep(0.84, 0.96, sviluppo)));
	c = mix(vec3(0.062, 0.074, 0.068), c, m);
	vec2 q = UV * 2.0 - 1.0;
	COLOR = vec4(c * (1.05 - 0.22 * dot(q, q)), 1.0) * tinta;
}
