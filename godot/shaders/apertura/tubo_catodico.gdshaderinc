// Il tubo che si spegne: l'ultima immagine dello spot si schiaccia in una riga, la riga in un punto, il punto muore.
// Lo usano il vetro (vetro_televisore) e il suo riflesso sul bagnato (riflesso_televisore): così muoiono insieme.
uniform sampler2D immagine : source_color, hint_default_black, repeat_disable, filter_linear_mipmap;
uniform float largo = 1.0;       // 1 intera, 0 un punto
uniform float alto = 1.0;        // 1 intera, 0 una riga
uniform float forza = 0.0;       // 0 spento

vec3 tubo(vec2 uv, float morbido) {
	vec2 meta = vec2(mix(0.016, 0.47, largo), mix(0.011, 0.45, alto));
	vec2 q = (uv - 0.5) / meta;                       // -1..1 dentro l'immagine
	vec2 orlo = vec2(0.006 + morbido) / meta;
	vec2 dentro = 1.0 - smoothstep(vec2(1.0) - orlo * 0.5, vec2(1.0) + orlo, abs(q));
	vec3 c = textureLod(immagine, clamp(q * 0.5 + 0.5, 0.0, 1.0), morbido * 40.0).rgb;
	// schiacciandosi la stessa luce sta in meno spazio: diventa bianca
	float caldo = 1.0 - alto;
	c = mix(c * 1.15, vec3(1.0, 0.95, 0.97), caldo * 0.82) * (1.0 + caldo * 4.5 + (1.0 - largo) * 5.0);
	// l'alone sul vetro
	vec2 d = max(abs(uv - 0.5) - meta, vec2(0.0));
	float alone = exp(-length(d * vec2(1.0, 1.7)) * 11.0) * caldo * 0.42;
	return (c * dentro.x * dentro.y + vec3(1.0, 0.72, 0.84) * alone) * forza;
}
