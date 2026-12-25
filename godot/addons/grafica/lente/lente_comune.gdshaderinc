// LA LENTE: l'unico passaggio a schermo intero del gioco. La usano lente.gdshader (asciutta: nitidezza, bordi, dither) e
// lente_bagnata.gdshader (con BAGNATA: tutto il resto; ha i mipmap dello schermo, che costano: Lente la mette solo quando serve).
// I colori non si toccano qui: li fa la LUT viva nel tone mapping, a 16 bit. A parametri zero l'uscita è uguale all'ingresso.
#ifdef BAGNATA
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
#else
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
#endif
uniform float nitidezza : hint_range(0.0, 1.0) = 0.0;
uniform float bordi : hint_range(0.0, 1.0) = 0.0;
uniform float gamma = 1.0;          // solo coi «Color grading» vecchi: con quello vivo sta nella LUT
uniform float grana = 0.0;          // spenta di serie (scelta dell'autore)
uniform float aberrazione = 0.0;    // spenta di serie
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float ign(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

float caso(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

#ifdef BAGNATA
uniform sampler2D rumore : filter_linear, repeat_enable;
uniform vec3 torsione = vec3(0.0);              // gradi, metri di lato, metri in su: del fondo, a 20 m
uniform vec2 torsione_fuga = vec2(0.5, 0.5);
uniform float torsione_f = 0.832;               // 0,5 / tan(campo / 2)
uniform float lati : hint_range(0.0, 1.0) = 0.0;       // i lati perdono il fuoco
uniform float condensa : hint_range(0.0, 1.0) = 0.0;
uniform vec2 condensa_da = vec2(0.0, 1.0);
uniform vec3 condensa_luce = vec3(0.0);         // la luce che il fiato prende (rosa quando lei è vicina)
uniform float palpebre : hint_range(0.0, 1.0) = 0.0;   // 0 aperte, 1 chiuse
uniform sampler2D maschera : filter_linear, repeat_disable;
uniform float copri : hint_range(0.0, 1.0) = 0.0;
uniform vec4 copri_dove = vec4(0.0, 0.0, 1.0, 1.0);    // posto e misure sullo schermo (UV)
uniform sampler2D retina : filter_linear_mipmap, repeat_disable;
uniform float retina_eta = 99.0;
uniform float retina_forza : hint_range(0.0, 1.0) = 0.0;
uniform vec3 abbaglio_colore = vec3(1.0, 0.93, 0.8);
uniform vec3 abbaglio = vec3(0.5, 0.5, 0.0);    // dove (UV) e quanto
uniform float pelo : hint_range(0.0, 1.0) = 0.0;       // 0 niente acqua sull'occhio
uniform vec2 pelo_su = vec2(0.0, -1.0);         // dove sta «fuori dall'acqua» sullo schermo
uniform float pelo_quota = -1.0;                // -1 tutto fuori, 0 l'acqua taglia l'occhio a metà, 1 tutto sotto
uniform vec3 pelo_tinta = vec3(0.30, 0.42, 0.40);
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_seme = 0.0;

vec2 torci(vec2 uv, vec2 A) {
	// solo il fondo gira e si sposta: la distanza si ricava dal raggio (un corridoio largo 2,6 m), sotto i 4 m niente
	vec2 v = (uv - torsione_fuga) * A;
	float d = min(torsione_f * 1.3 / max(length(v), 1e-4), 20.0);
	float w = pow(clamp((d - 4.0) / 16.0, 0.0, 1.0), 1.4);
	vec2 u = v - vec2(torsione.y, -torsione.z) * w * torsione_f / max(d, 0.1);
	float a = -radians(torsione.x) * w;
	return torsione_fuga + vec2(cos(a) * u.x - sin(a) * u.y, sin(a) * u.x + cos(a) * u.y) / A;
}
#endif

vec3 lente(vec2 uv0, vec2 px, vec2 frag) {
	vec2 A = vec2(px.y / px.x, 1.0);
	vec2 uv = uv0;
	float nudo = 1.0;                 // dove l'immagine è pulita (la nitidezza vale solo lì)
#ifdef BAGNATA
	float sotto = 0.0;
	float menisco = 0.0;
	float riga = 0.0;
	if (torsione != vec3(0.0)) {
		uv = torci(uv, A);
	}
	if (pelo > 0.0) {
		vec2 p = (uv0 - 0.5) * 2.0 * A;
		vec2 lungo = vec2(-pelo_su.y, pelo_su.x);
		float s = dot(p, lungo);
		float onda = 0.045 * sin(s * 2.1 + TIME * 1.7) + 0.02 * sin(s * 5.3 - TIME * 2.6) + 0.05 * (texture(rumore, vec2(s * 0.12, TIME * 0.05)).r - 0.5);
		// (quota ±1 deve svuotare o coprire tutto lo schermo, qualunque sia il verso)
		float mezzo = dot(abs(pelo_su), A) + 0.12;
		float d = dot(p, pelo_su) - pelo_quota * mezzo - onda;       // > 0 fuori
		sotto = smoothstep(0.012, -0.012, d) * pelo;
		menisco = exp(-abs(d) * 22.0) * pelo;
		riga = smoothstep(0.016, 0.0, abs(d - 0.008)) * (0.35 + 0.9 * texture(rumore, vec2(s * 0.35, TIME * 0.08)).r) * pelo;
		uv -= pelo_su / A * (menisco * 0.05 * sign(d));
		uv += vec2(sin(uv0.y * 21.0 + TIME * 1.6), cos(uv0.x * 17.0 - TIME * 1.3)) * 0.0045 * sotto;
	}
	float split = 0.0;
	if (glitch > 0.0) {
		float righe = mix(10.0, 48.0, caso(vec2(glitch_seme, 1.7)));
		float banda = floor(uv0.y * righe);
		uv.x += (caso(vec2(banda, glitch_seme)) - 0.5) * 0.3 * glitch * step(1.0 - glitch * 0.7, caso(vec2(banda, glitch_seme + 3.1)));
		vec2 blocco = floor(uv0 * vec2(14.0, 8.0));
		if (caso(blocco + glitch_seme * 1.3) < glitch * glitch * 0.18) {
			uv += (vec2(caso(blocco + glitch_seme + 1.0), caso(blocco + glitch_seme + 2.0)) - 0.5) * 0.18;
		}
		split = 0.028 * glitch * (0.5 + caso(vec2(glitch_seme, 5.0)));
	}
	uv = clamp(uv, px * 0.5, 1.0 - px * 0.5);
	float raggio = length((uv0 - 0.5) * A);
	// i lati: oltre il 60% del raggio il fuoco si perde appena, al posto del bordo nero
	float fuori = lati * smoothstep(0.42, 0.95, raggio);
	float nebbia = 0.0;
	if (condensa > 0.0) {
		float nz = texture(rumore, uv0 * A * 1.6).r * 0.6 + texture(rumore, uv0 * A * 5.3).r * 0.4;
		nebbia = smoothstep(1.25 - condensa * 0.75, 1.85 - condensa * 0.75, dot((uv0 - 0.5) * 2.0, condensa_da) + nz * 0.9) * smoothstep(0.0, 0.15, condensa);
	}
	nudo = (1.0 - nebbia) * (1.0 - sotto) * (1.0 - fuori);
	vec3 c = textureLod(schermo, uv, 0.0).rgb;
	if (split > 0.0) {
		c.r = textureLod(schermo, uv + vec2(split, 0.0), 0.0).r;
		c.b = textureLod(schermo, uv - vec2(split, split * 0.4), 0.0).b;
	}
#else
	vec3 c = textureLod(schermo, uv, 0.0).rgb;
#endif
	if (aberrazione > 0.0) {
		vec2 dd = uv0 - 0.5;
		vec2 o = dd * dot(dd, dd) * 0.0056 * aberrazione;
		c.r = textureLod(schermo, uv + o, 0.0).r;
		c.b = textureLod(schermo, uv - o, 0.0).b;
	}
	if (nitidezza > 0.0 && nudo > 0.01) {
		vec3 n = textureLod(schermo, uv - vec2(0.0, px.y), 0.0).rgb;
		vec3 s = textureLod(schermo, uv + vec2(0.0, px.y), 0.0).rgb;
		vec3 e = textureLod(schermo, uv + vec2(px.x, 0.0), 0.0).rgb;
		vec3 o = textureLod(schermo, uv - vec2(px.x, 0.0), 0.0).rgb;
		float gmin = min(c.g, min(min(n.g, s.g), min(e.g, o.g)));
		float gmax = max(c.g, max(max(n.g, s.g), max(e.g, o.g)));
		float w = -sqrt(clamp(min(gmin, 1.0 - gmax) / max(gmax, 0.004), 0.0, 1.0)) * 0.2 * nitidezza;
		c = mix(c, clamp((c + (n + s + e + o) * w) / (1.0 + 4.0 * w), 0.0, 1.0), nudo);
	}
#ifdef BAGNATA
	if (fuori > 0.0) {
		c = mix(c, textureLod(schermo, uv, 1.0 + 1.8 * fuori).rgb, min(fuori * 1.6, 1.0));
	}
	if (nebbia > 0.0) {
		vec3 m = textureLod(schermo, uv, 3.0 + nebbia * 2.0).rgb;
		c = mix(c, m * 0.85 + vec3(dot(m, vec3(0.3, 0.6, 0.1))) * 0.10 + 0.006 + condensa_luce * 0.10, nebbia);
	}
	if (sotto > 0.0) {
		vec3 m = textureLod(schermo, uv, 3.8).rgb;
		c = mix(c, m * (pelo_tinta * 1.9) + pelo_tinta * 0.035, sotto * 0.92);
	}
	if (menisco > 0.0) {
		vec3 m = textureLod(schermo, uv + pelo_su / A * 0.10, 5.0).rgb;   // una lama chiara che raccoglie le luci della stanza
		c += riga * (m * 1.7 + 0.015);
		c *= 1.0 - 0.35 * menisco * (1.0 - riga);
	}
	if (copri > 0.0) {
		vec2 q = (uv0 - copri_dove.xy) / copri_dove.zw;
		vec4 m = texture(maschera, clamp(q, 0.0, 1.0)) * copri;
		vec3 dietro = textureLod(schermo, uv, 4.5).rgb;                   // la garza lascia passare la luce, non le forme
		c = mix(c, m.rgb + dietro * 0.35, m.a);
	}
	if (retina_forza > 0.0) {
		float sf = 1.0 + retina_eta * 0.7;
		vec2 r = vec2(1.0 / 320.0, 1.0 / 180.0) * sf;
		float v = dot(textureLod(retina, uv0, 1.2).rgb, LUMA);
		v += dot(textureLod(retina, uv0 + r * vec2(1.0, 0.7), 1.2).rgb, LUMA) + dot(textureLod(retina, uv0 - r * vec2(1.0, 0.7), 1.2).rgb, LUMA);
		v += dot(textureLod(retina, uv0 + r * vec2(-0.7, 1.0), 1.2).rgb, LUMA) + dot(textureLod(retina, uv0 - r * vec2(-0.7, 1.0), 1.2).rgb, LUMA);
		float retina_media = max(dot(textureLod(retina, vec2(0.5), 8.0).rgb, LUMA), 0.01);   // la luce media di quel fotogramma
		float segno = smoothstep(retina_media * 0.75, retina_media * 2.6, v / 5.0);
		float pos = exp(-retina_eta / 0.55);
		float neg = smoothstep(0.35, 1.0, retina_eta) * exp(-max(retina_eta - 1.0, 0.0) / 0.9);
		c += (vec3(0.62, 0.66, 0.50) * pos * 0.34 + vec3(0.16, 0.30, 0.22) * neg * 0.30) * segno * retina_forza * (1.0 - dot(c, LUMA));
		c *= 1.0 - 0.35 * neg * segno * retina_forza;
	}
	if (abbaglio.z > 0.0) {
		float d = length((uv0 - abbaglio.xy) * A);
		float velo = (0.75 * exp(-d * 5.5) + 0.30 * exp(-d * 1.6)) * abbaglio.z;
		c = 1.0 - (1.0 - c) * (1.0 - clamp(abbaglio_colore * velo, 0.0, 1.0));
	}
	if (glitch > 0.0) {
		c *= mix(1.0, 0.8 + 0.2 * sin(uv0.y * 1100.0), glitch);
		c = mix(c, vec3(caso(floor(frag * 0.5) + glitch_seme * 17.0)), glitch * glitch * 0.16);
		c = mix(c, c * vec3(1.35, 0.55, 0.6), glitch * 0.35);
	}
	if (palpebre > 0.0) {
		// due orli curvi e fuori fuoco: quella sopra scende di più, come le tue
		float x = (uv0.x - 0.5) * 2.0;
		float su = mix(-0.35, 0.60, palpebre) - 0.16 * x * x * (1.0 - palpebre);
		float giu = mix(1.35, 0.60, palpebre) + 0.10 * x * x * (1.0 - palpebre);
		float morbido = mix(0.22, 0.05, palpebre);
		float aperto = smoothstep(su, su + morbido, uv0.y) * (1.0 - smoothstep(giu - morbido, giu, uv0.y));
		aperto *= 1.0 - smoothstep(0.93, 1.0, palpebre);
		c = mix(vec3(0.010, 0.004, 0.003), c, aperto);
	}
#endif
	// i bordi: uno solo per tutto il gioco. Il dither corregge solo quello che i bordi toccano: dove non fanno niente l'immagine non cambia.
	float bordo = smoothstep(0.45, 1.05, length((uv0 - 0.5) * A)) * bordi;
	c *= 1.0 - bordo;
	if (gamma != 1.0) {
		c = pow(max(c, vec3(0.0)), vec3(1.0 / gamma));
	}
	if (grana > 0.0) {
		vec2 cella = floor(frag / 1.5);
		float n = caso(cella + fract(TIME * 7.13) * 917.0) + caso(cella * 1.7 + fract(TIME * 3.7) * 311.0) - 1.0;
		c += n * 0.045 * grana * mix(1.0, 0.45, clamp(dot(c, LUMA), 0.0, 1.0));
	}
	return max(c + (ign(frag) - 0.5) * 0.98 / 255.0, vec3(0.0));
}
