// LA PELLE DELLA NAVE: il file comune di muri, pavimenti, mattonelle e oggetti. Padrone: squadra materiali.
// Chi vuole una cosa nuova chiede un parametro qui, non fa uno shader suo. Guida: addons/superfici/LEGGIMI.md
//
//   Sup s = sup_nuova(...);  sup_strato / sup_pannelli / sup_mazzo ...  sup_mare / sup_marea / sup_mani / sup_lei_cresce
//   bagna(alb, rgh, quanto, poroso) si puo' usare da sola in qualunque shader.
//
// Calmo da lontano, vivo da vicino: la storia sta nel riflesso e nel rilievo, non nel colore.
#ifndef SUPERFICIE_INC
#define SUPERFICIE_INC
#include "res://addons/superfici/superficie_nave.gdshaderinc"

// 0 basso, 1 medio, 2 alto, 3 ultra (Superfici.qualita)
global uniform int sup_qualita;

group_uniforms biblioteca;
/** rgb colore neutro (media 0,214 lineare), a altezza */
uniform sampler2DArray bib_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
/** rg normale, b ruvidita', a cavita' */
uniform sampler2DArray bib_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
/** r profilo, g alone, b grani */
uniform sampler2D fili : hint_default_black, filter_linear_mipmap, repeat_enable;

group_uniforms ricetta;
uniform int strato = 0;
/** il colore medio che si vede davvero (e che si cuoce nella luce) */
uniform vec3 tinta : source_color = vec3(0.6, 0.57, 0.48);
/** lato della texture in metri */
uniform float metri = 1.0;
/** sposta la ruvidita' */
uniform float lucido = 0.0;
uniform float forza_rilievo = 1.0;
uniform float metallo = 0.0;
/** 0 dal mondo (muri), 1 dal modello (porte, cose che si muovono), 2 dalle UV in metri (tubi, curve) */
uniform int proiezione = 0;
/** solo con le UV: metri per ripetizione delle UV del modello */
uniform float uv_metri = 1.0;
/** moltiplica per il colore dei vertici (lo sporco cotto nei modelli della sala) */
uniform bool usa_vertici = false;

group_uniforms degrado;
/** larghezza dello spigolo consumato (m): serve la mesh passata da Superfici.con_bordi() o Superfici.scatola() */
uniform float usura = 0.006;
/** cosa c'e' sotto quando la vernice si stacca */
uniform int strato_sotto = 2;
uniform vec3 tinta_sotto : source_color = vec3(0.36, 0.31, 0.27);
uniform int strato_ferro = 1;
uniform vec3 tinta_ferro : source_color = vec3(0.30, 0.17, 0.10);
uniform float forza_ferro = 1.0;
/** ruggine a chiazze larghe anche dove la memoria non dice niente (lamiere e pavimenti delle macchine) */
uniform float ferro_sparso : hint_range(0.0, 1.0) = 0.0;
uniform float forza_acqua = 1.0;
uniform float forza_mani = 1.0;
uniform float forza_polvere = 1.0;
/** quanto beve quando si bagna: 0 smalto, 1 cemento, carta */
uniform float poroso = 0.35;

group_uniforms memoria;
/** volume della zona: r acqua, g ferro, b mani dei bambini, a tempo d'arrivo di lei */
uniform sampler3D memoria : hint_default_black, filter_linear, repeat_disable;
/** dal mondo al volume (0..1): le zone possono essere girate */
uniform mat4 mem_da_mondo = mat4(1.0);
/** la riga del mare: quattro quote nel mondo (m), la prima e' quella viva, le altre righe vecchie; -1000 = niente */
uniform vec4 marea = vec4(-1000.0);
/** salita della riga (m per m) lungo x e z: la nave era storta quando si allago' */
uniform vec2 marea_pende = vec2(0.0);
uniform float marea_forza : hint_range(0.0, 1.0) = 1.0;
/** lei: 0..1, quanto e' arrivata in questa zona (Superfici.presenza) */
uniform float presenza : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

/** le quote dei pavimenti sotto questa mesh (m, mondo): l'altezza si misura dal piano piu' alto sotto il punto.
 *  Meno di quattro: si ripete l'ultima. */
instance uniform vec4 piani : instance_index(0) = vec4(0.0);

struct Sup {
	vec3 p;        // mondo
	vec3 ng;       // normale geometrica, mondo
	vec2 uv;       // metri, v in giu'
	vec2 dx;       // derivate di uv
	vec2 dy;
	float px;      // metri per pixel
	float dist;    // metri dalla camera
	float vert;    // 1 parete, 0 pavimento o soffitto
	float alt;     // metri dal pavimento
	vec4 mem;      // acqua, ferro, mani, arrivo di lei
	float n1;      // rumore largo (1,6 m)
	float n2;      // rumore fine (35 cm)
	float macro;   // rumore larghissimo (9 m)
	float dv;      // metri dallo spigolo vivo
	float dc;      // metri dall'angolo rientrante
	vec3 smusso;   // piega della normale sullo spigolo, mondo
	vec3 alb;
	float rgh;
	float met;
	float cav;
	float h;       // altezza dello strato 0..1
	vec2 n;        // normale nel piano (x verso u, y in su)
	vec3 emi;
	float bagnato; // 0..1, quello che c'e' alla fine
	float solco;   // 1 nei giunti
};

float sup_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// Il livello di mip di un rumore, da quanto si sposta il punto fra un pixel e l'altro: serve anche dentro un if, dove le derivate non valgono.
// Di taglio l'impronta di un pixel e' stretta e lunga: si prende il livello a meta' fra i due lati (al piu' due sotto quello lungo), se no le
// macchie lontane si sfocano. E mezzo livello piu' nitido, come col filtro anisotropo di prima.
float sup_mip(int lato, vec2 dx, vec2 dy) {
	return max(0.5 * log2(abs(dx.x * dy.y - dx.y * dy.x) + 1e-12), log2(max(length(dx), length(dy)) + 1e-6) - 2.0) + log2(float(lato)) - 0.5;
}

// L'altezza dal pavimento giusto (nave a piu' piani).
float sup_altezza(float y) {
	vec4 d = vec4(y) - piani + 0.02;
	vec4 su = mix(vec4(1e6), d, step(vec4(0.0), d));
	float h = min(min(su.x, su.y), min(su.z, su.w));
	return h < 1e5 ? h - 0.02 : max(max(d.x, d.y), max(d.z, d.w)) - 0.02;
}

// Un materiale bagnato: piu' scuro se beve, piu' lucido sempre. Si puo' usare da sola in qualunque shader.
// quanto 0 asciutto, 0,5 umido, 1 velo d'acqua. Restituisce per quanto moltiplicare il rilievo (l'acqua lo riempie).
float bagna(inout vec3 alb, inout float rgh, float quanto, float beve) {
	float q = clamp(quanto, 0.0, 1.0);
	float umido = smoothstep(0.0, 0.55, q);
	// scurisce e satura, come fa davvero l'acqua dentro la materia
	vec3 scuro = pow(max(alb, vec3(1e-4)), vec3(1.0 + 0.45 * beve)) * mix(0.92, 0.72, beve);
	alb = mix(alb, scuro, umido);
	rgh = mix(rgh, mix(0.16, 0.38, beve), umido * 0.9);
	rgh = mix(rgh, 0.08, smoothstep(0.6, 1.0, q));
	return 1.0 - 0.85 * smoothstep(0.45, 1.0, q);
}

// Gli assi del piano nel mondo, dalla normale dominante.
void sup_assi(vec3 n, out vec3 T, out vec3 B) {
	vec3 a = abs(n);
	if (a.y > max(a.x, a.z)) {
		T = vec3(1.0, 0.0, 0.0);
		B = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		T = vec3(0.0, 0.0, 1.0);
		B = vec3(0.0, 1.0, 0.0);
	} else {
		T = vec3(1.0, 0.0, 0.0);
		B = vec3(0.0, 1.0, 0.0);
	}
}

// I rumori per chi parte da sup_spoglia: si possono chiedere anche dentro un if, solo dove servono.
void sup_rumori(inout Sup s) {
	float l = sup_mip(textureSize(rumore, 0).x, s.dx, s.dy);
	s.n1 = textureLod(rumore, s.uv * 0.62 + 0.17, l - 0.690).r;
	s.n2 = textureLod(rumore, s.uv * 2.9 + 0.53, l + 1.536).r;
	s.macro = textureLod(rumore, s.uv * 0.11 + 0.4, l - 3.184).r;
}

// Senza rumori e senza bordi: per gli oggetti, che hanno le loro texture (superficie_oggetto).
Sup sup_spoglia(vec3 p, vec3 ng, vec2 uv, vec3 vista) {
	Sup s;
	s.p = p;
	s.ng = ng;
	s.uv = uv;
	s.dx = dFdx(uv);
	s.dy = dFdy(uv);
	s.px = max(length(s.dx), length(s.dy));
	s.dist = length(vista);
	s.vert = 1.0 - smoothstep(0.55, 0.75, abs(ng.y));
	s.alt = sup_altezza(p.y);
	s.mem = texture(memoria, (mem_da_mondo * vec4(p + ng * 0.03, 1.0)).xyz);
	s.n1 = 0.5;
	s.n2 = 0.5;
	s.macro = 0.5;
	s.dv = 9.0;
	s.dc = 9.0;
	s.smusso = vec3(0.0);
	s.alb = vec3(0.5);
	s.rgh = 0.5;
	s.met = 0.0;
	s.cav = 1.0;
	s.h = 0.5;
	s.n = vec2(0.0);
	s.emi = vec3(0.0);
	s.bagnato = 0.0;
	s.solco = 0.0;
	return s;
}

// p, ng nel mondo; uv in metri con v in giu'; bordi = CUSTOM0 (xyz distanze, w 1 se ci sono); vista = VERTEX; nv = NORMAL
Sup sup_nuova(vec3 p, vec3 ng, vec2 uv, vec4 bordi, vec3 vista, vec3 nv, mat4 da_vista) {
	Sup s;
	s.p = p;
	s.ng = ng;
	s.uv = uv;
	s.dx = dFdx(uv);
	s.dy = dFdy(uv);
	s.px = max(length(s.dx), length(s.dy));
	s.dist = length(vista);
	s.vert = 1.0 - smoothstep(0.55, 0.75, abs(ng.y));
	s.alt = sup_altezza(p.y);
	s.mem = texture(memoria, (mem_da_mondo * vec4(p + ng * 0.03, 1.0)).xyz);
	sup_rumori(s);
	s.dv = 9.0;
	s.dc = 9.0;
	s.smusso = vec3(0.0);
	if (bordi.w > 0.5) {
		for (int k = 0; k < 3; k++) {
			float d = bordi[k];
			if (d >= 0.0) {
				s.dv = min(s.dv, d);
			} else {
				s.dc = min(s.dc, -d);
			}
		}
		// lo smusso finto: lo spigolo prende luce come se fosse arrotondato di 6 mm (sotto il pixel si spegne)
		vec3 ax = dFdx(vista);
		vec3 ay = dFdy(vista);
		vec3 r1 = cross(ay, nv);
		vec3 r2 = cross(nv, ax);
		float de = dot(ax, r1);
		vec3 g = (dFdx(s.dv) * r1 + dFdy(s.dv) * r2) * sign(de) / max(abs(de), 1e-9);
		float forza = (1.0 - smoothstep(0.0, 0.007, s.dv)) * (1.0 - smoothstep(0.003, 0.010, s.px)) * step(s.dv, 0.05);
		s.smusso = -(da_vista * vec4(g / max(length(g), 1.0), 0.0)).xyz * forza * 0.75;
	}
	s.alb = vec3(0.5);
	s.rgh = 0.5;
	s.met = 0.0;
	s.cav = 1.0;
	s.h = 0.5;
	s.n = vec2(0.0);
	s.emi = vec3(0.0);
	s.bagnato = 0.0;
	s.solco = 0.0;
	return s;
}

// Lo strato della ricetta: due scale, calma da lontano e viva da vicino. sposta = altro pezzo della texture (in ripetizioni).
void sup_strato(inout Sup s, vec2 sposta) {
	vec2 u = s.uv / metri + sposta;
	vec2 dx = s.dx / metri;
	vec2 dy = s.dy / metri;
	float st = float(strato);
	vec4 a = textureGrad(bib_a, vec3(u, st), dx, dy);
	vec4 b = textureGrad(bib_b, vec3(u, st), dx, dy);
	s.alb = tinta * a.rgb * 4.673 * mix(0.92, 1.06, s.macro);
	s.n = (b.rg * 2.0 - 1.0) * forza_rilievo;
	float vicino = 1.0 - smoothstep(1.2, 4.0, s.dist);
	if (sup_qualita > 0 && vicino > 0.0) {
		s.n += (textureGrad(bib_b, vec3(u * 4.7 + 0.31, st), dx * 4.7, dy * 4.7).rg * 2.0 - 1.0) * 0.55 * vicino * forza_rilievo;
	}
	s.rgh = clamp(b.b + lucido + (s.macro - 0.5) * 0.20 + (s.n1 - 0.5) * 0.14, 0.05, 1.0);
	s.cav = b.a;
	s.h = a.a;
	s.met = metallo;
}

// Lamiera a pannelli: ognuno pesca un altro pezzo, ha la sua bombatura fra una costa e l'altra, giunti e rivetti.
// passo = m fra i giunti verticali, giunto = m dal pavimento di quello orizzontale. Fa anche sup_strato.
void sup_pannelli(inout Sup s, float passo, float giunto, float bombe) {
	float u01 = fract(s.uv.x / passo + 0.5);
	float pn = floor(s.uv.x / passo + 0.5);
	float riga = step(giunto, s.alt);
	float hp = sup_hash(vec2(pn + 17.0, riga * 3.0 + 5.0));
	sup_strato(s, vec2(sup_hash(vec2(pn, 3.0 + riga)), sup_hash(vec2(pn, 9.0 + riga))) * 3.0 * s.vert);
	if (s.vert < 0.5) {
		return;
	}
	s.alb *= mix(0.982, 1.018, hp);
	float gx = (0.5 - abs(u01 - 0.5)) * passo;
	float gy = abs(s.alt - giunto);
	float y0 = riga > 0.5 ? giunto : 0.0;
	float y1 = riga > 0.5 ? giunto + 0.95 : giunto;
	float v01 = clamp((s.alt - y0) / (y1 - y0), 0.0, 1.0);
	float amp = bombe * mix(-1.0, 1.0, step(0.38, hp)) * mix(0.5, 1.2, sup_hash(vec2(pn, 21.0 + riga)));
	vec2 g = amp * PI * vec2(cos(PI * u01) * sin(PI * v01) / passo, sin(PI * u01) * cos(PI * v01) / (y1 - y0));
	// il solco: due labbra; sotto il pixel si schiarisce soltanto, non sfarfalla mai
	float fin = 1.0 - smoothstep(0.0025, 0.007, s.px);
	float su = u01 < 0.5 ? 1.0 : -1.0;
	float sg = s.alt > giunto ? 1.0 : -1.0;
	g.x += su * smoothstep(0.007, 0.0, gx) * 0.8 * fin;
	g.y += sg * smoothstep(0.006, 0.0, gy) * 0.8 * fin;
	float lx = max(0.004, s.px * 0.75);
	s.solco = max(1.0 - smoothstep(lx * 0.4, lx * 1.3, gx), 1.0 - smoothstep(lx * 0.4, lx * 1.3, gy)) * clamp(0.0055 / lx, 0.0, 1.0);
	s.alb *= 1.0 - 0.27 * s.solco;
	s.cav *= 1.0 - 0.35 * s.solco;
	vec2 rv = vec2(gx - 0.036, abs(fract(s.alt / 0.18) - 0.5) * 0.18);
	float lr = length(rv);
	float rfin = 1.0 - smoothstep(0.003, 0.008, s.px);
	if (lr < 0.02 && s.alt > 0.12 && rfin > 0.0) {
		float cupola = (1.0 - smoothstep(0.0080, 0.0098, lr)) * rfin;
		vec2 dr = rv / max(lr, 1e-4) * vec2(su, fract(s.alt / 0.18) < 0.5 ? -1.0 : 1.0);
		g -= dr * smoothstep(0.0, 0.0095, lr) * cupola * 0.9;
		s.cav *= 1.0 - 0.5 * smoothstep(0.0165, 0.0095, lr) * (1.0 - cupola) * rfin;
	}
	s.n -= g;
}

// Il mazzo di mattonelle: ogni cella pesca una carta (per_lato x per_lato, piu' lo specchio), la sua inclinazione, le crepe,
// quelle che mancano. L'acqua riempie prima le fughe, poi le basse, poi fa la pozza. origine in metri.
void sup_mazzo(inout Sup s, float carte, vec3 seconda, vec3 fuga_col, float mezza, float pende, float crepate, float vuote, float rimesse, vec3 rimessa_col, vec2 griglia) {
	float lato = metri / carte;                 // metri di una mattonella
	vec2 q = vec2(s.uv.x, s.vert > 0.5 && proiezione == 0 ? -s.alt : s.uv.y) + griglia;
	vec2 g = q / lato;
	vec2 cella = floor(g);
	vec2 d = g - cella;
	vec2 dx = s.dx / metri;
	vec2 dy = s.dy / metri;
	float h1 = sup_hash(cella + 3.7);
	float h2 = sup_hash(cella + 19.1);
	float h3 = sup_hash(cella * 1.7 + 41.0);
	float h4 = sup_hash(cella + 77.7);
	vec2 sp = vec2(h3 < 0.5 ? 1.0 : -1.0, h4 < 0.5 ? 1.0 : -1.0);
	vec2 u = (floor(vec2(h1, h2) * carte * 0.9999) + mix(1.0 - d, d, step(vec2(0.0), sp))) / carte;
	float st = float(strato);
	vec4 a = textureGrad(bib_a, vec3(u, st), dx * sp, dy * sp);
	vec4 b = textureGrad(bib_b, vec3(u, st), dx * sp, dy * sp);
	float bordo = min(min(d.x, 1.0 - d.x), min(d.y, 1.0 - d.y));
	float aa = max(s.px / lato, 0.002);
	float fg = 1.0 - smoothstep(mezza - aa * 0.5, mezza + aa, bordo);
	fg *= sqrt(clamp(mezza * 2.0 / aa, 0.0, 1.0));   // (la radice: da lontano la griglia si legge ancora)
	vec3 smalto = mod(cella.x + cella.y, 2.0) < 0.5 ? tinta : seconda;
	// annerite e rimesse negli anni: ognuna quanto vuole lei, a gruppi, mai due toni soli (se no e' un cruciverba)
	float eta = sup_hash(cella * 1.3 + 151.0);
	eta = clamp(eta * 0.75 + (s.n1 - 0.5) * 0.9 + (s.macro - 0.5) * 0.5, 0.0, 1.0);
	smalto = mix(smalto, rimessa_col, smoothstep(1.0 - rimesse * 1.6, 1.15 - rimesse * 0.4, eta) * step(0.001, rimesse));
	smalto *= 1.0 - rimesse * 1.3 * h4 * (1.0 - smoothstep(0.02, 0.34, bordo + (s.n2 - 0.5) * 0.16));     // lo sporco si ferma ai bordi
	s.alb = mix(smalto * mix(0.985, 1.015, h2), fuga_col * 1.22, fg) * a.rgb * 4.673 * mix(0.93, 1.05, s.macro);
	s.n = (b.rg * 2.0 - 1.0) * sp * forza_rilievo;
	// ognuna risponde alla luce per conto suo
	float lontano = 1.0 - smoothstep(0.25, 0.8, aa);
	s.n += (vec2(h3, h4) - 0.5) * 2.0 * pende * (1.0 - fg) * lontano;
	s.rgh = clamp(b.b + lucido + (h1 - 0.5) * 0.08 * (1.0 - fg), 0.05, 1.0);
	s.cav = b.a;
	s.h = a.a;
	s.met = 0.0;
	s.solco = fg;
	float consumo = clamp(s.mem.g + s.mem.r * 0.5, 0.0, 1.0);
	if (h1 < crepate * (0.6 + 2.0 * consumo)) {      // la crepa: una linea storta che la attraversa
		float ang = h4 * TAU;
		vec2 v = vec2(cos(ang), sin(ang));
		float l = dot(d - 0.5, v) + (s.n2 - 0.5) * 0.10 + (h2 - 0.5) * 0.3;
		float larga = 0.0009 / lato;
		float cr = (1.0 - smoothstep(larga, larga + aa, abs(l))) * clamp(larga * 3.0 / aa, 0.0, 1.0);
		s.alb *= 1.0 - 0.7 * cr;
		s.cav *= 1.0 - 0.5 * cr;
		s.rgh = mix(s.rgh, 0.9, cr);
		s.n += vec2(v.x, -v.y) * sign(l) * smoothstep(0.35, 0.0, abs(l)) * 0.012;
		s.h -= cr * 0.6;
	}
	if (h2 * 0.5 + h3 * 0.5 < vuote * (0.5 + 3.0 * consumo)) {   // quella che manca: sotto c'e' la malta
		float buco = smoothstep(mezza, mezza + 0.012 + aa, bordo + (s.n2 - 0.5) * 0.02);
		vec4 m1 = textureGrad(bib_a, vec3(s.uv * 1.1, 5.0), s.dx * 1.1, s.dy * 1.1);
		vec4 m2 = textureGrad(bib_b, vec3(s.uv * 1.1, 5.0), s.dx * 1.1, s.dy * 1.1);
		s.alb = mix(s.alb, m1.rgb * 4.673 * vec3(0.155, 0.140, 0.118), buco);
		s.n = mix(s.n, m2.rg * 2.0 - 1.0, buco);
		s.rgh = mix(s.rgh, 0.92, buco);
		s.cav = mix(s.cav, m2.a * mix(0.4, 1.0, smoothstep(0.0, 0.18, bordo)), buco);
		s.h = mix(s.h, 0.02 + 0.10 * m1.a, buco);
	}
}

// IL MARE: ferro dove l'acqua lo tocca, colature con una sorgente, calcare. Solo dove lo dice la memoria e sugli spigoli.
void sup_mare(inout Sup s) {
	// lungo il muro e in altezza, e quanto si spostano fra un pixel e l'altro
	vec2 m = vec2(s.uv.x, s.alt);
	vec2 mx = dFdx(m);
	vec2 my = dFdy(m);
	float dove = s.mem.g * forza_ferro * (0.60 + 0.30 * s.solco + 0.25 * smoothstep(0.20, 0.0, s.dc));
	// (da lontano lo spigolo consumato sta sotto un pixel: si spegne invece di sfarfallare)
	float w = usura * (1.5 * max(s.mem.b, s.mem.g) + 1.3 * smoothstep(0.48, 0.66, s.n1)) + 1e-5;
	dove = max(dove, 0.95 * (1.0 - smoothstep(0.0, w, s.dv + (s.n2 - 0.5) * w * 1.3)) * (1.0 - smoothstep(w * 0.35, w * 1.2, s.px)));
	if (ferro_sparso > 0.0) {
		// sui muri la ruggine e' scesa con l'acqua: veli larghi e lunghi, senza bordo. Per terra la vernice l'hanno
		// consumata i passi: isole grandi, col bordo, e sotto il ferro
		float muro = s.vert;
		if (muro > 0.0) {
			vec2 k = vec2(0.42, 0.075);
			float vela = textureLod(rumore, vec2(s.uv.x * 0.42 + 0.03 * s.n1, s.alt * 0.075 + 0.31), sup_mip(textureSize(rumore, 0).x, mx * k, my * k)).r;
			k = vec2(1.9, 0.16);
			float fine_v = textureLod(rumore, vec2(s.uv.x * 1.9, s.alt * 0.16 + 0.7), sup_mip(textureSize(rumore, 0).x, mx * k, my * k)).r;
			muro *= smoothstep(0.32, 0.60, vela * 0.62 + fine_v * 0.20 + s.n1 * 0.18);
		}
		float terra = smoothstep(0.5, 0.8, s.ng.y);
		if (terra > 0.0) {
			float isole = textureLod(rumore, s.uv * 0.27 + 0.61, sup_mip(textureSize(rumore, 0).x, s.dx * 0.27, s.dy * 0.27)).r * 0.60 + s.n1 * 0.28 + s.n2 * 0.12;
			terra *= smoothstep(0.38, 0.52, isole);
		}
		s.alb = mix(s.alb, s.alb * vec3(0.92, 0.58, 0.40), ferro_sparso * max(muro, terra * 0.7));
		s.rgh = mix(s.rgh, 0.80, ferro_sparso * muro * 0.6);
		dove = max(dove, ferro_sparso * max(muro * 0.42, terra * 1.25));
	}
	if (dove > 0.02) {
		float q = s.n1 * 0.55 + s.n2 * 0.30 + s.h * 0.25;
		float so = 1.0 - dove;
		float stacco = smoothstep(so, so + 0.025, q);
		float labbro = smoothstep(so - 0.045, so - 0.004, q) * (1.0 - stacco);
		float marcio = smoothstep(so + 0.03, so + 0.13, q);
		float alone = smoothstep(so - 0.16, so, q) * (1.0 - stacco);
		s.alb = mix(s.alb, s.alb * vec3(0.84, 0.70, 0.55), alone * 0.5);
		s.alb = mix(s.alb, s.alb * 1.12, labbro * 0.7);
		// (quello che c'e' sotto si legge solo dove la vernice si e' staccata; il marcio comincia quando e' gia' staccata tutta, e quasi
		// ovunque ce n'e' uno solo dei due)
		if (stacco > 0.0) {
			vec4 a1 = vec4(0.0);
			vec4 b1 = vec4(0.0);
			vec4 a2 = vec4(0.0);
			vec4 b2 = vec4(0.0);
			if (marcio < 1.0) {
				a1 = textureGrad(bib_a, vec3(s.uv + 0.2, float(strato_sotto)), s.dx, s.dy);
				b1 = textureGrad(bib_b, vec3(s.uv + 0.2, float(strato_sotto)), s.dx, s.dy);
			}
			if (marcio > 0.0) {
				a2 = textureGrad(bib_a, vec3(s.uv * 1.1, float(strato_ferro)), s.dx * 1.1, s.dy * 1.1);
				b2 = textureGrad(bib_b, vec3(s.uv * 1.1, float(strato_ferro)), s.dx * 1.1, s.dy * 1.1);
			}
			s.alb = mix(s.alb, mix(a1.rgb * tinta_sotto, a2.rgb * tinta_ferro, marcio) * 4.673, stacco);
			s.n = mix(s.n, mix(b1.rg, b2.rg, marcio) * 2.0 - 1.0, stacco);
			s.rgh = mix(s.rgh, mix(b1.b, b2.b, marcio), stacco);
			s.cav = mix(s.cav, b2.a, marcio) * mix(1.0, 0.72, stacco * (1.0 - smoothstep(so + 0.012, so + 0.05, q)));
			s.met = mix(s.met, 0.2 * step(0.5, float(strato_ferro == 1)), stacco * (1.0 - marcio));
		}
	}
	float acqua = max(s.mem.r * forza_acqua, sup_velo(s.p, s.ng, s.px));
	if (acqua > 0.015) {
		float giu = s.alt;
		vec3 asse;
		vec3 su_muro;
		sup_assi(s.ng, asse, su_muro);
		float pende = sup_pende(asse);
		float x = s.uv.x + giu * pende;
		vec2 dax = vec2(mx.x + mx.y * pende, mx.y);
		vec2 day = vec2(my.x + my.y * pende, my.y);
		// (per terra l'acqua non cola: niente da leggere)
		float c = 0.5;
		if (s.vert > 0.0) {
			c = textureLod(colature, vec2(x * 0.62 + 0.012 * s.n1, giu * 0.13), sup_mip(textureSize(colature, 0).x, dax * vec2(0.62, 0.13), day * vec2(0.62, 0.13))).r;
		}
		float cola = s.vert * smoothstep(0.78 - acqua * 0.34, 1.02 - acqua * 0.34, c * 0.72 + s.n1 * 0.28) * smoothstep(0.03, 0.30, acqua);
		s.alb = mix(s.alb, s.alb * mix(vec3(0.66, 0.60, 0.50), vec3(0.64, 0.42, 0.27), clamp(s.mem.g * 1.3, 0.0, 1.0)), cola * 0.5);
		// il calcare: una riga secca dove l'acqua si e' fermata
		float riva = acqua + (s.n1 - 0.5) * 0.10 + (c - 0.5) * 0.18 * s.vert;
		float calc = smoothstep(0.030, 0.004, abs(riva - 0.27)) * smoothstep(0.45, 0.65, s.n2 * 0.55 + s.h * 0.45);
		s.alb = mix(s.alb, vec3(0.42, 0.41, 0.385), calc * 0.16);
		s.rgh = mix(s.rgh, 0.88, calc * 0.5);
		float um = smoothstep(0.34, 0.80, acqua + (c - 0.5) * 0.5 * s.vert);
		float rivolo = s.vert * smoothstep(0.35, 0.70, acqua);
		if (rivolo > 0.0) {
			float corre = textureLod(colature, vec2(x * 1.9 + 0.37, giu * 0.20 + sup_tempo() * 0.05), sup_mip(textureSize(colature, 0).x, dax * vec2(1.9, 0.20), day * vec2(1.9, 0.20))).r;
			rivolo *= smoothstep(0.66, 0.80, corre);
			s.n.x += (corre - 0.70) * rivolo * 1.6;
		}
		s.bagnato = max(s.bagnato, max(um * 0.55, rivolo));
	}
}

// Sul pavimento l'acqua sta in piano: riempie prima le fughe, poi le mattonelle basse, poi la pozza.
void sup_pozza(inout Sup s) {
	float su = smoothstep(0.7, 0.95, s.ng.y);
	if (su <= 0.0) {
		return;
	}
	float livello = s.mem.r * forza_acqua * 1.25 + (s.macro - 0.5) * 0.35 * smoothstep(0.02, 0.2, s.mem.r);
	float acqua = smoothstep(s.h * 0.62, s.h * 0.62 + 0.06, livello) * su;
	float umido = smoothstep(-0.08, 0.35, livello - s.h * 0.22) * smoothstep(0.01, 0.10, s.mem.r) * su;
	s.bagnato = max(s.bagnato, max(umido * 0.62, acqua));
	s.cav = mix(s.cav, 1.0, acqua);
}

// LA RIGA DEL MARE: dritta e morbida, con sotto un cambiamento vero (piu' scuro, verdino, lucido). Mai un tracciato a denti.
void sup_marea(inout Sup s) {
	float y = s.p.y - dot(s.p.xz, marea_pende);
	float d = marea.x - y;                      // positivo sotto
	if (d < -0.3) {
		return;
	}
	float lato = mix(0.45, 1.0, s.vert);
	float sotto = smoothstep(-0.012, 0.05, d) * marea_forza;
	float lontano = 1.0 - 0.45 * smoothstep(0.0, 1.6, d);
	s.alb = mix(s.alb, s.alb * vec3(0.64, 0.70, 0.60), sotto * 0.75 * lontano * lato);
	s.rgh = mix(s.rgh, min(s.rgh, 0.34), sotto * 0.55 * lontano);
	float grana = mix(0.6, 1.0, s.n2) * mix(0.5, 1.0, s.macro);
	float sale = 0.0;
	for (int k = 0; k < 4; k++) {
		float e = marea[k] - y;
		float largo = max(k == 0 ? 0.016 : 0.009, s.px);
		sale = max(sale, exp(-((e / largo) * (e / largo))) * (k == 0 ? 1.0 : 0.3));
	}
	sale *= grana * marea_forza * s.vert;
	s.alb = mix(s.alb, vec3(0.42, 0.415, 0.38), sale * 0.42);
	s.rgh = mix(s.rgh, 0.92, sale * 0.8);
}

// I BAMBINI: la riga delle mani, lisa e lucida. Si vede in controluce, quasi per niente di fronte.
void sup_mani(inout Sup s) {
	float m = s.mem.b * forza_mani * s.vert;
	if (m < 0.01) {
		return;
	}
	m *= smoothstep(0.10, 0.50, s.n1 * 0.5 + 0.5 * textureLod(rumore, vec2(s.uv.x * 0.45, s.uv.y * 3.1), sup_mip(textureSize(rumore, 0).x, s.dx * vec2(0.45, 3.1), s.dy * vec2(0.45, 3.1))).r);
	s.rgh = mix(s.rgh, 0.17, m * 0.8);
	s.alb = mix(s.alb, s.alb * vec3(0.90, 0.86, 0.79), m * 0.5);
	s.n *= 1.0 - 0.6 * m;
}

// Polvere sui piani, sporco negli angoli e ai piedi del muro.
void sup_polvere(inout Sup s) {
	float piano = smoothstep(0.55, 0.9, s.ng.y);
	float ang = smoothstep(0.14, 0.0, s.dc + (s.n2 - 0.4) * 0.10);
	float piede = s.vert * smoothstep(0.24, 0.0, s.alt + (s.n1 - 0.5) * 0.14);
	float sporco = clamp(max(ang * 0.6, piede * 0.6), 0.0, 1.0) * forza_polvere;
	s.alb = mix(s.alb, s.alb * vec3(0.52, 0.48, 0.42), sporco);
	s.alb = mix(s.alb, vec3(0.20, 0.19, 0.17), piano * 0.22 * smoothstep(0.35, 0.65, s.n1) * forza_polvere * (1.0 - s.bagnato));
	s.rgh = mix(s.rgh, 0.92, max(ang * 0.4, piano * 0.25) * forza_polvere * (1.0 - s.bagnato));
}

// Il bagnato raccolto fin qui, tutto insieme (una volta sola, dopo tutti gli strati).
void sup_bagna(inout Sup s) {
	s.n *= bagna(s.alb, s.rgh, s.bagnato, poroso);
}

// LEI: non un'infezione, una pettinatura. Trecce alla stessa distanza, tenute da punti di cucito coi grani in fila: ordinata e
// premurosa. Carne scura; si accendono solo con la sua luce (sup_lei).
void sup_lei_cresce(inout Sup s) {
	if (presenza <= 0.001) {
		return;
	}
	float pres = smoothstep(s.mem.a - 0.02, s.mem.a + 0.13, presenza + (s.n1 - 0.5) * 0.12) * step(0.004, s.mem.a + s.mem.r + s.mem.g + s.mem.b);
	// due o tre trecce e poi muro vuoto: se copre tutto diventa una carta da parati
	float gruppo = sin(s.uv.x * 1.55 + 0.4) + 0.7 * sin(s.uv.x * 0.67 + 2.1);      // solo di lato: ogni treccia resta intera
	pres *= smoothstep(0.75 - 2.6 * presenza, 1.25 - 2.6 * presenza, gruppo);
	if (pres <= 0.002) {
		return;
	}
	// trecce pettinate che salgono dall'acqua: il disegno segue il muro (v in su), una curva larga lo piega e nasconde il passo (mai un rumore: le attorciglia)
	vec2 uf = vec2(s.uv.x + 0.16 * sin(s.uv.y * 1.3 + s.uv.x * 0.45) + 0.07 * sin(s.uv.y * 2.9 - s.uv.x * 0.8 + 1.7), s.uv.y) / 1.2;
	vec2 fx = s.dx / 1.2;
	vec2 fy = s.dy / 1.2;
	const float PF = 0.0028;
	vec3 f = textureGrad(fili, uf, fx, fy).rgb;
	vec2 df = vec2(textureGrad(fili, uf + vec2(PF, 0.0), fx, fy).r, textureGrad(fili, uf + vec2(0.0, PF), fx, fy).r) - f.r;
	float s2 = (1.0 - pres) * 0.62;
	float filo = smoothstep(s2, s2 + 0.10, f.r) * 0.62;
	float velo = mix(0.55, 1.0, f.g) * smoothstep(0.30, 1.0, pres) * smoothstep(0.25, 0.60, s.n1 * 0.6 + s.n2 * 0.4);
	s.alb = mix(s.alb, s.alb * vec3(0.60, 0.42, 0.62), velo * 0.65);
	s.rgh = mix(s.rgh, 0.22, velo * 0.7);
	s.alb = mix(s.alb, mix(vec3(0.033, 0.004, 0.015), vec3(0.18, 0.033, 0.107), f.r), filo * 0.92);
	s.rgh = mix(s.rgh, 0.14, filo);
	s.n = mix(s.n, vec2(-df.x, df.y) * 2.4, filo);
	s.met *= 1.0 - filo;
	if (lei_dove.w > 0.0) {             // spenti senza di lei: il rosa non mente mai
		vec3 dl = lei_dove.xyz - s.p;
		float onda = 0.15 + 0.85 * pow(0.5 + 0.5 * cos(TAU * (length(dl) * 0.35 - sup_tempo() * 0.7)), 9.0);
		s.emi += lei_rosa * lei_rosa * pres * (filo * f.r * 1.3 + f.b * 2.4 + velo * 0.05) * onda * lei_dove.w * exp(-length(dl) * 0.16);
	}
}

// La normale finale nello spazio della vista. T, B nel mondo.
vec3 sup_normale(Sup s, vec3 T, vec3 B, mat4 a_vista) {
	return normalize((a_vista * vec4(normalize(T * s.n.x + B * s.n.y + s.ng + s.smusso), 0.0)).xyz);
}
#endif
