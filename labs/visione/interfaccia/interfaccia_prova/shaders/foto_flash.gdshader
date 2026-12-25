// La foto scattata da chi non hai visto: il flash brucia il vicino, il lontano affonda, grana e colori da istantanea.
shader_type canvas_item;
float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	vec2 d = UV - 0.5;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785;
		s += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * (0.0022 + 0.004 * dot(d, d))).rgb;
	}
	c = mix(c, s / 8.0, 0.65);
	c = pow(max(c, vec3(0.0)), vec3(0.86, 0.90, 0.98)) * vec3(1.06, 1.0, 0.92) + vec3(0.030, 0.040, 0.046);
	c *= 1.0 - 1.15 * dot(d, d);
	c += (h1(floor(UV * 640.0)) - 0.5) * 0.055;
	COLOR = vec4(c, 1.0);
}
