// Gli scarichi della torre. UV.x = giro, UV.y = metri dal pozzo. COLOR.r = 1 sui manicotti di vetro.
// Il battito rosa (lei_s) si vede solo dai vetri; sul ferro resta un filo di calore dove passa.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 vernice : source_color = vec3(0.09, 0.20, 0.21);
uniform vec3 rosa : source_color = vec3(1.0, 0.24, 0.55);
uniform float lei_s = -100.0;
uniform float lei_forza = 0.0;
uniform float battito = 0.0;
void fragment() {
	float n = texture(rumore, vec2(UV.x * 1.7, UV.y * 0.55)).r;
	float f = texture(rumore, vec2(UV.x * 5.0, UV.y * 2.3)).r;
	float cola = texture(rumore, vec2(UV.x * 7.0, UV.y * 0.16)).r;
	// La ruggine cola dalle flange e dal sotto del tubo: larga e sfumata, non a macchie.
	float largo = texture(rumore, vec2(UV.x * 1.0, UV.y * 0.11)).r;
	float ruggine = smoothstep(0.50, 0.95, largo * 0.45 + cola * 0.45 + n * 0.22);
	vec3 ferro = mix(vernice * mix(0.7, 1.2, f), vec3(0.17, 0.065, 0.028) * mix(0.6, 1.3, f), ruggine);
	float d = UV.y - lei_s;
	float luce = exp(-d * d / 0.55) + 0.35 * exp(-abs(d) / 1.6);
	float bolle = smoothstep(0.70, 0.76, texture(rumore, vec2(UV.x * 4.0, UV.y * 0.9 - TIME * 0.35)).r);
	float ombre = smoothstep(0.15, 0.95, texture(rumore, vec2(UV.x + TIME * 0.05, UV.y * 0.22 - TIME * 0.12)).r);
	// Acqua dentro un cilindro: piena al centro, scura sui bordi.
	float dentro = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	vec3 vetro = vec3(0.006, 0.014, 0.016) + vec3(0.05, 0.07, 0.07) * bolle * 0.25;
	ALBEDO = mix(ferro, vetro, COLOR.r);
	ROUGHNESS = mix(mix(0.42, 0.85, ruggine), 0.06, COLOR.r);
	METALLIC = mix(0.35, 0.0, COLOR.r);
	NORMAL_MAP = vec3(0.5 + (f - 0.5) * 0.35 * (1.0 - COLOR.r), 0.5 + (n - 0.5) * 0.25 * (1.0 - COLOR.r), 1.0);
	EMISSION = rosa * luce * lei_forza * (0.55 + 0.45 * battito) * mix(0.012, (mix(0.35, 1.5, ombre) + bolle * 0.5) * mix(0.12, 1.0, dentro), COLOR.r);
}
