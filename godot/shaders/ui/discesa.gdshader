// Il caricamento di una partita nuova: si affonda lungo la fiancata della nave. La profondità è l'avanzamento vero. Un solo
// rettangolo, nessuna scena 3D: intanto la scheda prepara la sala. In fondo c'è un vetro, e dietro il vetro lei (il video).
// La muove scripts/ui/menu/discesa.gd.
shader_type canvas_item;
render_mode unshaded;

uniform float fondo = 0.0;            // 0 il pelo dell'acqua, 1 il vetro
uniform float tempo = 0.0;
uniform float asp = 1.7778;
uniform sampler2D lei : filter_linear, repeat_disable;
uniform float c_e = 0.0;              // c'è il video
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 di_lei : source_color = vec3(1.0, 0.30, 0.66);

const float CORSA = 7.2;              // quante altezze di schermo si scende
const float PASSO = 0.62;             // da un oblò all'altro

float h1(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// la neve del mare: puntini che salgono mentre scendi, a tre distanze
float neve(vec2 p, float cella, float seme) {
	vec2 g = p / cella;
	vec2 i = floor(g);
	float a = h2(i + seme);
	vec2 c = vec2(h2(i + seme + 7.0), h2(i + seme + 13.0)) * 0.7 + 0.15;
	c += 0.10 * vec2(sin(tempo * 0.5 + a * 40.0), cos(tempo * 0.4 + a * 30.0));
	float d = length(fract(g) - c);
	return smoothstep(0.035 + 0.045 * a, 0.0, d) * step(0.55, a) * (0.35 + 0.65 * a);
}

void fragment() {
	vec2 uv = vec2((SCREEN_UV.x - 0.5) * asp, SCREEN_UV.y - 0.5);      // y in giù, alto 1
	float quota = fondo * CORSA;
	float dondola = 0.012 * sin(tempo * 0.55) + 0.006 * sin(tempo * 1.13);
	uv.x += dondola;
	float y = uv.y + quota;                                           // dove siamo nel mare
	float luce = exp(-y * 0.42);                                      // la luna, che non arriva in fondo

	// il mare
	vec3 c = mix(vec3(0.004, 0.012, 0.018), vec3(0.030, 0.105, 0.120), luce);
	// i raggi: larghi, storti, solo in alto
	float r = texture(rumore, vec2(uv.x * 0.34 - y * 0.155 + tempo * 0.006, tempo * 0.010)).r;
	r = 0.5 * r + 0.5 * texture(rumore, vec2(uv.x * 0.75 - y * 0.34 - tempo * 0.008, 0.37 + tempo * 0.012)).r;
	r = smoothstep(0.38, 0.72, r) * exp(-max(y, 0.0) * 0.75);
	c += vec3(0.11, 0.24, 0.24) * r * 0.75;
	// il pelo, visto da sotto, quando si comincia
	float pelo = y + 0.30 + 0.025 * sin(uv.x * 5.0 + tempo * 0.9) + 0.012 * sin(uv.x * 13.0 - tempo * 1.4);
	c += vec3(0.42, 0.60, 0.58) * exp(-abs(pelo) * 26.0) * 0.55;
	c = mix(c, vec3(0.010, 0.014, 0.022), smoothstep(0.01, -0.03, pelo));

	// lei, lontano: una luce rosa grande che attraversa piano, dietro a tutto
	float passa = smoothstep(0.34, 0.66, fondo);
	vec2 dl = uv - vec2(mix(1.25, 0.10, passa) , 0.18 - 0.30 * passa + 0.05 * sin(tempo * 0.4));
	float acc = smoothstep(0.32, 0.42, fondo) * (1.0 - smoothstep(0.62, 0.74, fondo));
	float vel = texture(rumore, uv * 0.35 + vec2(tempo * 0.010, 0.0)).r;
	c += (di_lei * exp(-dot(dl, dl) * 9.0) * (0.30 + 0.34 * vel) + vec3(1.0, 0.62, 0.80) * exp(-dot(dl, dl) * 160.0) * 0.35) * acc * (0.9 + 0.1 * sin(tempo * 1.7));

	// la neve lontana (non nel cielo)
	float bagnato = smoothstep(-0.02, 0.03, pelo);
	c += bagnato * vec3(0.30, 0.42, 0.42) * neve(uv + vec2(0.0, quota * 0.55), 0.075, 1.0) * 0.22;

	// la fiancata, a sinistra: una parete che si allontana verso il fondo
	float orlo = -0.10 - 0.16 * smoothstep(0.0, CORSA, y) + 0.004 * sin(y * 3.0);
	float px = fwidth(uv.x) * 1.5;
	float nave = smoothstep(orlo + px, orlo - px, uv.x);
	float prof = (orlo - uv.x);                                       // quanto si è dentro la lamiera
	if (nave > 0.0) {
		vec2 m = vec2(prof * 1.25, y);
		float sporco = texture(rumore, m * vec2(0.55, 0.38)).r;
		float cola = texture(rumore, vec2(m.x * 2.6, m.y * 0.16)).r;
		vec3 ferro = mix(vec3(0.030, 0.040, 0.044), vec3(0.060, 0.072, 0.070), sporco);
		ferro = mix(ferro, vec3(0.075, 0.036, 0.022), smoothstep(0.55, 0.85, cola) * 0.6);
		// le lamiere: un giunto ogni tanto, coi suoi rivetti
		float gy = abs(fract(m.y / 0.93) - 0.5) * 0.93;
		float giunto = smoothstep(0.006, 0.0, abs(gy - 0.46));
		ferro *= 1.0 - 0.55 * giunto;
		vec2 rv = vec2(fract(m.x / 0.055) - 0.5, (gy - 0.435) / 0.055);
		ferro += vec3(0.035) * smoothstep(0.17, 0.05, length(rv)) * (0.6 + 0.8 * luce);
		// la luce radente della luna, sull'orlo
		ferro += vec3(0.07, 0.15, 0.15) * exp(-prof * 9.0) * luce;
		ferro *= 0.35 + 1.1 * luce + 0.25 * exp(-prof * 5.0);
		ferro += di_lei * acc * 0.05 * exp(-prof * 6.0);
		c = mix(c, ferro, nave);
	}
	// gli oblò: accesi in alto, sempre più radi; quando ci passi accanto se ne spegne uno
	for (int k = 0; k < 2; k++) {
		float colonna = 0.20 + 0.36 * float(k);
		float sfasa = float(k) * 0.31;
		float n = floor((y - sfasa) / PASSO);
		vec2 q = vec2(prof - colonna, (fract((y - sfasa) / PASSO) - 0.5) * PASSO);
		q.x *= 1.12;
		float d = length(q);
		float idx = n + float(k) * 50.0;
		float cy = (n + 0.5) * PASSO + sfasa;
		float si = step(0.10 + 0.10 * cy, h1(idx)) * step(0.0, cy);
		// (si spegne quando è a mezza altezza: prima trema)
		float via = smoothstep(0.02, -0.16, cy - quota) * step(0.55, h1(idx + 9.0));
		float trema = 1.0 - via * step(0.4, fract(tempo * 7.0 + h1(idx) * 5.0)) * step(via, 0.98);
		float acceso = si * (1.0 - step(0.98, via)) * trema * step(cy, CORSA - 1.6);
		vec3 caldo = mix(vec3(1.0, 0.70, 0.36), vec3(0.75, 0.88, 0.66), h1(idx + 4.0) * 0.6);
		float vetro = smoothstep(0.084, 0.078, d) * nave;
		// una cabina: il soffitto chiaro, la parete, la cuccetta in basso, una tenda da un lato
		vec2 w = q / 0.080;
		float parete = 0.52 - 0.30 * w.y;
		parete *= mix(1.0, 0.30, smoothstep(0.30, 0.36, w.y + 0.06 * sin(w.x * 3.0 + idx)));
		float lato = h1(idx + 2.0) < 0.5 ? -1.0 : 1.0;
		float tenda = smoothstep(0.28, 0.34, w.x * lato + 0.10 * w.y);
		parete = mix(parete, parete * (0.42 + 0.16 * sin(w.x * 26.0)), tenda * step(0.35, h1(idx + 5.0)));
		parete += 0.55 * smoothstep(0.16, 0.03, length(w - vec2(-0.30 * lato, -0.52)));
		// lo spessore della lamiera: in ombra dalla parte dell'occhio
		parete *= smoothstep(1.0, 0.72, length(w - vec2(-0.10, 0.06)));
		vec3 dentro = caldo * parete * acceso;
		// dietro uno, un omino di pastello: una testa tonda, che ti segue
		if (n == 3.0 && k == 0) {
			vec2 t = q - vec2(0.010 * sin(tempo * 0.8), 0.008);
			float spalle = length(vec2(t.x, max(t.y - 0.070, 0.0) + min(t.y - 0.070, 0.0) * 1.3)) - 0.044;
			float testa = min(length(t) - 0.027, spalle);
			dentro *= 1.0 - 0.94 * smoothstep(0.004, -0.002, testa);
		}
		// spento: il vetro riflette appena il mare
		c = mix(c, vec3(0.008, 0.016, 0.018) * (1.0 - w.y) + dentro, vetro);
		float ghiera = smoothstep(0.012, 0.006, abs(d - 0.090)) * nave;
		c = mix(c, vec3(0.10, 0.085, 0.055) * (0.5 + 1.3 * luce) + caldo * acceso * 0.22, ghiera);
		c += caldo * acceso * exp(-max(d - 0.085, 0.0) * 11.0) * 0.11 * (1.0 - vetro);
	}

	// la neve vicina, e qualche bolla
	c += vec3(0.45, 0.58, 0.56) * bagnato * neve(uv + vec2(0.0, quota), 0.16, 4.0) * (0.10 + 0.30 * luce);
	c += vec3(0.50, 0.62, 0.60) * bagnato * neve(uv + vec2(0.05, quota * 1.8), 0.42, 9.0) * 0.07;

	// il vetro in fondo: arriva da sotto e ti prende tutto
	float arriva = smoothstep(0.80, 1.0, fondo);
	float raggio = mix(0.16, 1.25, arriva * arriva);
	vec2 cv = vec2(mix(0.16, 0.0, arriva), (1.0 - smoothstep(0.78, 0.93, fondo)) * 1.1);
	vec2 v = uv - cv;
	float dv = length(v) - raggio;
	// (il suo chiarore arriva prima del vetro)
	c += di_lei * 0.16 * exp(-max(length((uv - vec2(0.16, 0.95)) * vec2(0.8, 1.0)) - 0.2, 0.0) * 3.2) * smoothstep(0.66, 0.80, fondo) * (1.0 - arriva);
	if (fondo > 0.76) {
		vec2 p = vec2(v.x / asp, v.y) / max(raggio * 2.0, 0.001) * 1.02;
		p = mix(p * 1.35, vec2(uv.x / asp, uv.y), arriva) + 0.5;
		vec3 g = mix(di_lei * 0.05, texture(lei, clamp(p, vec2(0.0), vec2(1.0))).rgb, c_e);
		g *= smoothstep(0.0, -0.10, dv);
		c = mix(c, g, smoothstep(0.003, -0.003, dv));
		float anello = smoothstep(0.034, 0.026, abs(dv - 0.030));
		float ang = atan(v.y, v.x);
		vec3 ottone = vec3(0.20, 0.155, 0.085) * (0.55 + 0.5 * sin(ang + 2.2)) + di_lei * 0.05;
		ottone *= 0.8 + 0.4 * texture(rumore, vec2(ang * 0.6, dv * 3.0)).r;
		c = mix(c, ottone, anello);
		c += di_lei * 0.10 * exp(-max(dv - 0.05, 0.0) * 5.0) * step(0.0, dv);
	}
	c *= 1.0 - 0.35 * dot(uv * vec2(0.62, 1.0), uv * vec2(0.62, 1.0)) * (1.0 - arriva);
	// (una grana d'un livello, contro le bande del buio)
	c += (h2(FRAGCOORD.xy + fract(tempo) * 91.0) - 0.5) / 255.0;
	COLOR = vec4(c, 1.0);
}
