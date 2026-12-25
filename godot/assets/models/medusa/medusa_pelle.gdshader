// La pelle di lei: vinile bagnato da bambola. Da un metro si vede che cede: crepe a raggiera intorno all'occhio, e sotto
// qualcosa di vivo e acceso (parallasse vera, tre strati). Il busto è sempre liscio.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "medusa_vivo.gdshaderinc"
uniform float bordo_morbido : hint_range(0.0, 1.0) = 1.0;   // 0: com'era (post-camera, 0.8.0)
uniform bool con_texture = true;
uniform bool mani = false;                               // le mani non sono di una bambola: nocche, vene, unghie, polpastrelli raggrinziti dall'acqua
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_crepe : filter_linear_mipmap_anisotropic, repeat_disable;         // tools/blender/medusa_crepe.py
uniform sampler2D tex_ditate : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.70, 0.76, 0.96);
uniform float ditate : hint_range(0.0, 1.0) = 0.6;
uniform float sporco : hint_range(0.0, 1.0) = 0.8;
const vec3 OCCHIO = vec3(0.0, 3.925, 0.30);
const vec3 TESTA = vec3(0.0, 3.90, 0.02);
varying vec3 r;
varying float sottile;
varying float busto;
varying float occ;
varying vec3 dita;                                       // nocca, polpastrello, dorso

void vertex() {
	r = CUSTOM0.xyz;
	sottile = CUSTOM0.w;
	busto = mani ? 1.0 : CUSTOM1.x;
	dita = mani ? vec3(CUSTOM1.x, CUSTOM1.z, CUSTOM1.w) : vec3(0.0);
	occ = CUSTOM1.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float dist = length(VERTEX);
	float vicino = 1.0 - smoothstep(2.4, 5.5, dist);         // da lontano i dettagli si spengono: è una bambola, bella
	float liscio = 1.0 - clamp(busto, 0.0, 1.0);
	vec4 t1 = texture(trama, r * 2.1 + 0.13);
	vec4 t2 = texture(trama, r * 5.7 + 0.41);
	vec3 col = con_texture ? texture(tex_colore, UV).rgb * tinta : COLOR.rgb * tinta;
	// --- il vinile: ingiallito a chiazze, opaco dove l'hanno toccato, con la cucitura dello stampo
	col *= mix(vec3(1.0), vec3(0.90, 0.84, 0.70), smoothstep(0.50, 0.85, t1.b) * 0.40);
	float macchia = smoothstep(0.42, 0.80, texture(trama, vec3(r.x * 1.9, r.y * 0.55, r.z * 1.9) + 0.27).b);
	col *= mix(1.0, 0.62, macchia * sporco);
	float mano = texture(tex_ditate, r.xy * 1.6 + vec2(0.31, 0.0)).r * ditate * smoothstep(0.0, 0.15, r.z);
	float cucitura = exp(-(((r.z - 0.012 - 0.004 * sin(r.y * 23.0)) / 0.0017) * ((r.z - 0.012 - 0.004 * sin(r.y * 23.0)) / 0.0017))) * smoothstep(2.72, 2.80, r.y) * liscio;
	float ruvido = mix(0.36, 0.26, bagnato) + 0.14 * (t2.b - 0.5) + 0.10 * macchia * sporco + 0.18 * mano;
	// --- dove cede. Le crepe nascono dall'orbita e corrono all'indietro: con «crepe» crescono, si biforcano, si aprono
	vec3 dt = r - TESTA;
	float raggio = length(dt);
	float ang = acos(clamp(dt.z / max(raggio, 1e-3), -1.0, 1.0));                       // 0 davanti, PI dietro
	float testa = smoothstep(3.565, 3.62, r.y) * liscio * (1.0 - smoothstep(2.0, 2.25, ang));
	vec4 cr = texture(tex_crepe, normalize(dt.xy + vec2(1e-5)) * ang / 4.6 + 0.5);
	float quanto = clamp((crepe - cr.g + 0.02) / 0.12, 0.0, 1.0) * testa;
	float da = cr.r * 24.0;                                                               // mm dalla crepa
	float mezza = quanto * (0.45 + 4.2 * cr.b) * (0.55 + 0.55 * crepe) * mix(0.75, 1.25, t2.b);   // mm, mezza larghezza
	float sfuma = max(fwidth(da), 0.25);
	float crepa = smoothstep(-sfuma, sfuma, mezza - da) * step(0.02, quanto) * vicino;
	float labbro = exp(-(((da - mezza - 1.3) / 1.2) * ((da - mezza - 1.3) / 1.2))) * quanto * vicino;
	// la ragnatela sottile della vernice, solo accanto alle crepe: scura, senza luce
	float rete = (1.0 - smoothstep(0.10, 0.45, cr.a * 6.0)) * exp(-da / 7.0) * quanto * vicino * (1.0 - crepa);
	// --- acqua: gocce (celle 3D tagliate dalla superficie) e rivoli che scendono
	float goccia = 0.0;
	float scia = 0.0;
	vec3 pende = vec3(0.0);
	vec3 segno = vec3(0.0);
	if (vicino > 0.0) {
		float px = max(length(dFdx(r)), length(dFdy(r)));
		gocce(r, mix(0.25, 1.0, smoothstep(0.30, 0.75, t1.b)) * bagnato, (t2.rgb - 0.5) * 0.9, px, pende, segno, scia);
		goccia = segno.x;
	}
	float rivolo = smoothstep(0.55, 0.95, texture(trama, vec3(r.x * 3.1, r.y * 0.33 + TIME * 0.035, r.z * 3.1)).g) * bagnato;
	// --- i denti che premono da dentro
	float yb = 3.700 + 1.05 * r.x * r.x;
	float arco = exp(-(((r.y - yb) / 0.020) * ((r.y - yb) / 0.020))) * (1.0 - smoothstep(0.10, 0.145, abs(r.x))) * smoothstep(0.12, 0.2, r.z);
	float dente = pow(abs(cos(r.x * PI / 0.026 + 0.6 * sin(r.x * 31.0))), 0.7);
	float spinge = preme * arco;
	float h = 0.0006 * rivolo - 0.0050 * crepa + 0.0012 * labbro - 0.0004 * rete + 0.0006 * cucitura + 0.0100 * spinge * dente;
	float unghia = 0.0;
	if (mani && vicino > 0.0) {
		float nocca = clamp(dita.x, 0.0, 1.0);
		float dorso = smoothstep(0.45, 0.75, dita.z);
		unghia = smoothstep(0.42, 0.50, dita.y) * smoothstep(0.86, 0.93, dita.z);
		// le pieghe della pelle sulle giunture (UV: metri dalla giuntura lungo il dito, di traverso): poche, larghe, storte, che
		// si perdono; una fonda sul palmo, tre o quattro molli sul dorso
		vec3 o1 = texture(trama, r * 1.7 + 0.21).rgb - 0.5;
		float s = UV.x + 0.0050 * o1.b + 0.0016 * sin(UV.y * 210.0 + 9.0 * o1.b);
		float larga = 0.0011;
		float p0 = exp(-pow(s / (larga * 1.3), 2.0));
		float p1 = exp(-pow((s - 0.0044) / larga, 2.0)) * smoothstep(-0.25, 0.15, o1.b + 0.25 * sin(UV.y * 130.0));
		float p2 = exp(-pow((s + 0.0050) / larga, 2.0)) * smoothstep(-0.25, 0.15, 0.25 * sin(UV.y * 170.0 + 2.0) - o1.b);
		float p3 = exp(-pow((s - 0.0092) / (larga * 1.4), 2.0)) * 0.5;
		float piega = clamp(p0 + (0.75 * p1 + 0.75 * p2 + p3) * mix(0.35, 1.0, dorso), 0.0, 1.0) * smoothstep(0.42, 0.72, nocca);
		// trent'anni in acqua: i polpastrelli raggrinziti, a solchi lunghi come il dito
		float solco = sin(UV.y * 1150.0 + 16.0 * o1.b + 2.2 * sin(UV.x * 160.0));
		float grinza = smoothstep(0.25, 1.0, solco) * smoothstep(0.25, 0.65, dita.y) * (1.0 - unghia) * (1.0 - dorso);
		float vena = pow(texture(trama, r * 3.4 + 0.6).g, 2.0) * dorso * (1.0 - nocca) * (1.0 - smoothstep(0.0, 0.2, dita.y));
		float poro = texture(trama, r * 27.0).b - 0.5;
		h += -0.0008 * piega - 0.0005 * grinza + 0.0011 * vena + 0.00025 * poro + 0.0009 * unghia;
		// il sangue sta nelle nocche e nelle punte; le vene sotto pelle, livide
		col = mix(col, col * vec3(1.22, 0.66, 0.78), 0.65 * max(0.7 * nocca, smoothstep(0.1, 0.8, dita.y)));
		col = mix(col, col * vec3(0.55, 0.62, 0.95), 0.55 * vena);
		col *= 1.0 - 0.30 * piega - 0.22 * grinza;
		col *= 1.0 + 0.22 * poro;
		float orlo_unghia = unghia * (1.0 - unghia) * 4.0;
		col = mix(col, vec3(0.50, 0.40, 0.50), 0.75 * unghia) * (1.0 - 0.6 * orlo_unghia);
		ruvido = mix(ruvido + 0.12, 0.16, unghia);
	}
	vec3 ns = rilievo(n, VERTEX, h);
	// la goccia: una lente. Tonda, col riflesso in alto, chiara in basso dove la luce l'attraversa, e l'ombra sotto
	if (goccia + scia > 0.001) { ns = normalize(mix(ns, rilievo_da(n, VERTEX, r, pende), max(goccia, 0.7 * scia))); }
	col *= 1.0 - 0.42 * segno.y;
	col *= mix(1.0, 0.72 + 0.62 * smoothstep(-0.7, 0.9, segno.z), goccia);
	col *= 1.0 - 0.18 * scia;
	NORMAL = ns;
	// --- la luce di dentro
	float d_occhio = length((r - OCCHIO) * vec3(1.0, 1.0, 0.55));
	float b = battito(length(r - CUORE));
	float respiro = 0.30 + 0.80 * b;
	float rete_vene = pow(t2.g, 1.6);
	float orbita = 1.0 - smoothstep(0.185, 0.42, d_occhio);
	orbita *= vicino;
	float cap = rete_vene * orbita * capillari * liscio;
	col = mix(col, col * vec3(0.55, 0.14, 0.32), clamp(cap * 1.3, 0.0, 0.85));
	col *= 1.0 - 0.6 * rete;
	col = mix(col, vec3(0.80, 0.80, 0.90), clamp(0.75 * spinge * dente + 0.28 * labbro, 0.0, 0.9));   // il vinile teso sbianca
	float dal_basso = exp(-max(r.y - 2.66, 0.0) / 0.22);
	vec3 cupo = lei_rosa * vec3(1.0, 0.55, 0.85);                                                 // più in fondo, più saturo
	vec3 lume = cupo * luce * respiro * (sottile * (0.030 + 0.20 * rete_vene * liscio + 0.10 * b) + 0.80 * dal_basso
			+ 0.10 * exp(-max(d_occhio - 0.17, 0.0) / 0.05) + (0.20 * capillari + 0.06) * rete_vene * orbita * liscio + 1.3 * spinge * (1.0 - dente));
	lume += lei_rosa * luce * respiro * quanto * vicino * (0.50 * exp(-max(da - mezza, 0.0) / 1.6) + 0.17 * exp(-da / 9.0));            // la luce che scappa dai bordi
	if (crepa > 0.004) {
		// dentro la crepa: tre strati di carne accesa, uno più in fondo dell'altro di 9 mm (parallasse vera), che scorrono piano
		vec3 nr = normalize(cross(dFdy(r), dFdx(r)));
		if (dot(cross(dFdy(VERTEX), dFdx(VERTEX)), n) < 0.0) { nr = -nr; }
		vec3 tv = (v - n * dot(n, v)) / max(dot(n, v), 0.25);
		vec3 vr = sposta(tv, VERTEX, r);
		vec3 carne = vec3(0.0);
		for (int i = 1; i <= 3; i++) {
			float z = 0.009 * float(i);
			float f = texture(trama, (r - nr * z - vr * z) * 8.0 + vec3(0.0, -TIME * 0.02, 0.0)).g;
			carne += mix(lei_rosa, vec3(1.0, 0.30, 0.50), 0.5 * f * f) * (0.04 + 1.5 * f * f) * exp(-0.6 * float(i - 1));
		}
		lume = mix(lume, carne * (0.65 + 2.0 * b) * (0.12 + 1.15 * luce), crepa);
		col = mix(col, vec3(0.05, 0.004, 0.014), crepa);
	}
	float buio = 1.0 - scurisci;
	ALBEDO = col * buio * mix(0.72, 1.0, smoothstep(0.0, 0.7, occ));
	AO = smoothstep(0.0, 0.75, occ);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(mix(ruvido, 0.07, max(max(goccia, 0.8 * scia), 0.8 * rivolo)), 0.06, 1.0);
	SPECULAR = 0.5 * buio;
	CLEARCOAT = (mani ? mix(0.22, 0.6, unghia) : 0.55) * bagnato * (1.0 - crepa) * buio;
	CLEARCOAT_ROUGHNESS = 0.12 + 0.30 * mano + 0.25 * t1.b;
	// (l'ultimo pixel della sagoma: il lucido radente lì diventa una riga bianca seghettata. Solo quello, il resto resta bagnato)
	float orlo = (1.0 - smoothstep(0.04, 0.26, dot(NORMAL, VIEW))) * bordo_morbido;
	ROUGHNESS = mix(ROUGHNESS, 0.75, orlo);
	SPECULAR *= 1.0 - 0.8 * orlo;
	CLEARCOAT *= 1.0 - orlo;
	EMISSION = lume * buio;
	SSS_STRENGTH = 0.30 + 0.35 * sottile;
	BACKLIGHT = lei_rosa * 0.45 * sottile * buio;
}
