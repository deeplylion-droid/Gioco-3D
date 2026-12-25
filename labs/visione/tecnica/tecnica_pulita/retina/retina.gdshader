shader_type canvas_item;
// Il lampo che resta negli occhi: impronta = lo schermo al picco del lampo (piccolo, gia' sfocato dalla scala).
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D impronta : filter_linear, repeat_disable;
uniform float t = 0.0;          // secondi dal lampo
uniform float durata = 2.2;
void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	vec2 px = 1.0 / vec2(textureSize(impronta, 0));
	vec3 i = vec3(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) i += texture(impronta, SCREEN_UV + vec2(float(x), float(y)) * px * 1.5).rgb;
	i /= 9.0;
	float l = dot(i, vec3(0.2126, 0.7152, 0.0722));
	float positiva = exp(-t * 9.0);                         // i primi 0,2 s: ancora chiaro
	float negativa = (1.0 - exp(-t * 7.0)) * pow(clamp(1.0 - t / durata, 0.0, 1.0), 1.6);
	// dove il lampo era chiaro la retina e' stanca: li' resta un velo verde-viola; la sagoma scura resta "bucata"
	vec3 velo = mix(vec3(0.05, 0.16, 0.12), vec3(0.14, 0.05, 0.17), smoothstep(0.2, 1.2, t)) * smoothstep(0.12, 0.6, l);
	COLOR = vec4(c + i * positiva * 0.7 + velo * negativa, 1.0);
}
