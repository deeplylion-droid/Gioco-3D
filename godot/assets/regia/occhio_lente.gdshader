shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Colpo 9, «L'occhio nella lente»: il suo occhio ingrandito dal vetro curvo dell'acquario, sul lato lontano, solo sopra il pelo
// dell'acqua. grande 0 = un punto rosa, 1 = riempie il vetro. palpebra 0 = aperto, 1 = chiuso.
uniform float grande : hint_range(0.0, 1.0) = 0.0;
uniform float palpebra : hint_range(0.0, 1.0) = 0.0;
uniform float forza : hint_range(0.0, 1.0) = 1.0;
uniform float pelo = 0.0;              // quota dell'acqua (mondo)
uniform float vuoto = 0.5;             // la parte di vetro senza acqua (0-1): l'occhio la riempie
uniform vec2 sguardo = vec2(0.0);
uniform float tempo = 0.0;
varying vec3 mondo;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (mondo.y < pelo + 0.01 || forza <= 0.0) { discard; }
	// al centro dell'occhio; il vetro curvo allarga in mezzo e stringe ai lati
	vec2 p = vec2((UV.x - 0.5) * 2.57, (UV.y - vuoto * 0.5) * 2.52) * 1.22 / (max(vuoto, 0.25) * 2.6);
	p *= mix(17.0, 1.0, pow(grande, 0.55));
	p += 0.012 * vec2(n(UV * 7.0 + tempo * 0.4), n(UV * 7.0 + 9.0 - tempo * 0.4)) * (1.0 - 0.6 * grande);
	float r = length(p * vec2(0.80, 1.0));
	// la mandorla: due archi, e la palpebra che scende
	float apri = 1.0 - palpebra;
	float arco = 0.80 * sqrt(max(0.0, 1.0 - pow(abs(p.x) / 1.32, 2.2)));
	float su = -arco * apri + 0.10 * palpebra;
	float giu = arco * 0.80 * mix(1.0, 0.25, palpebra);
	float dentro = smoothstep(-0.03, 0.03, p.y - su) * smoothstep(-0.03, 0.03, giu - p.y) * step(abs(p.x), 1.32);
	// il bulbo: panna, più scuro ai bordi, vene fini
	vec3 bulbo = mix(vec3(0.80, 0.66, 0.60), vec3(0.34, 0.10, 0.14), smoothstep(0.35, 1.25, r));
	vec2 q = p + 0.13 * vec2(n(p * 3.0), n(p * 3.0 + 7.0));
	float ang = atan(q.y, q.x);
	float vene = smoothstep(0.12, 0.0, abs(n(vec2(ang * 5.5, r * 2.0)) - 0.5)) * smoothstep(0.42, 0.95, r);
	bulbo = mix(bulbo, vec3(0.46, 0.02, 0.07), vene * 0.75);
	// l'iride rosa con le fibre, la pupilla che si allarga, il riflesso della sala capovolta
	vec2 c = p - sguardo * 0.22;
	float ri = length(c);
	float a = atan(c.y, c.x);
	float fibre = 0.55 + 0.45 * n(vec2(a * 14.0, ri * 6.0)) - 0.25 * n(vec2(a * 40.0, 3.0));
	vec3 iride = mix(vec3(1.0, 0.24, 0.52), vec3(0.32, 0.01, 0.15), smoothstep(0.20, 0.47, ri)) * fibre * 1.5;
	float pupilla = mix(0.13, 0.20, grande);
	bulbo = mix(bulbo, iride, smoothstep(0.48, 0.455, ri));
	bulbo = mix(bulbo, vec3(0.004, 0.001, 0.003), smoothstep(pupilla + 0.02, pupilla - 0.01, ri));
	bulbo += vec3(0.75, 0.85, 0.9) * smoothstep(0.075, 0.03, length((c - vec2(-0.13, -0.16)) * vec2(1.0, 1.7)));
	// la pelle attorno, bagnata e scura; l'orlo della palpebra
	vec3 pelle = vec3(0.16, 0.035, 0.07) * (0.6 + 0.6 * n(p * 5.0)) * smoothstep(2.0, 0.7, r);
	float orlo = exp(-abs(p.y - su) * 26.0) * step(abs(p.x), 1.32);
	pelle += vec3(0.42, 0.10, 0.18) * orlo;
	vec3 col = mix(pelle, bulbo * (0.55 + 0.45 * smoothstep(0.0, 0.35, p.y - su)), dentro);
	// da lontano è solo un punto di luce rosa
	float punto = 1.0 - smoothstep(0.15, 0.70, grande);
	float maschera = smoothstep(1.9, 1.2, r);
	vec3 luce = vec3(1.0, 0.25, 0.5) * exp(-r * r * 2.0) * punto * 1.4;
	// il vetro curvo si mangia i lati, l'acqua rimasta lo sporca, la luce viene solo da dentro l'iride
	float lati = smoothstep(0.0, 0.17, UV.x) * smoothstep(1.0, 0.83, UV.x) * smoothstep(0.0, 0.10 , UV.y) ;
	float cola = 0.72 + 0.28 * n(vec2(UV.x * 46.0, UV.y * 3.0 + tempo * 0.03));
	float buio = mix(1.0, 0.26, smoothstep(0.32, 1.05, ri));
	col *= buio * cola * lati * 0.54;
	ALBEDO = (col * maschera * smoothstep(0.10, 0.75, grande) + luce * lati) * forza;
	if (max(maschera, exp(-r * r * 2.0)) * lati * forza < 0.03) { discard; }
}
