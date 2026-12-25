shader_type canvas_item;
// Il corridoio che si torce (docs/visione/reparti/interni.md, intervento 2): il fondo gira e scivola di un palmo intorno al punto di
// fuga, il primo piano resta immobile. La distanza si ricava da quanto un punto è lontano dal punto di fuga: in un
// corridoio largo 2,6 m una parete a d metri sta a f * 1,3 / d dal punto di fuga.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 fuga = vec2(0.5);          // punto di fuga (UV)
uniform float focale = 900.0;           // in pixel
uniform float giro = 0.0;               // radianti in fondo
uniform vec2 scivola = vec2(0.0);       // metri in fondo
uniform float fondo = 14.0;             // a che distanza è piena

void fragment() {
	vec2 dim = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = (SCREEN_UV - fuga) * dim;
	// ellisse: il corridoio è alto quanto largo, più o meno
	float r = max(length(p), 1.0);
	float d = focale * 1.3 / r;
	float k = smoothstep(4.0, fondo, d);
	k *= k;
	float a = -giro * k;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	q -= scivola * (focale / max(d, 4.0)) * k;
	COLOR = vec4(textureLod(schermo, fuga + q / dim, 0.0).rgb, 1.0);
}
