shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// Il pastello bianco. La cera respinge l'acqua: a muro asciutto resta un'ombra di lucido in controluce; quando il getto bagna il
// muro, il muro si fa scuro e lucido e il disegno compare chiaro e asciutto in mezzo. La maschera tiene per ogni punto L'ORA in cui
// si e' bagnato: per asciugare non serve toccarla, passa il tempo (PastelloBianco).
#include "res://addons/superfici/superficie_nave.gdshaderinc"

uniform sampler2D disegno : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ora_bagnato : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D fili : hint_default_black, filter_linear_mipmap, repeat_enable;
/** l'ora di adesso, stesso orologio della maschera (s) */
uniform float ora = 0.0;
/** in quanti secondi asciuga */
uniform float dura = 40.0;
/** misura del quadro (m) e quanto spazio prende il disegno nel mezzo (m) */
uniform vec2 quadro = vec2(2.2, 1.7);
uniform float lato_disegno = 1.0;
/** 1 = l'acqua di lei: il disegno si vede meglio e brilla */
uniform float sua : hint_range(0.0, 1.0) = 0.0;
/** 1 = lei l'ha letto: la cera e' raschiata via e ci sono i suoi fili, spenti */
uniform float cancellato : hint_range(0.0, 1.0) = 0.0;
/** solo per il finale: bagnato dappertutto sotto questa riga (0 niente, 1 tutto il quadro), dall'alto in giu' */
uniform float allagato : hint_range(0.0, 1.0) = 0.0;
/** il muro del finale: misura del foglio che si ripete di lato (m); 1 = un disegno solo */
uniform vec2 ripeti = vec2(1.0);
uniform bool cera_accesa = true;

float hash1(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 m = UV * quadro;                                  // metri dall'angolo in alto a sinistra
	float n = texture(rumore, m * 2.1).r;
	float n2 = texture(rumore, m * 7.0 + 0.3).r;
	float c = texture(colature, vec2(m.x * 0.62 + 0.012 * n, m.y * 0.10)).r;
	// quanto e' bagnato: i bordi asciugano prima, a chiazze
	float quando = texture(ora_bagnato, UV + vec2(0.0, (c - 0.5) * 0.035 + (n2 - 0.5) * 0.02)).r;
	float resta = quando > 0.0 ? 1.0 - (ora - quando) / dura : 0.0;
	float riga = allagato * 1.25 - (c - 0.5) * 0.35 * smoothstep(0.0, 0.1, allagato) - UV.y;
	resta = max(resta, smoothstep(0.0, 0.08, riga) * step(0.001, allagato));
	float w = smoothstep(0.02, 0.30, resta + (n - 0.5) * 0.22 + (n2 - 0.5) * 0.08) * smoothstep(0.0, 0.06, resta);
	vec2 bordo = min(m, quadro - m);
	w *= smoothstep(0.0, 0.12, min(bordo.x, bordo.y)) * (ripeti.x > 1.5 ? 0.0 : 1.0) + (ripeti.x > 1.5 ? 1.0 : 0.0);
	// la cera
	vec2 u = (m - quadro * 0.5) / lato_disegno + 0.5;
	float cera = 0.0;
	if (ripeti.x > 1.5) {
		float v = (m.y - quadro.y + ripeti.y) / ripeti.y;    // il foglio sta in basso, alto ripeti.y metri
		cera = v > 0.0 && v < 1.0 ? texture(disegno, vec2(fract(m.x / ripeti.x), v)).r : 0.0;
	} else if (all(greaterThan(u, vec2(0.0))) && all(lessThan(u, vec2(1.0)))) {
		cera = texture(disegno, u).r;
	}
	float raschiato = smoothstep(0.30, 0.55, texture(colature, vec2(m.y * 1.7 + m.x * 0.6, m.x * 0.35)).r * 0.8 + n * 0.35);
	cera *= 1.0 - cancellato * mix(0.75, 1.0, raschiato);
	cera *= cera_accesa ? 1.0 : 0.0;
	float filo = cancellato > 0.0 ? smoothstep(0.10, 0.30, texture(fili, m / 1.35 + 0.2).r) * smoothstep(1.05, 0.55, length((UV - 0.5) * 2.0) + (n - 0.5) * 0.5) * cancellato : 0.0;
	// il velo d'acqua: scurisce e luccica, coi rivoli
	float corre = texture(colature, vec2(m.x * 1.9 + 0.37, m.y * 0.20 - sup_tempo() * 0.05)).r;
	float rivolo = smoothstep(0.62, 0.80, corre) * w;
	float a_velo = w * mix(0.42, 0.55, rivolo);
	vec3 alb = vec3(0.012, 0.014, 0.016);
	float rgh = mix(0.16, 0.07, rivolo);
	// a muro asciutto: solo un'ombra di lucido, per chi guarda in controluce
	float a_cera = cera * mix(0.030, mix(0.90, 0.97, sua), w);
	// (da asciutta la cera non ha colore: solo il riflesso, se no sul verde scuro si legge)
	vec3 bianco = mix(vec3(0.03), vec3(0.80, 0.78, 0.72) * mix(0.82, 1.04, n2), smoothstep(0.0, 0.25, w));
	float k = a_cera / max(a_cera + a_velo * (1.0 - a_cera), 1e-4);
	ALBEDO = mix(alb, bianco, k);
	ROUGHNESS = mix(rgh, mix(0.24, 0.62, w), k);
	ALPHA = a_cera + a_velo * (1.0 - a_cera);
	EMISSION = vec3(1.0, 0.10, 0.42) * 0.16 * sua * w * cera;
	if (filo > 0.0) {
		ALBEDO = mix(ALBEDO, vec3(0.045, 0.006, 0.022), filo);
		ROUGHNESS = mix(ROUGHNESS, 0.16, filo);
		ALPHA = max(ALPHA, filo * 0.95);
		EMISSION *= 1.0 - filo;
	}
	SPECULAR = 0.5;
	NORMAL_MAP = vec3(0.5 + (corre - 0.70) * rivolo * 0.6 * (1.0 - k), 0.5, 1.0);
}
