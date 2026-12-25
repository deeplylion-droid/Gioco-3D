// La cornea: solo riflessi, sommati (con l'alfa di oggi, 0,06, anche il riflesso si vedeva al 6%).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D riflesso : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform mat3 verso_riflesso = mat3(1.0);      // dal mondo alla camera del riflesso (sta nell'occhio e guarda il giocatore)
uniform float apertura = 0.5;                 // 0,5 / tan(fov / 2)
uniform float forza_riflesso : hint_range(0.0, 2.0) = 0.9;
uniform float asciutto : hint_range(0.0, 1.0) = 0.0;
uniform float scurisci : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec3 n = normalize(NORMAL), v = normalize(VIEW);
	float nv = clamp(dot(n, v), 0.0, 1.0);
	vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(-v, n), 0.0)).xyz;
	vec3 c = verso_riflesso * rw;
	vec3 img = vec3(0.0);
	if (c.z < -0.08) {
		vec2 q = c.xy / -c.z * apertura;
		vec2 uv = vec2(q.x, -q.y) + 0.5;
		vec2 m = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - uv);
		img = texture(riflesso, uv).rgb * m.x * m.y;
	}
	float buio = (1.0 - scurisci) * (1.0 - 0.9 * asciutto);
	ALBEDO = vec3(0.0);
	ROUGHNESS = mix(0.04, 0.6, asciutto);
	SPECULAR = 0.6 * buio;
	EMISSION = img * mix(0.30, 1.0, pow(1.0 - nv, 3.0)) * forza_riflesso * buio;
	ALPHA = 1.0;
}
