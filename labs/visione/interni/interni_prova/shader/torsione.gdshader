shader_type canvas_item;
// Il fondo del corridoio si torce e si sposta (la nave che lavora in mare): solo attorno al punto di fuga.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 fuga = vec2(0.5);      // il fondo del corridoio sullo schermo (UV)
uniform float angolo = 0.0;         // radianti, al fondo
uniform vec2 spinta = vec2(0.0);    // metri, al fondo
uniform float fondo = 14.0;         // metri dal giocatore al fondo
uniform float mezza = 1.3;          // mezza larghezza del corridoio
uniform float f = 0.832;            // focale in altezze di schermo (0.5 / tan(fov/2))
void fragment() {
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 v = (SCREEN_UV - fuga) * vec2(asp, 1.0);
	float d = f * mezza / max(length(v), 1e-4);                 // a che distanza sta questo punto del muro
	float w = pow(clamp((d - 4.0) / max(fondo - 4.0, 0.1), 0.0, 1.0), 1.4);
	float a = -angolo * w; mat2 R = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 s = R * (v - spinta * w * f / max(min(d, fondo), 0.1));
	COLOR = texture(schermo, fuga + s / vec2(asp, 1.0));
}
