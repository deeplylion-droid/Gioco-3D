// Il vetro della cupola: pioggia (com'era), il mare che ci passa sopra, lei che lo accende come una campana di medusa.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 centro = vec3(0.0, 12.5, -5.0);
uniform float raggio = 13.0;
uniform float costole = 32.0;
uniform bool guscio = false;              // il guscio d'acqua 30 cm fuori dal vetro: si vede solo quando c'e' il mare (riempie i vetri rotti)
uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform float opacita = 0.14;
uniform float lampo = 0.0;
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);
group_uniforms mare;
uniform float mare = 0.0;                 // 0 aria, 1 tutta sott'acqua: il fronte dell'onda che attraversa il vetro
uniform float scola = 0.0;                // 0..1: l'acqua se ne va dal colmo verso il tamburo
uniform vec2 verso_onda = vec2(0.93, 0.36);
uniform vec3 colore_mare : source_color = vec3(0.012, 0.075, 0.08);
uniform vec3 luce_mare : source_color = vec3(0.10, 0.42, 0.40);
group_uniforms lei;
uniform float campana = 0.0;              // quanto è accesa
uniform float battito = 0.0;              // dove sta l'anello di luce: 0 al colmo, 1 al tamburo
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);
uniform float occhio = 0.0;               // la campana diventa l'occhio: 0..1
uniform float pupilla = 0.20;             // raggio della pupilla (parte del raggio della cupola)
uniform vec2 guarda = vec2(0.0, 0.0);     // di quanto si sposta la pupilla verso il giocatore (stesse unita')

float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.03 + 7.1) * 0.27 + vn(p * 4.1 + 3.7) * 0.15 + vn(p * 8.3) * 0.08; }

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 q = (wp.xz - centro.xz) / raggio;
	float rr = length(q);
	float ang = atan(q.x, q.y);
	vec3 vista = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);

	// --- il mare: il fronte bianco che sale da un lato e copre tutto, poi scola dal colmo
	vec2 d = normalize(verso_onda);
	float s = dot(q, d);
	float t = dot(q, vec2(-d.y, d.x));
	float bordo = (fbm(vec2(t * 3.0, TIME * 0.5)) - 0.5) * 0.35 + (fbm(vec2(t * 11.0, s * 4.0 - TIME * 1.7)) - 0.5) * 0.12;
	float fronte = mix(-1.35, 1.35, mare) + bordo;
	float coperto = smoothstep(fronte + 0.015, fronte - 0.03, s);
	float scolo = mix(-0.25, 1.35, scola) + (fbm(vec2(ang * 9.0, rr * 2.0 - TIME * 0.8)) - 0.5) * 0.45;
	coperto *= smoothstep(scolo - 0.05, scolo + 0.05, rr);
	float dietro = fronte - s;                                        // quanto il fronte è già passato
	float grana = fbm(q * 9.0 + d * TIME * -1.6) * 0.65 + fbm(q * 26.0 + d * TIME * -2.6) * 0.35;
	float schiuma = coperto * smoothstep(0.62 - 0.42 * exp(-max(dietro, 0.0) * 3.2), 0.86, grana + 0.42 * exp(-max(dietro, 0.0) * 5.0));
	// la luna attraverso l'acqua: una finestra chiara in alto, rotta dalle onde
	float onde = 1.0 - abs(fbm(q * 3.2 + vec2(TIME * 0.22, TIME * 0.13)) * 2.0 - 1.0);
	onde = pow(onde, 5.0) + 0.5 * pow(1.0 - abs(fbm(q * 6.5 - vec2(TIME * 0.31, 0.0)) * 2.0 - 1.0), 7.0);
	float alto = pow(clamp(vista.y, 0.0, 1.0), 1.4);
	vec3 acqua = colore_mare * (0.35 + 0.5 * alto) + luce_mare * onde * (0.05 + 0.30 * alto);
	acqua += vec3(0.55, 0.72, 0.72) * schiuma * 0.30;

	// --- lei: la cupola è la sua campana. I canali corrono lungo le costole, l'anello di luce scende dal colmo
	float per_costola = abs(fract(ang * costole / TAU + 0.5) - 0.5) * TAU / costole * rr * raggio;   // metri dalla costola
	float anello = exp(-pow((rr - battito * 1.25) / 0.17, 2.0));
	float resto = exp(-max(battito * 1.25 - rr, 0.0) * 2.4) * step(rr, battito * 1.25);
	float luce_b = clamp(anello + 0.35 * resto, 0.0, 1.3);
	float canale = exp(-per_costola / 0.16) * smoothstep(0.05, 0.2, rr);
	float vena = exp(-abs(per_costola - 0.55 - 0.35 * vn(vec2(rr * 14.0, floor(ang * costole / TAU)))) / 0.05) * 0.35;
	float cuore = exp(-rr * rr * 26.0) * (0.75 + 0.25 * cos(ang * 4.0));
	float orlo = exp(-pow((rr - 0.965) / 0.03, 2.0)) * smoothstep(0.35, 0.0, per_costola - 0.35);
	float membrana = 0.10 + 0.14 * fbm(q * 5.0 + TIME * 0.1);
	vec3 lei = colore_lei * campana * (luce_b * (canale * 3.2 + vena * 1.6 + membrana * 1.7 + orlo * 3.0) + cuore * (0.7 + 1.2 * exp(-battito * 4.0)) + membrana * 0.18);

	// l'occhio: iride a fibre fra gli anelli di ferro, pupilla nera che si sposta verso chi guarda, sclera spenta, vene
	vec2 qo = q - guarda * smoothstep(0.75, 0.0, rr);
	float ro = length(qo);
	float ao = atan(qo.x, qo.y);
	float iride = smoothstep(0.66, 0.60, ro) * smoothstep(pupilla - 0.015, pupilla + 0.03, ro);
	float fibre = 0.45 + 0.55 * vn(vec2(ao * 26.0, ro * 5.0)) + 0.35 * vn(vec2(ao * 71.0, ro * 9.0));
	float corona = exp(-pow((ro - 0.63) / 0.022, 2.0)) + 0.7 * exp(-pow((ro - pupilla - 0.03) / 0.02, 2.0));
	float vene_o = smoothstep(0.055, 0.0, abs(fbm(vec2(ang * 5.0, rr * 7.0)) - 0.5)) * smoothstep(0.62, 1.0, rr);
	vec3 occ = mix(vec3(1.0, 0.33, 0.62), vec3(1.0, 0.62, 0.80), fibre) * iride * fibre * 1.25 + vec3(1.0, 0.10, 0.36) * corona * 1.2;
	occ += vec3(0.55, 0.30, 0.42) * smoothstep(0.64, 0.70, ro) * (0.30 + 0.10 * fbm(q * 7.0)) + vec3(0.9, 0.02, 0.12) * vene_o * 0.8;
	float nero = max(smoothstep(pupilla + 0.01, pupilla - 0.02, ro), smoothstep(0.125, 0.105, rr));
	occ *= 1.0 - smoothstep(0.125, 0.105, rr);
	acqua = mix(acqua, acqua * 0.12, occhio * max(nero, 0.6));
	lei = mix(lei, occ, occhio);

	float a = mix(clamp(opacita + lampo * 0.05, 0.0, 1.0), 0.985, coperto);
	ALBEDO = mix(colore, vec3(0.0), coperto);
	ALPHA = max(a, clamp(max(campana * luce_b * 0.55, occhio * 0.97), 0.0, 0.985));
	if (guscio) { ALPHA = coperto * 0.985; }
	ROUGHNESS = mix(0.08, 0.3, coperto);
	SPECULAR = 0.5 * (1.0 - coperto);
	EMISSION = colore_lampo * lampo * 0.02 * (1.0 - coperto) + acqua * coperto * (1.0 + lampo * 2.5) + lei;
}
