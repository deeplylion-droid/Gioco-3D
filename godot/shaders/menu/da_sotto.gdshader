// L'apertura del titolo, vista da sott'acqua guardando in su: tutto quello che sta sopra il pelo sta dentro un cerchio
// (la finestra di Snell), che trema con le onde; fuori dal cerchio il pelo è uno specchio scuro. Salendo il cerchio si allarga
// finché non passa lo schermo: siamo fuori. Un passaggio sullo schermo, sotto le voci.
shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec2 centro = vec2(0.64, 0.42);
/** Raggio del cerchio in altezze di schermo. */
uniform float raggio = 0.4;
/** 0..1 quanto c'è l'effetto. */
uniform float quanto = 1.0;
uniform float tempo = 0.0;
uniform vec3 rosa = vec3(1.0, 0.16, 0.46);
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d = (uv - centro) * vec2(asp, 1.0);
	float r = length(d);
	vec2 dir = d / max(r, 1e-4);
	float ang = atan(d.y, d.x);
	// onde grandi che passano sulla finestra, e quelle fini
	float n1 = texture(rumore, d * 0.55 + vec2(tempo * 0.07, -tempo * 0.05)).r - 0.5;
	float n2 = texture(rumore, d * 1.6 - vec2(tempo * 0.11, tempo * 0.03)).g - 0.5;
	float bordo = raggio * (1.0 + 0.022 * sin(ang * 3.0 + tempo * 2.1) + 0.010 * sin(ang * 8.0 - tempo * 3.3) + 0.06 * n1);
	float k = r / max(bordo, 1e-4);
	float dentro = smoothstep(1.02, 0.93, k);
	// verso il bordo l'immagine si schiaccia e si spezza: lì c'è tutto l'orizzonte
	float schiaccia = smoothstep(0.55, 1.0, k);
	vec2 off = vec2(n1, n2) * mix(0.018, 0.075, schiaccia) + dir * vec2(1.0 / asp, 1.0) * schiaccia * schiaccia * 0.10;
	vec2 u = clamp(uv + off, vec2(0.001), vec2(0.999));
	vec3 c;
	vec2 ca = dir * vec2(1.0 / asp, 1.0) * (0.0015 + 0.010 * schiaccia);
	c.r = texture(schermo, clamp(u + ca, vec2(0.001), vec2(0.999))).r;
	c.g = texture(schermo, u).g;
	c.b = texture(schermo, clamp(u - ca, vec2(0.001), vec2(0.999))).b;
	// lo specchio: il fondo rosa rovesciato, che si perde nel nero
	vec2 us = clamp(vec2(uv.x, 1.0 - uv.y * 0.35) + vec2(n2, n1) * 0.05, vec2(0.001), vec2(0.999));
	vec3 sp = textureLod(schermo, us, 6.0).rgb * vec3(0.55, 0.30, 0.42);
	sp += rosa * 0.055 * smoothstep(0.35, 1.05, uv.y + n1 * 0.3) + vec3(0.002, 0.006, 0.010);
	float rete = pow(clamp(1.0 - abs(n1 * 2.0 + n2), 0.0, 1.0), 14.0);
	sp += rosa * rete * 0.020 * smoothstep(2.4, 1.0, k);
	// il bordo acceso, a scaglie
	float filo = exp(-abs(k - 0.985) * 55.0) * (0.45 + 0.9 * texture(rumore, vec2(ang * 0.8, tempo * 0.12)).r);
	vec3 f = mix(sp, c, dentro) + (vec3(0.42, 0.50, 0.62) + rosa * 0.25) * filo * 0.55 * smoothstep(2.0, 0.7, raggio);
	vec3 pulito = texture(schermo, uv).rgb;
	COLOR = vec4(mix(pulito, f, quanto), 1.0);
}
