// Le flange d'acciaio dei giunti e le loro viti. COLOR (per istanza) = la luce della lampada che passa la plastica li'.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float h = fract(sin(dot(floor(p * 90.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float spigolo = smoothstep(0.036, 0.046, abs(p.z));
	float testa = smoothstep(0.7625, 0.7595, length(p.xy));
	vec3 c = mix(vec3(0.34, 0.33, 0.31), vec3(0.20, 0.09, 0.045), step(0.80, h) * 0.6);
	ALBEDO = c * mix(1.0, 1.5, max(spigolo, testa));
	METALLIC = 0.35;
	ROUGHNESS = 0.36;
	EMISSION = c * COLOR.rgb * mix(0.55, 1.7, max(spigolo, testa));
}
