shader_type canvas_item;
render_mode blend_add, unshaded;
// Il fosfene (addons/grafica/fosfene.gd): quello che resta negli occhi quando una luce forte si spegne. Prima il
// positivo giallo-verde, poi l'immagine si rovescia e affonda nel viola, poi restano solo le sagome, che si spengono
// una alla volta.
uniform sampler2D stanza : source_color, filter_linear, repeat_disable;
uniform sampler2D sagome_a : filter_linear, repeat_disable;      // tre bambini, uno per canale
uniform sampler2D sagome_b : filter_linear, repeat_disable;
uniform sampler2D voltato : filter_linear, repeat_disable;       // l'ultimo, girato verso di te
uniform float positivo = 0.0;       // opacità dell'immagine diritta
uniform float negativo = 0.0;       // opacità della stanza rovesciata
uniform float loro = 0.0;           // opacità delle sagome chiare
uniform float si_volta = 0.0;
uniform vec3 vivi_a = vec3(1.0);    // quanto resta di ognuno
uniform vec3 vivi_b = vec3(1.0);
uniform float sfoca = 1.0;          // si sfalda col tempo

vec3 morbida(sampler2D t, vec2 uv, float r) {
	vec2 p = r * vec2(1.0 / 480.0, 1.0 / 270.0);
	vec3 c = texture(t, uv).rgb * 2.0;
	c += texture(t, uv + p * vec2(1.0, 0.3)).rgb + texture(t, uv + p * vec2(-1.0, -0.3)).rgb;
	c += texture(t, uv + p * vec2(-0.3, 1.0)).rgb + texture(t, uv + p * vec2(0.3, -1.0)).rgb;
	c += texture(t, uv + p * vec2(1.6, -1.6)).rgb + texture(t, uv + p * vec2(-1.6, 1.6)).rgb;
	return c / 8.0;
}

float grana(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 s = morbida(stanza, uv, 1.4 * sfoca);
	float l = dot(s, vec3(0.3, 0.6, 0.1));
	// solo le cose luminose bruciano la retina
	float b = smoothstep(0.02, 0.38, l);
	vec3 a = clamp(morbida(sagome_a, uv, sfoca), 0.0, 1.0);
	vec3 c = clamp(morbida(sagome_b, uv, sfoca), 0.0, 1.0);
	a.r = mix(a.r, clamp(morbida(voltato, uv, sfoca).r, 0.0, 1.0), si_volta);
	float bimbi = max(max(max(a.r * vivi_a.r, a.g * vivi_a.g), a.b * vivi_a.b), max(max(c.r * vivi_b.r, c.g * vivi_b.g), c.b * vivi_b.b));
	// il contorno di ognuno: dove due si sovrappongono si vede lo stesso chi è chi
	vec3 ea = 4.0 * a * (1.0 - a) * vivi_a;
	vec3 ec = 4.0 * c * (1.0 - c) * vivi_b;
	float orlo = max(max(max(ea.r, ea.g), ea.b), max(max(ec.r, ec.g), ec.b));
	bimbi *= 1.0 - 0.6 * smoothstep(0.45, 0.95, orlo);
	// diritto: la stanza verdognola, loro neri dentro
	vec3 fuori = vec3(0.78, 1.0, 0.36) * b * (1.0 - bimbi) * positivo;
	// rovesciato: il viola dove era scuro, il buio dove c'era luce
	fuori += vec3(0.42, 0.16, 0.72) * (0.55 - 0.5 * b) * (1.0 - bimbi) * negativo;
	fuori += vec3(0.86, 0.95, 0.74) * bimbi * loro;
	// l'occhio non ha i pixel: una grana fine e un bordo che cala
	fuori *= 0.88 + 0.24 * grana(floor(uv * vec2(960.0, 540.0)) + floor(TIME * 24.0));
	vec2 q = uv - 0.5;
	fuori *= 1.0 - smoothstep(0.35, 0.78, length(q * vec2(1.15, 1.0)));
	COLOR = vec4(fuori, 1.0);
}
