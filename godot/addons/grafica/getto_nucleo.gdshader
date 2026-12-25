// Il nucleo del getto come acqua vera, non un nastro bianco. Vertici da RibbonArrays
// (nastro rivolto alla camera, illuminato come un cilindro): acqua lucida che rifrange quello che
// ha dietro, riflessi forti, turbolenza che scorre col getto; diventa bianca solo dove si sfalda
// (COLOR.a scende verso la fine del volo).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 colore : source_color = vec4(0.72, 0.86, 0.95, 1.0);
uniform float rifrazione = 0.05;
uniform float turbolenza = 1.0;
// Quanto è bianco già all'uscita (0 = trasparente lucido, 1 = tutto schiuma).
uniform float bianco_base : hint_range(0.0, 1.0) = 0.12;
// La luce propria dell'acqua: 0,06 la chiara (al buio si legge appena), 1,2 quella di lei.
uniform float bagliore = 0.0;
uniform float opacita : hint_range(0.0, 1.0) = 0.9;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float l = UV.y;   // scorre con l'acqua (nascita del pezzetto)
	float vis = COLOR.a;
	float rotto = clamp(1.0 - vis, 0.0, 1.0);
	// una corda che si strozza: appena uscita è piena, poi trema, poi si fa a perle (un filo d'acqua si spezza così)
	float onda = 0.5 + 0.5 * sin(l * 15.0 + 2.2 * noise(vec2(l * 1.3, 5.0)));
	float strozza = 1.0 - smoothstep(0.3, 0.95, rotto) * 0.55 * onda;
	x /= strozza;
	// Fili: tante vene sottili e lunghe che corrono col getto e si intrecciano piano, a due grane.
	float storto = (noise(vec2(l * 0.8, 3.0)) - 0.5) * 0.7 + (noise(vec2(l * 2.7, 11.0)) - 0.5) * 0.3 * turbolenza;
	float f1 = noise(vec2(x * 5.0 + storto * 3.0, l * 0.55));
	float f2 = noise(vec2(x * 13.0 - storto * 5.0 + 9.0, l * 1.4));
	float f3 = noise(vec2(x * 29.0 + 4.0, l * 3.6));
	float vene = f1 * 0.45 + f2 * 0.35 + f3 * 0.2;
	float turb = (vene - 0.5) * 2.0 * turbolenza;
	float xr = clamp(x + storto * 0.12, -1.0, 1.0);
	vec3 side = normalize(TANGENT);
	vec3 n = normalize(side * (xr + turb * 0.38) + VIEW * sqrt(max(1.0 - xr * xr, 0.03)));
	NORMAL = n;
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	// Il bordo non e' una riga: i fili di fuori si staccano, sempre di piu' lontano dalla lancia.
	float frangia = (f2 * 0.6 + f3 * 0.4 - 0.5) * (0.35 + 1.1 * rotto);
	float bordo = 1.0 - smoothstep(0.62, 0.95, abs(x) + frangia);
	// Il cuore e' pieno e bianco d'aria; ai lati si vede attraverso.
	float cuore = exp(-x * x * 5.0);
	float schiuma = clamp(smoothstep(0.62, 1.0, vene * 0.85 + rotto * 0.5 + bianco_base), 0.0, 1.0);
	vec2 off = n.xy * rifrazione * (1.0 - abs(xr));
	vec3 dietro = textureLod(schermo, SCREEN_UV + off, 1.5 * schiuma).rgb;
	// (l'acqua limpida non ha un colore suo sotto la luce: solo la schiuma è bianca. Con l'azzurro sembrava vernice)
	ALBEDO = mix(colore.rgb * (bagliore > 0.5 ? 0.12 : 0.0), colore.rgb * 0.2 + vec3(0.5), schiuma);
	vec3 intorno = textureLod(schermo, SCREEN_UV, 5.5).rgb;
	// (il vetro lascia passare il colore di quello che c'è dietro; la tinta dell'acqua è un velo)
	vec3 velo = mix(vec3(1.0), colore.rgb, bagliore > 0.5 ? 1.0 : 0.35);
	float cresta = smoothstep(0.60, 0.80, f3 * 0.55 + f2 * 0.45);
	EMISSION = (dietro * mix(1.05, 0.35, schiuma) + intorno * (2.2 * schiuma + 3.2 * fres + 3.0 * cresta + 0.5)) * velo;
	EMISSION += colore.rgb * (bagliore > 0.5 ? bagliore * (0.3 + 0.7 * fres + 0.9 * schiuma + 0.5 * cuore)
			// la chiara è vetro: la luce propria sta sui bordi e nella schiuma, dentro si vede attraverso
			: bagliore * (0.12 + 1.6 * fres + 2.2 * cresta + 1.4 * schiuma));
	ROUGHNESS = mix(0.03, 0.35, schiuma);
	SPECULAR = 1.0;
	METALLIC = 0.0;
	BACKLIGHT = colore.rgb * 0.4 * schiuma;
	// Lontano si apre in fili separati, non sbiadisce tutto insieme.
	float erosione = smoothstep(rotto * 0.72 - 0.14, rotto * 0.72 + 0.2, vene + cuore * 0.15 + (0.5 - onda) * 0.5 * rotto);
	ALPHA = clamp(mix(0.55, 1.0, max(max(fres, schiuma), cresta)) * opacita * bordo * erosione * min(vis * 3.0, 1.0), 0.0, 1.0);
}
