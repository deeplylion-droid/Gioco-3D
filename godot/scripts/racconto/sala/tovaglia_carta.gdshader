shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Tovaglia di carta delle feste: bianca ingiallita, a righe chiare arancioni sull'orlo, le pieghe a quadri di quando era nel pacco e gli
// aloni dell'acqua salata.
float r2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(r2(i), r2(i + vec2(1, 0)), f.x), mix(r2(i + vec2(0, 1)), r2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec3 c = vec3(0.60, 0.56, 0.47);
	vec2 b = min(UV, 1.0 - UV);
	float orlo = min(b.x, b.y);
	float riga = smoothstep(0.012, 0.016, orlo) * smoothstep(0.034, 0.030, orlo) + 0.8 * smoothstep(0.040, 0.043, orlo) * smoothstep(0.049, 0.046, orlo);
	c = mix(c, vec3(0.62, 0.25, 0.07), riga * 0.75);
	float macchia = n2(UV * 5.0 + 3.0) * 0.65 + n2(UV * 13.0) * 0.35;
	float alone = smoothstep(0.035, 0.0, abs(macchia - 0.60));
	c *= 1.0 - 0.22 * smoothstep(0.58, 0.70, macchia) - 0.20 * alone;
	vec2 g = abs(fract(UV * 4.0 + 0.5) - 0.5);
	float piega = smoothstep(0.022, 0.0, min(g.x, g.y));
	c *= 1.0 - 0.16 * piega;
	c *= 0.94 + 0.10 * n2(UV * 220.0);
	ALBEDO = c;
	ROUGHNESS = 0.86;
	BACKLIGHT = c * 0.25;
}
