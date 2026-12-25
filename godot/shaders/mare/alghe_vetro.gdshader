shader_type spatial;
// Le alghe sul vetro della stazione, dalla parte del mare, e il dito di lei che ci disegna: dove pulisce si vede fuori.
// UV: 0-1 sul pannello, u verso destra per chi guarda da dentro, v dall'alto.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
global uniform vec4 lei_mare;
uniform sampler2D tratti : repeat_disable, filter_linear_mipmap;
/** fin dove e' arrivato il dito (0 niente, 1 tutto il disegno) */
uniform float quanto = 0.0;
/** il pollice che cancella quello grande (0-1) */
uniform float cancella = 0.0;
/** quanto la lanterna di dentro schiarisce le alghe */
uniform float lanterna = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * vec2(2.2, 1.56);
	float macchie = nave_fbm3(p * 2.6 + 4.0);
	float fibre = nave_rumore(vec2(p.x * 30.0 + macchie * 5.0, p.y * 2.4));
	vec2 b = min(UV, 1.0 - UV) * vec2(2.2, 1.56);
	float orlo = smoothstep(0.02, 0.30, min(b.x, b.y) + (macchie - 0.5) * 0.40 + (fibre - 0.5) * 0.06);
	vec3 t = texture(tratti, UV).rgb;
	float passato = step(0.001, quanto) * smoothstep(-0.004, 0.004, quanto - t.r);
	float pulito = smoothstep(0.35, 0.65, t.g + (fibre - 0.5) * 0.22) * passato;
	// il pollice: una strusciata sola, di traverso, sopra quello grande
	vec2 q = (UV - vec2(0.828, 0.53)) / vec2(0.125, 0.37);
	float dentro = smoothstep(1.08, 0.86, length(q) + (nave_rumore(p * 9.0) - 0.5) * 0.25);
	float via = dentro * smoothstep(0.0, 0.10, cancella * 1.25 - (q.x * 0.5 + 0.5));
	float righe = 0.10 + 0.22 * smoothstep(0.45, 0.9, nave_rumore(vec2(p.x * 1.5, p.y * 26.0)));
	float a = orlo * mix(0.955, 0.995, macchie) * (1.0 - 0.95 * pulito);
	a = mix(a, righe * orlo, via);
	pulito *= 1.0 - via;
	vec3 verde = mix(vec3(0.0022, 0.0048, 0.0022), vec3(0.0080, 0.0125, 0.0045), fibre * 0.6 + macchie * 0.4);
	// il tratto appena fatto tiene un filo della sua luce
	float fresco = pulito * smoothstep(0.10, 0.0, quanto - t.r) * step(quanto, 0.999) * (1.0 - via);
	vec3 rosa = vec3(1.0, 0.26, 0.48);
	float dl = length(lei_mare.xyz - wp);
	vec3 trapela = rosa * lei_mare.w * 0.022 / (1.0 + 0.10 * dl * dl) * (0.2 + 0.8 * fibre);
	ALBEDO = verde * (0.25 + 0.75 * lanterna) + trapela + rosa * fresco * 0.7 + mix(rosa, vec3(1.0, 0.55, 0.62), 0.35) * pulito * lei_mare.w * 0.85 / (1.0 + 0.05 * dl * dl);
	ALPHA = clamp(a + pulito * 0.60 * (1.0 - via) * min(lei_mare.w * 2.0, 1.0), 0.0, 1.0);
}
