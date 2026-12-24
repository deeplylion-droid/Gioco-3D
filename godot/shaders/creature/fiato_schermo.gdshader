shader_type canvas_item;
// Il fiato del bagnino sugli occhi: la vista si appanna dal centro in fuori e si pulisce dai bordi (risveglio_squalo.gd).
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;
uniform float forza : hint_range(0.0, 1.0) = 0.0;
uniform float aspetto = 1.7778;
float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rum(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1, 0)), f.x), mix(caso(i + vec2(0, 1)), caso(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.56)) * vec2(aspetto, 1.0);
	float n = rum(p * 5.0) * 0.6 + rum(p * 17.0) * 0.4;
	float k = clamp(forza * 1.45 - length(p) * 1.15 + (n - 0.5) * 0.45, 0.0, 1.0);
	k = k * k * (3.0 - 2.0 * k);
	vec3 c = textureLod(schermo, SCREEN_UV, k * 3.3).rgb;
	// la condensa prende la luce che c'è, non ne aggiunge al buio
	vec3 largo = textureLod(schermo, SCREEN_UV, 7.0).rgb;
	c = mix(c, c * 0.72 + largo * 0.42, k);
	COLOR = vec4(c, step(0.001, forza));
}
