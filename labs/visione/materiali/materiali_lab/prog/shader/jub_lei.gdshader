shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// PROVA: i fiumi di lei. Tubi veri mezzi affondati nella superficie; crescono dal ramo grosso alla punta quando sale
// lei_presenza, e il battito li gonfia passando (peristalsi). Niente trasparenze: un solo disegno opaco.
global uniform float lei_presenza;
global uniform float lei_battito;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float onde = 7.0;
varying vec3 v_p; varying float v_arr; varying float v_onda; varying float v_vivo;
void vertex() {
	float arr = CUSTOM0.w;
	float n = texture(rumore, VERTEX.xz * 0.8 + VERTEX.y * 0.7).r;
	float vivo = smoothstep(arr - 0.01, arr + 0.17, lei_presenza + (n - 0.5) * 0.05);
	float onda = pow(0.5 + 0.5 * cos(6.28318 * (arr * onde - lei_battito)), 9.0);
	VERTEX += CUSTOM0.xyz * (vivo * (0.85 + 0.35 * n + 0.55 * onda) - 1.0);
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_arr = arr; v_onda = onda; v_vivo = vivo;
}
void fragment() {
	if (v_vivo < 0.03) { discard; }
	float n1 = texture(rumore, v_p.xy * 2.3 + v_p.z * 1.7).r;
	float n2 = texture(rumore, v_p.zy * 9.0 + v_p.x * 7.3).r;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bordo = pow(1.0 - ndv, 2.2);
	vec3 carne = mix(vec3(0.16, 0.018, 0.075), vec3(0.36, 0.09, 0.22), n1);
	vec3 pelle = vec3(0.42, 0.36, 0.62);                       // pervinca: la pelle della bambola, sul bordo in controluce
	ALBEDO = mix(carne, pelle, bordo * 0.65);
	ROUGHNESS = mix(0.10, 0.30, n2);
	SPECULAR = 0.65;
	BACKLIGHT = vec3(0.20, 0.03, 0.09);
	NORMAL = normalize(NORMAL + (n2 - 0.5) * 0.35 * TANGENT);
	EMISSION = vec3(1.0, 0.12, 0.52) * (0.012 + 0.95 * v_onda * mix(0.35, 1.0, n1)) * v_vivo * (0.45 + 0.55 * ndv);
}
