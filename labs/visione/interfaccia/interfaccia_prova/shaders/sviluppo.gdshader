// Una Polaroid che si sviluppa: la barra di caricamento di "Continua". sviluppo 0..1 = avanzamento vero.
shader_type canvas_item;
uniform float sviluppo : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D intruso : source_color, filter_linear, hint_default_transparent;  // la sua luce, messa nel punto piu buio della foto
uniform vec2 dove = vec2(0.72, 0.42);
uniform float intruso_forza : hint_range(0.0, 1.0) = 0.0;
uniform vec4 foto_dentro = vec4(0.051, 0.061, 0.947, 0.799);   // il riquadro della foto nella carta
float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 p = (UV - foto_dentro.xy) / (foto_dentro.zw - foto_dentro.xy);
	float in_foto = step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
	// la chimica: prima le ombre blu-verdi, poi i rossi, il giallo per ultimo; a macchie, dal centro
	float s = clamp(sviluppo * 1.35 - 0.35 * n2(p * 5.0) * (1.0 - sviluppo) - 0.12 * length(p - 0.5), 0.0, 1.0);
	float l = dot(t.rgb, vec3(0.30, 0.59, 0.11));
	vec3 velo = vec3(0.30, 0.345, 0.325);
	vec3 ombre = mix(velo, vec3(0.13, 0.20, 0.21) + l * vec3(0.36, 0.42, 0.38), smoothstep(0.05, 0.45, s));
	vec3 c = mix(ombre, t.rgb, vec3(smoothstep(0.35, 0.85, s), smoothstep(0.30, 0.78, s), smoothstep(0.50, 1.0, s)));
	// lei, che quando hai salvato non c'era
	vec2 d = (p - dove) * vec2(1.0, 1.0);
	float a = exp(-dot(d, d) * 90.0) + 0.45 * exp(-dot(d, d) * 14.0);
	c += vec3(0.95, 0.22, 0.48) * a * intruso_forza * smoothstep(0.80, 1.0, sviluppo) * 0.55;
	COLOR = vec4(mix(t.rgb, c, in_foto), t.a);
}
