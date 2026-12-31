shader_type spatial;
// Le piastrelle del lava-piedi e dei tornelli: il colore e la luce sono quelli di piastrelle.gdshader, da cui è fatto; dentro la zona
// la superficie è di ceramica vera e bagnata. Fuori dalla zona è lo stesso shader (la mesh è una sola con le docce).
// - lo smalto è liscio, e ogni piastrella è posata a mano, un filo storta e bombata: riflette per conto suo;
// - la malta è porosa, più sporca in basso, e il calcare opaco segue i rivoli che si sono asciugati;
// - qualche rivolo scende dal soffitto, e un velo d'acqua continuo va verso la vasca: riempie le fughe e luccica; a terra l'acqua si ferma
//   nelle fughe.
// Tre letture di texture in più sui muri, che però non fanno più quelle dei pavimenti: nel conto sono una di meno.
// Per il resto, contro la ripetizione:
// - ogni piastrella ha tinta, ruvidità e sporco suoi (hash della cella della griglia);
// - macro-variazione e chiazze bagnate in spazio mondo (sul pavimento: quasi a specchio);
// - fughe in rilievo con il parallasse della mappa d'altezza.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D altezza_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
// piastrelle per ripetizione della texture (0 = niente variazione per piastrella)
uniform float piastrelle_per_lato = 8.0;
uniform float variazione_piastrelle : hint_range(0.0, 0.5) = 0.12;
uniform float profondita_fughe : hint_range(0.0, 0.05) = 0.012;
uniform float bagnato : hint_range(0.0, 1.0) = 0.45;
uniform float sporco : hint_range(0.0, 1.0) = 0.4;
// quanto contano le chiazze bagnate fatte col rumore: 1 come sempre; 0 solo le pozze della maschera, col resto umido
// in modo uniforme (negli ambienti tecnici il rumore faceva macchie a leopardo)
uniform float chiazze_rumore : hint_range(0.0, 1.0) = 1.0;
// Pozze d'acqua: maschera vista dall'alto in spazio mondo (1 = acqua), disegnata a runtime
// da LookInterni con le forme delle pozze; rettangolo = (x min, z min, larghezza x, larghezza z).
uniform sampler2D maschera_pozze : hint_default_black, filter_linear, repeat_disable;
uniform vec4 rettangolo_pozze = vec4(0.0, 0.0, 0.0, 0.0);

// il lava-piedi nel mondo: x e z minime, x e z massime (tutto zero: da nessuna parte), e la quota del suo pavimento
uniform vec4 zona = vec4(0.0);
uniform float quota = 0.0;
// la vasca: x e z minime, x e z massime (attorno, a terra, è più bagnato: chi esce gocciola)
uniform vec4 vasca = vec4(0.0);
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
// piastrelle per ripetizione (per lungo, per alto), e quanto è sfalsata una fila dall'altra
uniform vec2 griglia = vec2(10.0);
uniform float sfalsa = 0.0;
uniform float storte : hint_range(0.0, 3.0) = 1.0;
uniform float calcare : hint_range(0.0, 2.0) = 1.0;
uniform float velo_acqua : hint_range(0.0, 2.0) = 1.0;
// quanto resta della ruvidità della texture fra una fuga e l'altra (1: com'era), e quanti rivoli scendono dal soffitto
uniform float smalto : hint_range(0.0, 1.0) = 0.45;
uniform float rivoli : hint_range(0.0, 2.0) = 1.0;

varying vec3 pos_mondo;
varying vec3 norm_mondo;

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	norm_mondo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rum3(vec3 p) {
	return 0.5 * (texture(rumore, p.xz + p.y * 0.37).r + texture(rumore, p.zy * 1.13 + p.x * 0.29).r);
}

void fragment() {
	// parallasse semplice: le fughe affondano
	vec3 v = normalize(vec3(dot(VIEW, TANGENT), dot(VIEW, -BINORMAL), dot(VIEW, NORMAL)));
	float h = texture(altezza_tex, UV).r;
	// pozza d'acqua sotto questo punto (0 se non c'è la maschera): l'acqua riempie le fughe
	float pozza = 0.0;
	if (rettangolo_pozze.z > 0.0) {
		vec2 muv = (pos_mondo.xz - rettangolo_pozze.xy) / rettangolo_pozze.zw;
		pozza = texture(maschera_pozze, muv).r * smoothstep(0.7, 0.95, norm_mondo.y);
	}
	vec2 uv = UV - v.xy / max(v.z, 0.25) * (1.0 - h) * profondita_fughe * (1.0 - pozza);
	vec3 alb = texture(albedo_tex, uv).rgb * tinta;
	float rgh = texture(rough_tex, uv).g;
	vec3 p = pos_mondo;
	// variazione per piastrella
	if (piastrelle_per_lato > 0.0) {
		vec2 cella = floor(uv * piastrelle_per_lato);
		float a = hash(cella);
		float b = hash(cella + 17.3);
		alb *= mix(1.0 - variazione_piastrelle, 1.0 + variazione_piastrelle * 0.6, a);
		alb = mix(alb, alb * vec3(0.92, 0.95, 0.9), step(0.82, b) * 0.6);
		rgh += (b - 0.5) * 0.15;
	}
	// macro-variazione e sporco in spazio mondo
	float macro = rum3(p * 0.09 + 2.0);
	alb *= mix(0.78, 1.08, macro);
	float s = smoothstep(0.45, 0.8, rum3(p * 0.35 + 9.0)) * sporco;
	alb = mix(alb, alb * vec3(0.5, 0.47, 0.4), s);
	// chiazze bagnate (solo sulle superfici orizzontali): più scure e a specchio
	float orizz = smoothstep(0.7, 0.95, norm_mondo.y);
	float w = 0.0;
	float umido = 0.0;
	bool qui = p.x > zona.x && p.z > zona.y && p.x < zona.z && p.z < zona.w;
	if (orizz > 0.0) {
		float r = rum3(p * 0.22 + 4.0) + (bagnato - 0.5) * 0.4;
		if (qui) {
			// il giro bagnato attorno alla vasca, fino ai tornelli
			vec2 fuori = max(max(vasca.xy - p.xz, p.xz - vasca.zw), 0.0);
			r += 0.10 * smoothstep(1.5, 0.1, length(fuori));
		}
		w = smoothstep(0.52, 0.6, r) * orizz * chiazze_rumore;
		umido = mix(bagnato * 0.6 * orizz, smoothstep(0.42, 0.6, r) * orizz, chiazze_rumore);
	}
	// pozze: l'acqua riempie le fughe (normali piatte), scurisce un poco e riflette (SSR)
	if (pozza > 0.0) {
		w = max(w, pozza);
		umido = max(umido, smoothstep(0.0, 0.4, pozza));
		alb *= 1.0 - pozza * 0.12;
	}
	vec3 nm = texture(normal_tex, uv).rgb;
	if (qui) {
		float fuga = 1.0 - smoothstep(0.30, 0.62, h);
		vec2 g = uv * griglia;
		g.x += sfalsa * mod(floor(g.y), 2.0);
		vec2 cella = floor(g);
		float a = hash(cella + 3.1);
		float b = hash(cella + 8.7);
		float c = hash(cella + 21.0);
		vec2 storta = (vec2(a, b) - 0.5) * 0.020 + (fract(g) - 0.5) * 0.014;
		if (norm_mondo.y < 0.5) {
			float lungo = abs(norm_mondo.x) > 0.5 ? p.z : p.x;
			float alto = p.y - quota;
			float righe = texture(colature, vec2(lungo * 0.43, clamp((2.6 - alto) * 0.34, 0.02, 0.98))).r;
			// il velo: pochi rivoli in alto, sempre più larghi, continuo vicino alla vasca
			float giu = smoothstep(2.3, 0.0, alto);
			float rivolo = smoothstep(0.80 - giu * 0.10, 0.92 - giu * 0.12, righe) * smoothstep(0.02, 0.35, giu) * velo_acqua;
			// (letta quasi per il lungo: righe sottili e continue, dal soffitto alla fascia verde)
			float alti = texture(colature, vec2(lungo * 0.86 + 0.31, 0.33 + alto * 0.045)).r;
			rivolo = clamp(max(rivolo, smoothstep(0.83, 0.90, alti) * smoothstep(0.0, 0.3, 2.55 - alto) * rivoli), 0.0, 1.0);
			// il calcare: dove i rivoli si sono asciugati, e una riga poco sopra l'acqua
			float secco = smoothstep(0.45, 0.72, righe) * (1.0 - rivolo) * (0.35 + 0.65 * giu);
			secco = max(secco, smoothstep(0.10, 0.02, abs(alto - 0.09 - 0.03 * righe)) * 0.8) * calcare * (1.0 - fuga * 0.5);
			// (la tinta resta quella della piastrella: il calcare la vela, non la ingrigisce)
			alb = mix(alb, alb * 0.88 + vec3(dot(alb, vec3(0.30, 0.59, 0.11))) * 0.26 + 0.004, secco * 0.55);
			rgh = mix(rgh, rgh * smalto + c * 0.07, 1.0 - fuga);
			rgh = mix(rgh, 0.62, secco * 0.62);
			// la malta: porosa, verso il basso più sporca
			alb *= 1.0 - fuga * (0.14 + 0.16 * giu);
			rgh = mix(rgh, 0.93, fuga * 0.85);
			// dove scorre l'acqua la ceramica è uno specchio che trema, e le fughe si riempiono
			float onda = texture(rumore, vec2(lungo * 2.6, p.y * 0.55 + TIME * 0.045)).r - 0.5;
			nm = mix(nm, vec3(0.5, 0.5, 1.0), rivolo * 0.6);
			nm.xy += storta * storte * (1.0 - fuga) + vec2(onda * 0.10, onda * 0.03) * rivolo;
			rgh = mix(rgh, 0.055, rivolo * 0.9);
			alb *= 1.0 - rivolo * 0.10;
		} else {
			// a terra: l'acqua si ferma nelle fughe e nelle piastrelle più basse
			w = max(w, fuga * umido * 0.8);
			umido = clamp(umido + (c - 0.5) * 0.16 * step(0.05, umido), 0.0, 1.0);
			alb *= 1.0 - fuga * (1.0 - umido) * 0.18;
			rgh = mix(rgh + (c - 0.5) * 0.10, 0.9, fuga * (1.0 - umido) * 0.7);
			nm.xy += storta * storte * 0.6 * (1.0 - fuga) * (1.0 - w);
		}
	}
	alb *= 1.0 - umido * 0.3;
	rgh = mix(rgh, 0.25, umido);
	rgh = mix(rgh, 0.05, w);
	ALBEDO = alb;
	ROUGHNESS = clamp(rgh, 0.02, 1.0);
	SPECULAR = 0.5;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), w * 0.95);
}
