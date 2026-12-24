shader_type spatial;
// La scia dello squalo nel fiume lento (SqualoFiume), sul pelo dell'acqua scura:
// - due baffi di schiuma a V che si aprono dietro la pinna (COLOR.r = 0): UV.x lungo il baffo (0 alla pinna, 1 in fondo,
//   [member lunghezza] m), UV.y di traverso. Schiuma rotta, non un nastro (riscontro del coordinatore del 17 dicembre):
//   fitta e chiara nel primo metro e mezzo, poi si sfalda in strisce e chiazze con l'acqua scura in mezzo, in fondo solo
//   fili sottili; la grana è stirata lungo il baffo e scorre all'indietro, e i bordi li mangia la grana (una soglia sul
//   rumore), non una sfumatura liscia;
// - il collare (COLOR.r = 1): un anello irregolare di schiuma intorno alla base della pinna. UV.x da dentro (0, contro
//   la pinna) a fuori (1), UV.y il giro intorno. La pinna scura si staglia sul collare chiaro.
// La schiuma ha luce propria, uguale in tutti i tratti (decisione del coordinatore del 17 dicembre). Quando attacca, con
// la testa fuori, i baffi e il collare si spengono e c'è l'anello intorno alla testa (COLOR.g = 1, [member testa]).
// (24 dicembre) questa è la copia che riceve la luce: al buio la schiuma è buia, sotto una lampada è bianca. Prima, con luce propria,
// era un anello di carta nel nero (97 su 255 sopra un'acqua a 2). L'altra resta in scia_squalo.gdshader.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform float forza : hint_range(0.0, 2.0) = 1.0;
uniform vec3 colore : source_color = vec3(0.80, 0.86, 0.84);
uniform float luce : hint_range(0.0, 2.0) = 0.35;  // quanto è chiara la schiuma (1: il colore pieno)
uniform float collare : hint_range(0.0, 1.0) = 1.0;  // 0 quando attacca: la pinna non c'è più
uniform float baffi : hint_range(0.0, 1.0) = 1.0;  // 0 quando attacca: con la testa fuori i baffi non ci sono
uniform float testa : hint_range(0.0, 1.0) = 0.0;  // quando attacca: l'anello intorno alla testa (COLOR.g = 1)
uniform float lunghezza = 5.0;   // quanto è lungo un baffo (m): SqualoFiume.SCIA_LUNGA

float caso(vec2 i) {
	return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), u.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), u.x), u.y);
}

float grana(vec2 p) {
	return rumore(p) * 0.55 + rumore(p * 2.1 + vec2(5.3, 1.7)) * 0.3 + rumore(p * 4.3 + vec2(2.9, 8.1)) * 0.15;
}

void fragment() {
	float a;
	float chiaro;
	float grana_luce = 0.6;
	if (COLOR.r > 0.5) {
		// il collare (e l'anello della testa): un anello rotto, il bordo di fuori irregolare, la grana che gira piano
		float bordo = 0.3 + 0.6 * grana(vec2(UV.y * 11.0, TIME * 0.4));
		float g = grana(vec2(UV.y * 26.0 + TIME * 0.6, UV.x * 5.0 - TIME * 1.2));
		float anello = 1.0 - abs(UV.x / max(bordo, 0.05) - 0.35) * 1.6;
		// (l'anello della testa è più fitto davanti, dove la testa spinge l'acqua: UV.y 0 è davanti)
		float fronte = COLOR.g > 0.5 ? 0.12 * (0.5 + 0.5 * cos(UV.y * 6.2832)) : 0.0;
		a = step(UV.x, bordo) * smoothstep(0.42, 0.5, g * 0.7 + anello * 0.35 + fronte) * (COLOR.g > 0.5 ? testa : collare);
		grana_luce = g;
		chiaro = 1.3;
	} else {
		float u = UV.x;
		float d = u * lunghezza;
		float lato = 1.0 - abs(UV.y * 2.0 - 1.0);
		// la grana stirata lungo il baffo (chiazze lunghe 0,4 m, larghe pochi centimetri) che scorre all'indietro, e i fili:
		// strisce sottili lungo il baffo
		float g = grana(vec2(d / 0.4 - TIME * 2.4, UV.y * 7.0));
		float fili = rumore(vec2(d / 1.8 - TIME * 2.4, UV.y * 12.0));
		// quanto è fitta: quasi piena nel primo metro e mezzo, poi si sfalda; in fondo restano i fili
		float sfalda = smoothstep(1.0, 4.5, d);
		float v = (g * 0.65 + fili * 0.35) * (0.35 + 0.65 * lato);
		float soglia = mix(0.26, 0.56, sfalda);
		a = smoothstep(soglia, soglia + 0.07, v);
		grana_luce = g;
		// l'attacco del baffo alla pinna e la fine
		a *= smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(0.85, 1.0, u));
		a *= baffi;
		chiaro = mix(1.3, 0.75, smoothstep(0.2, 0.7, u));
	}
	// (la schiuma non è piatta: più chiara dove è più fitta)
	ALBEDO = colore * min(1.0, 0.62 * chiaro * (0.7 + 0.5 * grana_luce));
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// (un filo: al buio si intuisce che l'acqua si è rotta)
	EMISSION = colore * 0.004 * grana_luce;
	ALPHA = clamp(a * 0.92 * forza, 0.0, 1.0);
}
