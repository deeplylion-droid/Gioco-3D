// L'occhio della Jilly d'ombrelli: un pallone da spiaggia a spicchi scoloriti, con l'iride e la pupilla dipinte a mano.
shader_type spatial;
varying vec3 d;
void vertex() { d = normalize(VERTEX); }
void fragment() {
	vec3 n = normalize(d);
	float a = atan(n.y, n.x);
	float mano = 0.012 * sin(a * 7.0 + 1.0) + 0.008 * sin(a * 13.0);
	float r = acos(clamp(n.z, -1.0, 1.0));
	float sp = step(0.0, sin(atan(n.x, n.z) * 3.0 + 0.5));
	vec3 c = mix(vec3(0.62, 0.60, 0.55), vec3(0.50, 0.28, 0.30), sp * smoothstep(0.75, 0.95, r));
	c = mix(vec3(0.50, 0.05, 0.16) * (0.75 + 0.45 * step(0.2, sin(a * 11.0 + r * 9.0))), c, smoothstep(0.62, 0.66, r + mano));
	c = mix(vec3(0.012, 0.008, 0.012), c, smoothstep(0.27, 0.31, r + mano));
	c = mix(c, vec3(0.8), 1.0 - smoothstep(0.07, 0.09, length(n.xy - vec2(-0.13, 0.17))));
	ALBEDO = c;
	ROUGHNESS = 0.4;
}
