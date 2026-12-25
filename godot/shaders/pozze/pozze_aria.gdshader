// Le venticinque colonne di luce nell'aria umida (FogVolume, dal preset medio in su).
shader_type fog;

uniform vec4 pozze[25];
uniform mat4 mondo_a_griglia = mat4(1.0);
uniform float apertura = 0.095;
uniform float densita = 0.05;
uniform float forza = 1.0;

void fog() {
	vec3 p = (mondo_a_griglia * vec4(WORLD_POSITION, 1.0)).xyz;
	vec2 q = p.xz / (1.0 + apertura * max(p.y, 0.0));
	vec2 k = floor(q / 1.1 + 2.5);
	vec3 c = vec3(0.0);
	float m = 0.0;
	if (p.y > -0.05 && k.x >= 0.0 && k.y >= 0.0 && k.x <= 4.0 && k.y <= 4.0) {
		vec4 z = pozze[int(k.y) * 5 + int(k.x)];
		vec2 d = abs(q - (k - 2.0) * 1.1);
		m = 1.0 - smoothstep(0.34, 0.55, max(d.x, d.y));
		// forte sul pelo, si spegne salendo
		c = z.rgb * m * (exp(-p.y * 1.5) + 0.10);
	}
	DENSITY = densita * (0.05 + m * 0.6);
	ALBEDO = vec3(0.5);
	EMISSION = c * 0.7 * forza;
}
