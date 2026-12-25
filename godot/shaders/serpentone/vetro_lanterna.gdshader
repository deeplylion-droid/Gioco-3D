// I vetri della lanterna sopra la torre: armati, sporchi, con l'acqua che ci scorre in lenzuoli. Il lampo li accende.
// UV = metri sul vetro (y = in giu' lungo la pendenza); UV2.x = quale vetro.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lampo = 0.0;
void fragment() {
	float h = fract(sin(UV2.x * 91.7) * 4373.1);
	float t = TIME * (0.55 + 0.4 * h);
	float a = texture(rumore, vec2(UV.x * 0.30 + h, UV.y * 0.10 - t * 0.16)).r;
	float b = texture(rumore, vec2(UV.x * 0.85 - h, UV.y * 0.22 - t * 0.31)).r;
	float lenz = smoothstep(0.42, 0.72, a * 0.6 + b * 0.45);
	float sporco = texture(rumore, UV * 0.17 + h * 3.0).r;
	// la rete di ferro dentro il vetro
	vec2 m = abs(fract(UV * 9.0) - 0.5);
	float px = max(fwidth(UV.x), fwidth(UV.y)) * 9.0;
	float rete = smoothstep(0.47 - px, 0.49, max(m.x, m.y)) * (1.0 - smoothstep(0.15, 0.6, px));
	float bordo = 0.0;
	ALBEDO = mix(vec3(0.03, 0.045, 0.06), vec3(0.11, 0.12, 0.10), smoothstep(0.45, 0.8, sporco));
	ALPHA = clamp(0.20 + 0.32 * smoothstep(0.4, 0.8, sporco) + 0.22 * lenz + 0.5 * rete, 0.0, 0.92);
	ROUGHNESS = mix(0.10, 0.35, sporco);
	SPECULAR = 0.5;
	NORMAL_MAP = vec3(0.5 + (a - 0.5) * 0.7, 0.5 + (b - 0.5) * 0.7, 1.0);
	EMISSION = vec3(0.72, 0.82, 1.0) * ((0.018 + lampo * 0.55) * mix(0.35, 1.0, lenz) * mix(1.0, 0.45, sporco)) * (1.0 - rete);
}
