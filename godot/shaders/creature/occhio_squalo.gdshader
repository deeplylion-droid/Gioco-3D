shader_type spatial;
// L'occhio del mostro-squalo nuovo: nero, bagnato, con un punto di luce. Con le luci della scena, che gli stanno dietro o appena sopra, non se ne accendeva
// nessuno e l'occhio sembrava un buco: qui il riflesso c'è sempre, dalla parte di chi guarda, e vale quanto la luce del corridoio. Sta un po' in basso, come lo
// darebbe il pavimento bagnato: con le palpebre calate, che è quasi sempre, più in alto non si vedrebbe.
uniform sampler2D colore : source_color, filter_linear_mipmap, repeat_enable;
uniform float rugosa : hint_range(0.0, 1.0) = 0.1;
/// Quanto si accende (lo dice risveglio_squalo.gd: la luce della scena, 0-1).
uniform float luccica = 1.0;
uniform vec3 tinta : source_color = vec3(0.86, 0.78, 1.0);
/// Da dove viene il riflesso, rispetto a chi guarda (destra, su, verso di lui).
uniform vec3 da = vec3(-0.20, -0.30, 0.93);

void fragment() {
	ALBEDO = texture(colore, UV).rgb;
	ROUGHNESS = rugosa;
	vec3 r = reflect(-VIEW, NORMAL);
	// il punto, e attorno un alone appena più chiaro del nero, che fa sentire la curva del bulbo
	float k = dot(r, normalize(da));
	EMISSION = tinta * (smoothstep(0.970, 0.990, k) * 0.7 + smoothstep(0.55, 1.0, k) * 0.0035) * luccica;
}
