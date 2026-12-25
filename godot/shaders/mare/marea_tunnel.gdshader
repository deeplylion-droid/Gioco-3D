shader_type spatial;
// L'acqua del mare che sale nell'ultimo tratto: nera come quella del canale, increspata, mai una lastra. UV.x di lato (m), UV.y la
// strada (m). Il rosa è solo lei là sotto: la stessa macchia coi filamenti degli scarichi della torre (water_murky.gdshader,
// lei_punto), qui in metri di strada; più un orlo appena sulla cresta. Opaca quasi del tutto: non legge lo schermo.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
/** dove e' arrivata la cresta (m di strada) */
uniform float cresta = 0.0;
/** quanto si vede, appena entrata (0-1) */
uniform float quanto = 1.0;
/** quant'e' alta sopra le banchine (m; sotto zero: solo nel canale) e quanto e' largo il canale (m, mezzo) */
uniform float sopra = 0.0;
uniform float canale = 3.7;
/** lei: di lato (m), la strada (m), quanto si vede */
uniform vec3 lei_dove = vec3(0.0, -1000.0, 0.0);
/** il filamento che ti supera: di lato (m), da dove e fin dove (m di strada), quanto si vede */
uniform vec4 filo = vec4(0.0);
uniform vec3 lei_colore : source_color = vec3(1.0, 0.24, 0.55);
varying vec2 dove;
vec2 pendenza(vec2 p, float t) {
	vec2 s = vec2(cos(p.x + t * 1.3), cos(p.y * 1.3 - t * 1.1)) * 0.5;
	s += vec2(cos((p.x + p.y) * 2.1 + t * 1.9)) * 0.25;
	s += vec2(1.0, -1.0) * cos((p.x - p.y) * 3.7 - t * 2.3) * 0.12;
	s += vec2(cos(p.x * 7.1 + p.y * 2.3 + t * 3.1), cos(p.y * 6.3 - p.x * 1.7 - t * 2.7)) * 0.06;
	return s;
}
void vertex() {
	dove = UV;
	float d = cresta - UV.y;
	float a = (d - 0.7) / 0.8;
	float b = (d - 3.2) / 1.4;
	float onda = 0.16 * exp(-a * a) + 0.07 * exp(-b * b);
	VERTEX.y += onda * (0.7 + 0.5 * nave_rumore(vec2(UV.x * 1.3, TIME * 2.0))) + 0.018 * sin(UV.y * 1.7 - TIME * 2.3 + UV.x) * step(0.0, d);
}
void fragment() {
	// (la cresta avanza a lembi, non in riga)
	float d = cresta - dove.y + (nave_rumore(vec2(dove.x * 1.4, TIME * 0.8)) - 0.5) * 0.9;
	if (d < 0.0) discard;
	float t = TIME;
	vec2 p = vec2(dove.x, dove.y - t * 0.55);
	// onde larghe, più quelle corte che rompono il riflesso delle lampade
	vec2 s = pendenza(p * 1.4, t * 1.8) * 0.13;
	vec2 q0 = p * 4.6 + vec2(0.0, -t * 0.7);
	float n0 = nave_rumore(q0);
	s += vec2(nave_rumore(q0 + vec2(0.35, 0.0)) - n0, nave_rumore(q0 + vec2(0.0, 0.35)) - n0) * 0.30;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(-s.x, 1.0, -s.y)), 0.0)).xyz);
	float faccia = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = 0.03 + 0.97 * pow(1.0 - faccia, 5.0);
	// l'orlo della cresta: un filo di schiuma rotto
	float orlo = smoothstep(0.0, 0.12, d) * smoothstep(0.75, 0.12, d) * smoothstep(0.35, 0.70, nave_rumore(p * vec2(5.0, 8.0)));
	// la schiuma trascinata: un merletto sottile e rotto, non macchie; si spegne dietro la cresta
	float vena = nave_fbm3(vec2(p.x * 1.5, p.y * 0.9) + s * 2.0);
	float lembi = (1.0 - smoothstep(0.004, 0.030, abs(vena - 0.5))) * smoothstep(0.45, 0.75, nave_rumore(p * 6.0 + 9.0)) * exp(-d * 0.13) * 0.5;
	float schiuma = clamp(orlo * 0.8 + lembi, 0.0, 1.0);
	ALBEDO = mix(vec3(0.004, 0.012, 0.015), vec3(0.17, 0.21, 0.22), schiuma);
	ROUGHNESS = mix(0.07, 0.6, schiuma);
	SPECULAR = 0.5;
	RADIANCE = vec4(0.012, 0.022, 0.028, 1.0);
	vec3 luce = vec3(0.0);
	if (lei_dove.z > 0.001) {
		vec2 q = dove - lei_dove.xy + s * 4.0;
		q += vec2(sin(t * 0.31), cos(t * 0.23)) * 0.22;
		q.x *= 0.82;
		float l = length(q);
		float a = atan(q.y, q.x + 0.0001) + sin(l * 1.7 - t * 0.6) * 0.22;
		float fili = 0.5 + 0.5 * cos(a * 5.0 + sin(a * 2.0 + t * 0.17) * 1.9);
		float lunghi = 1.5 + 0.7 * sin(a * 3.0 + 1.3);
		float campana = 0.42 * (1.0 - smoothstep(0.0, 1.15, l));
		float code = fili * fili * smoothstep(0.3, 1.0, l) * (1.0 - smoothstep(0.5, lunghi, l)) * 0.22;
		float alone = exp(-l * l * 0.36) * 0.16;
		luce = lei_colore * (campana + code + alone) * lei_dove.z;
	}
	if (filo.w > 0.001) {
		// un nastro sotto il pelo: serpeggia, si assottiglia verso la punta, coi bordi storti dalle onde
		float k = clamp((dove.y - filo.y) / max(filo.z - filo.y, 0.01), 0.0, 1.0);
		float centro = filo.x + (sin(dove.y * 1.15 - t * 3.2) * 0.30 + sin(dove.y * 2.3 - t * 4.1) * 0.10) * (1.0 - 0.4 * k);
		float largo = mix(0.24, 0.09, k * k);
		float lat = (dove.x + s.x * 0.9 - centro) / largo;
		float lungo = smoothstep(filo.y, filo.y + 1.5, dove.y) * (1.0 - smoothstep(filo.z - 0.5, filo.z + 0.1, dove.y + s.y));
		luce += lei_colore * (exp(-lat * lat) * 0.42 + exp(-lat * lat * 0.10) * 0.10) * lungo * filo.w;
	}
	luce += lei_colore * orlo * 0.05;
	EMISSION = luce * (1.0 - fres) * (1.0 - 0.5 * schiuma);
	// sulla banchina è un velo che si addensa: le piastrelle spariscono piano. Alla fine è nera e piena dappertutto, e il passaggio
	// fra banchina e canale è largo e storto: prima sotto l'acqua ne restava la riga dritta
	float velo = smoothstep(-0.01, 0.13, sopra + (n0 - 0.5) * 0.03);
	float dentro = smoothstep(0.1, 1.3, canale - abs(dove.x) + (n0 - 0.5) * 0.8 + s.x);
	float fondo = max(velo, mix(0.75, 1.0, dentro) * step(abs(dove.x), canale));
	ALPHA = clamp(mix(0.30, 1.0, fondo) + schiuma * 0.4, 0.0, 1.0) * smoothstep(0.0, 0.25, d) * quanto;
}
