// Il vetro del titolo che si rompe: la crepa corre dall'impatto e ogni scheggia guarda da un'altra parte, poi l'acqua entra
// dalla nostra parte e si affonda nel nero. Un passaggio solo sullo schermo, sopra logo e voci (PassaggioMenu).
shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
/** R la linea, G la distanza dall'impatto, B e A lo spostamento della scheggia. */
uniform sampler2D tex_crepa : filter_linear, repeat_disable;
uniform float crepa : hint_range(0.0, 1.0) = 0.0;
/** 0 fuori, 1 l'acqua ha riempito lo schermo. */
uniform float acqua : hint_range(0.0, 1.0) = 0.0;
/** 0..1: si affonda. */
uniform float fondo : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 k = texture(tex_crepa, uv);
	float arrivata = 1.0 - smoothstep(crepa - 0.05, crepa, k.g);
	arrivata *= step(0.001, crepa);
	vec2 px = SCREEN_PIXEL_SIZE * 1.5;
	vec2 g = vec2(texture(tex_crepa, uv + vec2(px.x, 0.0)).r - texture(tex_crepa, uv - vec2(px.x, 0.0)).r,
			texture(tex_crepa, uv + vec2(0.0, px.y)).r - texture(tex_crepa, uv - vec2(0.0, px.y)).r);
	vec2 off = ((k.ba - 0.5) * 0.034 + g * 0.02) * arrivata;
	// l'acqua entra dal basso, a ondate, e porta via le schegge
	float pelo = 1.12 - acqua * 1.35 + 0.030 * sin(uv.x * 9.0 + tempo * 5.0) + 0.012 * sin(uv.x * 27.0 - tempo * 9.0);
	float sotto = smoothstep(pelo, pelo + 0.012, uv.y);
	vec2 onda = vec2(sin(uv.y * 26.0 + tempo * 6.0) + 0.5 * sin(uv.y * 61.0 - tempo * 9.0), cos(uv.x * 21.0 + tempo * 5.0)) * 0.012;
	vec2 su = uv + off * (1.0 - 0.6 * sotto) + onda * sotto + vec2(0.0, -fondo * 0.35);
	vec3 c = textureLod(schermo, clamp(su, vec2(0.001), vec2(0.999)), sotto * (1.0 + fondo * 4.0)).rgb;
	float linea = k.r * arrivata * (1.0 - 0.7 * sotto);
	c = c * (1.0 - linea * 0.5) + vec3(0.75, 0.85, 1.0) * (linea * 0.35 + max(g.x + g.y, 0.0) * 0.4 * arrivata) * (0.25 + dot(c, vec3(0.8)));
	float giu = max(uv.y - pelo, 0.0);
	vec3 mare = c * exp(-giu * vec3(1.1, 2.2, 1.7)) + vec3(0.10, 0.012, 0.045) * (1.0 - fondo);
	c = mix(c, mare, sotto);
	c += vec3(0.9, 0.35, 0.6) * exp(-abs(uv.y - pelo) * 160.0) * step(0.001, acqua) * 0.5 * (1.0 - fondo);
	// giù: la luce resta un tondo in alto, poi niente
	c *= 1.0 - smoothstep(0.0, 0.85, fondo) * smoothstep(-0.2, 0.75, uv.y + fondo * 0.9);
	c *= 1.0 - smoothstep(0.6, 1.0, fondo);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
