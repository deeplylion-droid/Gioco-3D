// Il lenzuolo d'acqua che per due decimi le resta sul viso mentre esce, poi si strappa dall'alto. Una semisfera sulla
// testa: rifrange quello che c'è dietro (i lineamenti tirati), prende la luce, e si buca seguendo un rumore.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
/** 0 intero, 1 strappato del tutto (dall'alto in basso). */
uniform float strappo : hint_range(0.0, 1.0) = 0.0;
/** Quota del pelo dell'acqua (m): lì il lenzuolo si allarga e si unisce alla vasca. */
uniform float quota = 0.0;

varying vec3 v_mondo;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// in basso si apre come una tenda e finisce nel pelo
	float su = clamp((w.y - quota) / 0.45, 0.0, 1.0);
	vec3 centro = MODEL_MATRIX[3].xyz;
	w.xz = centro.xz + (w.xz - centro.xz) * mix(1.35, 1.0, sqrt(su));
	w.y = max(w.y, quota);
	v_mondo = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(UV.x * 5.0, v_mondo.y * 1.1 + TIME * 1.4);      // l'acqua cola in fili
	float n = texture(rumore, uv).r;
	float n2 = texture(rumore, uv * vec2(0.4, 0.7) + 0.37).r;
	float alto = clamp((v_mondo.y - quota) / 0.6, 0.0, 1.0);
	float resto = n2 * 0.6 + n * 0.4 - (strappo * 1.9 - (1.0 - alto) * 0.9);
	if (resto < 0.0 || v_mondo.y <= quota + 0.002) {
		discard;
	}
	float orlo = 1.0 - smoothstep(0.0, 0.10, resto);
	vec2 pend = vec2(texture(rumore, uv + vec2(0.03, 0.0)).r - n, texture(rumore, uv + vec2(0.0, 0.05)).r - n);
	NORMAL = normalize(NORMAL + vec3(pend.x * 1.8, pend.y * 0.6, 0.0));
	vec2 suv = SCREEN_UV + vec2(NORMAL.x, -NORMAL.y) * 0.022 + pend * 0.03;
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = textureLod(schermo, clamp(suv, vec2(0.001), vec2(0.999)), 0.6).rgb * mix(vec3(0.86, 0.95, 0.94), vec3(0.6), taglio);
	ALBEDO = mix(vec3(0.01, 0.03, 0.03), vec3(0.7, 0.78, 0.78), orlo * 0.6);
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
	ALPHA = 1.0;
}
