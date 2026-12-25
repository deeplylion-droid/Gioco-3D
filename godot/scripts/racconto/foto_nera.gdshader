shader_type spatial;
render_mode cull_back;
// La Polaroid che si sviluppa con la luce di lei. Ogni punto ha la sua soglia: prima le tinte calde della barca, poi la luna, poi la
// gente ai lati, poi le corde, per ultimi il bambino e la pupilla. Con finestra = 1 non è più una foto: è la stanza di allora, ferma al
// suo posto. La direzione viene da SCREEN_UV e non dai vertici: le mani hanno un campo visivo loro.
uniform sampler2D allora : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D senza : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D soglie : hint_default_white, filter_linear_mipmap, repeat_disable;   // R quando compare · G dov'è il bambino · B la luna
uniform float sviluppo : hint_range(0.0, 1.0) = 0.0;
uniform float finestra : hint_range(0.0, 1.0) = 0.0;
uniform vec3 base_x = vec3(1.0, 0.0, 0.0);
uniform vec3 base_y = vec3(0.0, 1.0, 0.0);
uniform vec3 base_z = vec3(0.0, 0.0, -1.0);
uniform float mezzo_campo = 0.4112;
uniform float tan_mezzo_fov = 0.6009;
uniform float clip_vicino = 1.0;      // la profondità schiacciata delle mani, quando la foto è in mano
void vertex() { Z_CLIP_SCALE = clip_vicino; }
void fragment() {
	vec2 n = SCREEN_UV * 2.0 - 1.0;
	vec3 v = vec3(n.x * tan_mezzo_fov * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -n.y * tan_mezzo_fov, -1.0);
	vec3 d = mat3(INV_VIEW_MATRIX) * v;
	vec2 p = vec2(dot(d, base_x), -dot(d, base_y)) / max(dot(d, base_z), 0.05);
	vec2 uv = mix(UV, p / (2.0 * mezzo_campo) + 0.5, finestra);
	vec3 s = textureLod(soglie, uv, 0.0).rgb;
	vec3 a = textureLod(allora, uv, 0.0).rgb;
	vec3 b = textureLod(senza, uv, 0.0).rgb;
	float bimbo = s.g * smoothstep(0.80, 0.97, sviluppo);
	vec3 c = mix(b, a, clamp(bimbo + smoothstep(0.88, 0.99, sviluppo), 0.0, 1.0));
	float m = smoothstep(-0.07, 0.07, sviluppo - s.r) * step(0.004, sviluppo);
	// quello che è appena comparso è slavato e verdastro, poi prende corpo
	float eta = clamp((sviluppo - s.r) / 0.30, 0.0, 1.0);
	float g = dot(c, vec3(0.33));
	vec3 giovane = g * 0.55 * vec3(0.93, 1.02, 0.86) + 0.035;
	c = mix(giovane, c, eta);
	// la luna, prima di avere una pupilla, è un disco chiaro
	c = mix(c, vec3(0.62, 0.57, 0.56) * (0.5 + 0.5 * eta), s.b * (1.0 - smoothstep(0.84, 0.96, sviluppo)));
	vec3 lattice = vec3(0.0052, 0.0072, 0.0062);
	c = mix(lattice, c, m);
	vec2 q = UV * 2.0 - 1.0;
	c *= mix(1.05 - 0.22 * dot(q, q), 1.0, finestra);
	ALBEDO = c;
	ROUGHNESS = 0.16;
	SPECULAR = 0.45;
	// carta lucida: di suo quasi niente, ma nella finestra la stanza ha la sua luce
	EMISSION = c * mix(0.10, 0.85, finestra);
}
