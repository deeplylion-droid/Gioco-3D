shader_type spatial;
render_mode blend_mix, cull_back, shadows_disabled, depth_draw_never;
// I disegni a pastello bianco che escono quando l'acqua arriva: il fronte sale dal basso dei muri e si chiude in mezzo al
// soffitto. La cera è asciutta e chiara in mezzo al bagnato, e tiene un filo della sua luce, come le stelline delle camerette.
uniform sampler2D disegni : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bagnato : hint_range(0.0, 1.0) = 0.0;
uniform float brilla = 0.05;
uniform vec3 luce_sua : source_color = vec3(1.0, 0.42, 0.72);
uniform float rosa = 0.0;
uniform float lato = 3.2;          // metri del foglio che si ripete
uniform vec2 sposta = vec2(0.0);
uniform vec3 nasce;                // da dove parte l'acqua (locale) ...
uniform float lontano = 7.0;       // ... e dopo quanti metri ha coperto tutto
varying vec3 loc;
void vertex() { loc = VERTEX; }
float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float morbido(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(caso(i), caso(i + vec2(1, 0)), f.x), mix(caso(i + vec2(0, 1)), caso(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV + sposta;
	float cera = texture(disegni, uv).r;
	float n = morbido(UV * 9.0) * 0.6 + morbido(UV * 27.0) * 0.4;
	float d = distance(loc, nasce) / lontano + (n - 0.5) * 0.22;
	float qui = smoothstep(0.0, 0.10, bagnato * 1.25 - d);
	float orlo = qui * (1.0 - smoothstep(0.10, 0.30, bagnato * 1.25 - d));
	// il muro bagnato è più scuro e lucido; la cera no
	float a_cera = cera * qui;
	ALBEDO = mix(vec3(0.015, 0.02, 0.022), vec3(0.90, 0.88, 0.82), a_cera);
	ALPHA = clamp(qui * 0.42 * (1.0 - a_cera) + a_cera * 0.96, 0.0, 1.0);
	ROUGHNESS = mix(0.10 + 0.18 * n, 0.65, a_cera);
	SPECULAR = 0.5;
	EMISSION = (vec3(0.62, 0.78, 0.80) * brilla * (1.0 + 2.5 * orlo) + luce_sua * rosa) * a_cera;
}
