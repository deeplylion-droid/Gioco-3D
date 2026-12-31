// Le palpebre che scendono (Lente.palpebre): due orli curvi e fuori fuoco, quella sopra scende di più, come le tue.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform float palpebre : hint_range(0.0, 1.0) = 0.0;   // 0 aperte, 1 chiuse

float ign(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	float x = (SCREEN_UV.x - 0.5) * 2.0;
	float su = mix(-0.35, 0.60, palpebre) - 0.16 * x * x * (1.0 - palpebre);
	float giu = mix(1.35, 0.60, palpebre) + 0.10 * x * x * (1.0 - palpebre);
	float morbido = mix(0.22, 0.05, palpebre);
	float aperto = smoothstep(su, su + morbido, SCREEN_UV.y) * (1.0 - smoothstep(giu - morbido, giu, SCREEN_UV.y));
	aperto *= 1.0 - smoothstep(0.93, 1.0, palpebre);
	vec3 c = mix(vec3(0.010, 0.004, 0.003), textureLod(schermo, SCREEN_UV, 0.0).rgb, aperto);
	// (mezzo livello di rumore: nel buio la sfumatura non fa gradini)
	COLOR = vec4(max(c + (ign(FRAGCOORD.xy) - 0.5) * 0.98 / 255.0, vec3(0.0)), 1.0);
}
