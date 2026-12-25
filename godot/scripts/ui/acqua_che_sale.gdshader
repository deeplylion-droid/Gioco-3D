shader_type canvas_item;
// L'acqua che ti sale sugli occhi (MorteLei, l'abbraccio): un pelo che ondeggia, sotto è buio e rosa, piega quello che si vede.
uniform float livello = 0.0;   // 0 niente, 1 lo schermo è pieno
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	float onda = 0.018 * sin(UV.x * 9.0 + TIME * 3.1) + 0.009 * sin(UV.x * 23.0 - TIME * 4.7);
	float pelo = 1.0 - livello + onda;
	float sotto = smoothstep(pelo - 0.002, pelo + 0.004, UV.y);
	float fondo = clamp((UV.y - pelo) / 0.7, 0.0, 1.0);
	vec2 piega = vec2(sin(UV.y * 26.0 + TIME * 2.4), cos(UV.x * 19.0 + TIME * 1.9)) * 0.007 * sotto;
	vec3 v = textureLod(schermo, SCREEN_UV + piega, 2.5 * sotto).rgb;
	vec3 acqua = mix(v * vec3(0.72, 0.42, 0.60), vec3(0.030, 0.006, 0.020), 0.35 + 0.6 * fondo);
	float filo = exp(-(((UV.y - pelo) / 0.006) * ((UV.y - pelo) / 0.006))) * 0.55;
	COLOR = vec4(mix(v, acqua, sotto) + vec3(1.0, 0.62, 0.8) * filo * step(0.001, livello), max(sotto, filo) * step(0.001, livello));
}
