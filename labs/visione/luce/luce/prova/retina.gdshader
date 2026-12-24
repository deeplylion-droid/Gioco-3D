// L'immagine rimasta nell'occhio: la copia presa nel lampo, in negativo, ferma sullo schermo mentre la testa si gira
shader_type canvas_item;
uniform sampler2D retina : filter_linear, repeat_disable;
uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform float forza = 1.0;      // 1 subito dopo il lampo, 0 svanita
uniform float sfoca = 1.0;
uniform vec3 rosa : source_color = vec3(1.0, 0.32, 0.62);
float lum(vec2 uv) {
	float s = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.39996; float r = sqrt((float(i) + 0.5) / 12.0) * 0.012 * sfoca;
		s += dot(texture(retina, uv + vec2(cos(a), sin(a) * 1.78) * r).rgb, vec3(0.2126, 0.7152, 0.0722));
	}
	return s / 12.0;
}
void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	float l = lum(SCREEN_UV);
	float chiaro = smoothstep(0.10, 0.75, l);
	// dove c'era luce resta una macchia scura, dove c'era una sagoma scura resta un chiarore
	float vicino = max(lum(SCREEN_UV + vec2(0.035, 0.0)), max(lum(SCREEN_UV - vec2(0.035, 0.0)), lum(SCREEN_UV - vec2(0.0, 0.06))));
	float sagoma = smoothstep(0.12, 0.5, vicino) * (1.0 - smoothstep(0.05, 0.35, l));
	c *= 1.0 - chiaro * 0.55 * forza;
	c += rosa * sagoma * 0.30 * forza + vec3(0.03, 0.05, 0.02) * chiaro * forza;
	COLOR = vec4(c, 1.0);
}
