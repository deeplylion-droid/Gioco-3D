// La fiancata della nave vista dall'anello di vetro. UV in metri. Lamiere, saldature, ruggine che cola, file di oblo'.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec2 p = UV;
	float n = texture(rumore, p * 0.045).r, n2 = texture(rumore, vec2(p.x * 0.23, p.y * 0.021)).r;
	vec3 c = mix(vec3(0.020, 0.026, 0.034), vec3(0.055, 0.062, 0.070), n);
	vec2 g = vec2(abs(fract(p.x / 6.0 + 0.5 * mod(floor(p.y / 2.6), 2.0)) - 0.5) * 6.0, abs(fract(p.y / 2.6) - 0.5) * 2.6);
	float sald = max(smoothstep(2.95, 2.98, g.x), smoothstep(1.26, 1.285, g.y));
	c *= 1.0 - 0.55 * sald;
	c = mix(c, vec3(0.10, 0.035, 0.014), smoothstep(0.58, 0.80, n2) * 0.75);
	// una fascia rossa sotto, come lo scafo della nave
	float fascia = smoothstep(-31.0, -31.4, p.y + n * 0.5);
	c = mix(c, vec3(0.16, 0.022, 0.018) * mix(0.5, 1.2, n), fascia * 0.85);
	float bagn = smoothstep(0.35, 0.6, texture(rumore, vec2(p.x * 0.6, p.y * 0.05 + TIME * 0.12)).r);
	// oblo': file ogni 7,8 m, uno ogni 4,5 m
	vec2 cell = vec2(floor(p.x / 4.5), floor((p.y + 1.6) / 7.8));
	vec2 q = vec2((fract(p.x / 4.5) - 0.5) * 4.5, (fract((p.y + 1.6) / 7.8) - 0.5) * 7.8);
	float r = length(q);
	float vetro = 1.0 - smoothstep(0.42, 0.44, r);
	float bordo = smoothstep(0.42, 0.44, r) * (1.0 - smoothstep(0.58, 0.61, r));
	float vale = step(-3.5, cell.y) * step(cell.y, 2.5);
	float acceso = vale * vetro * (cell == vec2(4.0, 0.0) || cell == vec2(-7.0, -2.0) ? 1.0 : 0.0);
	c = mix(c, vec3(0.004, 0.005, 0.007), vetro * vale);
	c = mix(c, vec3(0.16, 0.13, 0.08), bordo * vale);
	ALBEDO = c;
	METALLIC = 0.35;
	ROUGHNESS = mix(0.55, 0.16, max(bagn, vetro * vale));
	SPECULAR = 0.5;
	EMISSION = vec3(1.0, 0.62, 0.30) * acceso * 0.9;
}
