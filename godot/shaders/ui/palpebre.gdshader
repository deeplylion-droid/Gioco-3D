// Il nero fra la morte e la ripartenza: l'interno delle tue palpebre. Chi ti riporta indietro ti passa davanti con la sua
// luce, rosa lei e turchese i bambini. La muove Palpebre (scripts/regia/palpebre.gd).
shader_type canvas_item;
render_mode unshaded;

uniform float apertura = 0.0;                         // 0 chiuse, 1 aperte (oltre 1,3 lo schermo è tutto libero)
uniform float tempo = 0.0;
uniform vec2 dove = vec2(0.5, 0.45);                  // la luce, sullo schermo (0-1)
uniform float luce : hint_range(0.0, 1.0) = 0.0;
uniform vec3 colore : source_color = vec3(1.0, 0.30, 0.62);
uniform float sfoca : hint_range(0.0, 1.0) = 0.0;     // appena aperti non mettono a fuoco
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;

float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 q = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
	// le due palpebre: archi che si aprono, quella di sopra di più; l'orlo è sfocato (troppo vicino per metterlo a fuoco)
	float arco = 0.30 * (1.0 - pow(abs(q.x) / (0.5 * asp), 2.0));
	float a = max(apertura, 0.0) * 1.4;
	float su = 0.03 - a * (0.62 + arco);
	float giu = 0.03 + a * (0.42 + arco * 0.8);
	float bordo = mix(0.030, 0.17, min(a, 1.0));
	// le ciglia: un'ombra a ciocche lungo l'orlo di sopra
	float ciglia = (n2(vec2(q.x * 34.0 + q.y * 6.0, 1.7)) - 0.5) * 0.05 * smoothstep(0.02, 0.3, a);
	float aperto = smoothstep(su - bordo, su + bordo, q.y + ciglia) * smoothstep(giu + bordo, giu - bordo, q.y) * smoothstep(0.0, 0.06, a);
	// la luce che passa dietro la pelle: grande, molle, con le ombre di dita che la coprono e la scoprono
	vec2 c = vec2((dove.x - 0.5) * asp * 1.7, dove.y - 0.5 + 0.02 * sin(tempo * 1.7));
	float dist = length((q - c) * vec2(0.85, 1.2));
	float g = exp(-dist * 2.3);
	vec2 m = vec2((q.x - c.x) * 2.6 + (q.y - c.y) * 0.9 + tempo * 0.35, (q.y - c.y) * 1.1 - (q.x - c.x) * 0.5 + 4.0);
	float dita = 1.0 - 0.45 * smoothstep(0.25, 0.95, n2(m) * 0.7 + n2(m * 2.1 + 3.0) * 0.3);
	// i capillari: creste sottili a due scale, si vedono solo dove passa la luce
	vec2 v = q * 5.0 + vec2(n2(q * 4.0), n2(q * 4.0 + 9.0)) * 1.6;
	float c1 = 1.0 - abs(n2(v) * 2.0 - 1.0);
	float c2 = 1.0 - abs(n2(v * 2.3 + 5.0) * 2.0 - 1.0);
	float vene = smoothstep(0.90, 1.0, c1) * 0.6 + smoothstep(0.93, 1.0, c2) * 0.4;
	float pelle = 0.78 + 0.30 * n2(q * 3.0 + 4.0) + 0.12 * n2(q * 70.0);
	// il nero non è mai nero: un rosso di carne, appena
	vec3 col = vec3(0.012, 0.0028, 0.0034) * pelle;
	col += (colore * colore * vec3(1.0, 0.62, 0.68) + vec3(0.10, 0.010, 0.012) * colore.r) * g * dita * pelle * 0.66 * luce;
	col *= 1.0 - 0.34 * vene * smoothstep(0.05, 0.35, g) * luce;
	// la fessura fa luce sull'orlo
	col += vec3(0.10, 0.035, 0.030) * smoothstep(0.5, 0.0, abs(q.y - 0.03)) * smoothstep(0.0, 0.25, a) * (1.0 - smoothstep(0.6, 1.2, a)) * 0.35;
	// il rumore dell'occhio al buio
	col += (h1(floor(FRAGCOORD.xy * 0.5) + floor(tempo * 12.0)) - 0.5) * 0.006;
	col = max(col, vec3(0.0));
	if (sfoca > 0.01 && aperto > 0.0) {
		// quello che si vede fra le ciglia, ancora fuori fuoco
		vec3 f = vec3(0.0);
		for (int k = 0; k < 6; k++) {
			float an = float(k) * 1.0472;
			f += textureLod(schermo, clamp(SCREEN_UV + vec2(cos(an) / asp, sin(an)) * 0.010 * sfoca, vec2(0.002), vec2(0.998)), 2.6 * sfoca).rgb;
		}
		COLOR = vec4(mix(col, f / 6.0, aperto), 1.0);
	} else {
		COLOR = vec4(col, 1.0 - aperto);
	}
}
