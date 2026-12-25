shader_type canvas_item;
// Gli occhi chiusi del giocatore («Ti rimette a posto», reparto regista): il nero dopo la presa non è nero, sono le tue
// palpebre, e fuori c'è lei con la sua luce che ti culla. Poi si aprono.
// apertura 0 = chiusi, 1 = spalancati (niente da disegnare: il nodo si nasconde).
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float apertura : hint_range(0.0, 1.0) = 0.0;
uniform float luce : hint_range(0.0, 1.0) = 0.0;     // quanto è vicina la sua luce
uniform vec2 dove = vec2(0.5, 0.45);                 // da che parte viene
uniform vec3 colore : source_color = vec3(1.0, 0.30, 0.50);
uniform float tempo = 0.0;
uniform float sfoca : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = (uv - 0.5) * vec2(asp, 1.0);
	// la fessura: una lente che si apre, la palpebra di sopra fa più strada di quella di sotto
	float arco = sqrt(max(0.0, 1.0 - p.x * p.x / 1.9));
	float su = -(apertura * 1.25) * arco + 0.10 * (1.0 - apertura);
	float giu = (apertura * 0.95) * arco + 0.10 * (1.0 - apertura);
	float bordo = mix(0.035, 0.16, apertura);
	float dentro = smoothstep(su - bordo, su + bordo, p.y) * (1.0 - smoothstep(giu - bordo, giu + bordo, p.y));
	dentro *= step(0.001, apertura);
	// la pelle vista da dentro: il rosso scuro del sangue, le vene, la luce che passa
	vec2 d = (uv - dove) * vec2(asp, 1.15);
	float r = length(d);
	float alone = exp(-r * r * 3.2) + 0.28 * exp(-r * 1.9);
	float macchie = 0.72 + 0.28 * rumore(p * 3.0 + tempo * 0.05) + 0.12 * (rumore(p * 11.0) - 0.5);
	vec2 q = p + 0.10 * vec2(rumore(p * 4.0 + 3.0), rumore(p * 4.0 + 9.0));
	float vene = smoothstep(0.045, 0.0, abs(rumore(q * 5.0) - 0.5)) * 0.35 + smoothstep(0.03, 0.0, abs(rumore(q * 9.0 + 4.0) - 0.5)) * 0.16;
	vec3 pelle = mix(vec3(0.42, 0.035, 0.05), colore, clamp(alone * 0.75, 0.0, 1.0)) * alone * macchie * (1.0 - vene);
	vec3 chiuso = pelle * luce * 0.62 + (hash(uv * 917.0 + fract(tempo)) - 0.5) * 0.010 * step(0.02, luce);
	// il mondo fra le ciglia: sfocato finché l'occhio non è aperto
	vec3 mondo = textureLod(schermo, uv, sfoca * 3.6).rgb;
	mondo *= mix(0.55, 1.0, smoothstep(0.0, 0.7, apertura));
	COLOR = vec4(mix(max(chiuso, vec3(0.0)), mondo, dentro), 1.0);
}
