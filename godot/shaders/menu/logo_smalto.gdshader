// Il logo come un'insegna di smalto bagnata, appesa: prende il lampo da un lato, il rosa da sotto, e l'acqua ci cola
// sopra. La forma dello smalto si ricava dalla luminosità della texture (niente mappe in più).
shader_type canvas_item;
uniform float lampo = 0.0;
/** Il lato da cui arriva il lampo (-1 sinistra, 1 destra). */
uniform float lato = 0.5;
uniform float rosa = 0.0;
uniform float accensione = 1.0;
uniform float bagnato = 1.0;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;

// (TEXTURE non si può passare a una funzione)
float alt(vec4 c) {
	return dot(c.rgb, vec3(0.3, 0.55, 0.15)) * c.a + c.a * 0.8;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
	vec2 g = vec2(alt(textureLod(TEXTURE, UV + vec2(px.x, 0.0), 1.0)) - alt(textureLod(TEXTURE, UV - vec2(px.x, 0.0), 1.0)),
			alt(textureLod(TEXTURE, UV + vec2(0.0, px.y), 1.0)) - alt(textureLod(TEXTURE, UV - vec2(0.0, px.y), 1.0)));
	// le colature: colonne strette di acqua che scende
	float col_a = texture(rumore, vec2(UV.x * 3.1, UV.y * 0.16 - TIME * 0.018)).r;
	float col_b = texture(rumore, vec2(UV.x * 7.3 + 0.4, UV.y * 0.28 - TIME * 0.035)).g;
	float acqua = smoothstep(0.56, 0.72, col_a * 0.6 + col_b * 0.4) * bagnato;
	vec3 n = normalize(vec3(-g * (1.6 + acqua), 1.0) + vec3((col_b - 0.5) * 0.5 * acqua, 0.0, 0.0));
	vec3 base = c.rgb * mix(0.62, 0.50, acqua) * accensione;
	float sl = pow(max(dot(n, normalize(vec3(lato * 0.8, -0.7, 0.55))), 0.0), 9.0);
	float sf = pow(max(dot(n, normalize(vec3(0.5, -0.85, 0.45))), 0.0), 26.0);
	float sr = pow(max(dot(n, normalize(vec3(0.35, 0.95, 0.35))), 0.0), 7.0);
	base += c.rgb * vec3(0.8, 0.88, 1.0) * lampo * 0.35;
	base += vec3(0.75, 0.85, 1.0) * (sl * lampo * 0.9 + sf * 0.16 * (0.5 + acqua));
	base += vec3(1.0, 0.25, 0.55) * rosa * (sr * 0.55 + smoothstep(0.55, 1.0, UV.y) * 0.10 * dot(c.rgb, vec3(0.33)));
	COLOR = vec4(base, c.a * COLOR.a);
}
