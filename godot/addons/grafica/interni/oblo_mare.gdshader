shader_type spatial;
render_mode cull_disabled;
// Il mare dietro il vetro di un oblò, tutto calcolato: nuvole nere, il lampo, il pelo dell'onda che sale oltre il vetro, il verde
// e le bolle, e il nastro magenta che scivola via quando scende. Lo sguardo ha la parallasse: è un buco, non un quadro.
// UV: 0..1 sul disco. livello, lampo, nastro li mette ObloMare (scripts/interni/oblo_mare.gd).
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float raggio = 0.225;
uniform float livello = -0.6;      // il pelo dell'acqua, -1 fondo del vetro, 1 cima, oltre 1 = tutto sotto
uniform float pendenza = 0.0;      // radianti
uniform float lampo : hint_range(0.0, 1.0) = 0.0;
uniform float nastro : hint_range(0.0, 1.0) = 0.0;   // 0 non c'è, 1 attraversa il vetro
uniform float luce = 1.0;

varying vec3 vista;

void vertex() {
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vista = VERTEX - cam;
}

float rum(vec2 p) { return texture(rumore, p).r; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;          // -1..1 sul vetro, y in alto
	float r = length(p);
	// il fondo sta a 1,2 m dietro il vetro: quanto si sposta il punto guardando di lato
	vec3 v = normalize(vista);
	vec2 obl = v.xy / max(abs(v.z), 0.25);
	vec2 f = p * raggio + obl * 1.2;      // metri sul fondo
	vec2 vic = p * raggio + obl * 0.10;
	// cielo di tempesta
	float n = rum(f * 0.16 + vec2(TIME * 0.006, 0.0)) * 0.65 + rum(f * 0.55 - vec2(TIME * 0.011, 0.0)) * 0.35;
	vec3 cielo = mix(vec3(0.012, 0.020, 0.032), vec3(0.055, 0.085, 0.115), smoothstep(0.35, 0.75, n));
	cielo += vec3(0.55, 0.68, 0.95) * lampo * smoothstep(0.25, 0.8, n) * 1.6;
	// pioggia di traverso
	float pio = rum(vec2(vic.x * 6.0 + vic.y * 1.1, vic.y * 0.35 + TIME * 1.9));
	cielo += vec3(0.05, 0.07, 0.09) * smoothstep(0.70, 0.82, pio) * (0.4 + lampo);
	// il pelo dell'onda: visto di taglio, con la cresta di schiuma
	float onda = (rum(vec2(f.x * 0.35 + TIME * 0.05, 0.2)) - 0.5) * 0.16 + sin(f.x * 4.0 + TIME * 1.7) * 0.012;
	float pelo = livello * raggio + tan(pendenza) * p.x * raggio + onda * (0.4 + 0.6 * smoothstep(1.4, 0.4, livello));
	float y = p.y * raggio - pelo;
	float dentro = 1.0 - smoothstep(-0.004, 0.004, y);
	float prof = clamp(-y / 0.6, 0.0, 1.0);
	vec3 acqua = mix(vec3(0.035, 0.155, 0.125), vec3(0.004, 0.028, 0.034), pow(prof, 0.6));
	// raggi e materia in sospensione
	acqua += vec3(0.02, 0.09, 0.07) * smoothstep(0.55, 0.85, rum(vec2(f.x * 0.9 + f.y * 0.35, TIME * 0.03))) * (1.0 - prof);
	acqua += vec3(0.10, 0.24, 0.22) * lampo * (1.0 - prof * 0.7);
	// bolle: tre strati che salgono
	float bol = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 q = (p * raggio + obl * (0.06 + fi * 0.12)) * (26.0 - fi * 6.0);
		q.y -= TIME * (2.6 - fi * 0.6);
		q.x += sin(q.y * 0.8 + fi * 2.0) * 0.25;
		vec2 ce = floor(q);
		vec2 fr = fract(q) - 0.5;
		float h = fract(sin(dot(ce, vec2(127.1, 311.7)) + fi * 17.0) * 43758.5453);
		float rb = 0.05 + 0.26 * h * h;
		float d = length(fr - (vec2(fract(h * 17.0), fract(h * 31.0)) - 0.5) * 0.4);
		bol += step(0.62, h) * (smoothstep(rb, rb * 0.72, d) * 0.25 + smoothstep(rb * 0.25, 0.0, abs(d - rb * 0.8)) * 0.8) / (1.0 + fi);
	}
	float agit = smoothstep(1.9, 0.7, livello) * smoothstep(0.35, 0.0, -y);
	acqua += vec3(0.20, 0.42, 0.38) * bol * (0.18 + 0.9 * agit);
	vec3 col = mix(cielo, acqua, dentro);
	float schiuma = smoothstep(0.030, 0.0, abs(y + 0.006)) * (0.45 + 0.55 * rum(vec2(f.x * 3.0 + TIME * 0.2, TIME * 0.3)));
	col += vec3(0.24, 0.36, 0.36) * schiuma * (0.5 + lampo);
	// il nastro: un tentacolo rosa contro il vetro, che scivola giù con l'onda
	if (nastro > 0.001) {
		float yy = p.y + 2.6 * (nastro - 0.5);
		float cx = 0.32 * sin(yy * 2.1 + 0.8) + 0.10 * sin(yy * 5.7);
		float lar = 0.115 * smoothstep(1.35, 0.0, abs(yy)) + 0.015;
		float dd = abs(p.x - cx);
		float bordo = lar * (1.0 + 0.35 * sin(yy * 34.0));
		float m = smoothstep(bordo, bordo * 0.72, dd);
		float vene = 0.6 + 0.4 * sin(dd / lar * 9.0 + rum(p * 0.7) * 6.0);
		col = mix(col, vec3(0.42, 0.030, 0.20) * vene + vec3(0.32, 0.05, 0.20) * smoothstep(lar, lar * 0.2, dd), m * 0.85);
	}
	// il vetro: gocce che colano, sale e sporco verso il bordo
	float sporco = smoothstep(0.70, 1.0, r + (rum(p * 0.6) - 0.5) * 0.35);
	col = mix(col, vec3(0.020, 0.028, 0.026), sporco * 0.72);
	float riga = smoothstep(0.66, 0.80, rum(vec2(p.x * 1.6, p.y * 0.10 + TIME * 0.015)));
	col *= 1.0 + riga * 0.6 * (1.0 - dentro * 0.6);
	ALBEDO = vec3(0.01);
	EMISSION = col * luce;
	ROUGHNESS = 0.06 + sporco * 0.5;
	SPECULAR = 0.6;
}
