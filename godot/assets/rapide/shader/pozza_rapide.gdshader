shader_type spatial;
// L'acqua delle rapide. Riflette il tramonto con la stessa funzione della tela: il raggio riflesso incontra il cilindro del
// cielo; davanti c'è la roccia, letta da una mappa delle alture. Così è uno specchio esatto anche al preset basso.
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx, shadows_disabled;
#include "res://assets/rapide/shader/cielo_rapide.gdshaderinc"
uniform sampler2D profondo : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D alture : filter_linear, repeat_disable;
uniform vec4 alture_box = vec4(0.25, -7.9, 44.75, 40.9);   // x0 z0 largo lungo
uniform vec2 alture_y = vec2(-5.4, 14.4);
uniform int passi = 26;
uniform vec3 lei = vec3(0.0, -90.0, 0.0);
uniform float lei_luce = 0.0;
uniform float mosso = 0.0;          // 0 calma: le luci sono in pezzi; 1 lei è sotto: l'acqua si ferma e tornano intere
uniform vec4 torce[12];             // x y z, forza
uniform vec4 anelli[6];             // x z, tempo da quando è nato, forza
uniform vec4 corrente = vec4(0.0);  // xz verso, w quanto (la piena)
varying vec3 v_r;
void vertex() { v_r = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - rap_origine; }
float alt(vec2 p, float quiete) {
	vec2 c = corrente.xz * TIME * corrente.w;
	float h = (vn((p - c) * 0.8 + vec2(TIME * 0.13, 0.0)) - 0.5) * 0.034 + (vn((p - c * 1.3) * 2.6 - vec2(0.0, TIME * 0.22)) - 0.5) * 0.016 + (vn(p * 6.5 + vec2(TIME * 0.4)) - 0.5) * 0.0026;
	h *= quiete;
	for (int i = 0; i < 6; i++) if (anelli[i].w > 0.0) { float r = distance(p, anelli[i].xy), t = anelli[i].z; h += anelli[i].w * 0.012 * sin((r - t * 1.1) * 16.0) * exp(-pow((r - t * 1.1) * 2.6, 2.0)) * exp(-t * 0.9); }
	return h;
}
void fragment() {
	float quiete = mix(1.0 + 3.0 * corrente.w, 0.10, mosso * smoothstep(5.0, 2.5, distance(v_r.xz, lei.xz)));
	vec2 e = vec2(0.035, 0.0); float h0 = alt(v_r.xz, quiete);
	vec3 n = normalize(vec3(-(alt(v_r.xz + e.xy, quiete) - h0) / e.x, 1.0, -(alt(v_r.xz + e.yx, quiete) - h0) / e.x));
	vec3 cam = INV_VIEW_MATRIX[3].xyz - rap_origine, V = normalize(v_r - cam); float lont = length(v_r - cam);
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), smoothstep(14.0, 60.0, lont) * 0.4));
	vec3 R = reflect(V, n); R.y = max(abs(R.y), 0.012);
	vec2 o = v_r.xz - RAP_C; float A = dot(R.xz, R.xz), B = dot(o, R.xz), Cc = dot(o, o) - RAP_R * RAP_R;
	float t = (-B + sqrt(max(B * B - A * Cc, 0.0))) / max(A, 1e-5); vec3 q = v_r + R * t;
	vec3 cr = q.y < RAP_ALTO + 0.4 ? cielo_rapide(atan(q.z - RAP_C.y, q.x - RAP_C.x), q.y, 0.0) * smoothstep(9.6, 8.2, q.y) : vec3(0.0015, 0.002, 0.003);
	// le fiamme di seta: ognuna è una lama sull'acqua
	for (int i = 0; i < 12; i++) if (torce[i].w > 0.0) {
		vec3 d = torce[i].xyz - v_r; float k = dot(d, R); vec3 m = d - R * k; float l = length(m * vec3(1.0, 0.55, 1.0));
		cr += step(0.0, k) * vec3(1.0, 0.36, 0.09) * torce[i].w * (1.1 * smoothstep(0.16, 0.05, l) + 0.05 * exp(-l * 3.0));
	}
	// la roccia davanti
	float s = 0.10, passo = 0.16; float cop = 0.0; float quota = 0.0; vec2 dove = vec2(0.0);
	for (int i = 0; i < passi; i++) {
		s += passo; passo *= 1.16; vec3 r = v_r + R * s; if (r.y > 8.4 || s > t) break;
		float a = textureLod(alture, (r.xz - alture_box.xy) / alture_box.zw, 0.0).r * alture_y.y + alture_y.x;
		float c = smoothstep(-0.04, 0.10, a - r.y); if (c > cop) { cop = c; quota = r.y; dove = r.xz; } if (cop > 0.98) break;
	}
	vec2 vs = normalize(vec2(cos(rap_sole.x), sin(rap_sole.x))); float contro = clamp(dot(normalize(R.xz), vs), 0.0, 1.0);
	vec3 roc = mix(vec3(0.012, 0.006, 0.004), vec3(0.003, 0.003, 0.0035), contro) * (0.5 + 0.9 * vn(vec2(quota * 6.0, dot(dove, vec2(1.7, 1.3))))) * mix(rap_sole.w, 0.06, rap_notte);
	cr = mix(cr, roc, cop);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(-V, n), 0.0, 1.0), 5.0); f = mix(f, 1.0, 0.30);
	// quanta acqua c'è sotto
	float z = texture(profondo, SCREEN_UV).r; vec4 pv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float spesso = max(-pv.z / pv.w + VERTEX.z, 0.0);
	float giu = spesso * abs(V.y); float vela = 1.0 - exp(-giu * 3.2);
	vec3 fondo = vec3(0.0010, 0.0022, 0.0026) * (0.7 + 0.5 * rap_sole.w);
	// (dove c'è lei l'acqua è lattiginosa: si vede il chiarore, non quello che c'è dentro)
	float dl = length(vec3(v_r.xz - lei.xz, (v_r.y - lei.y) * 0.8));
	fondo += vec3(1.0, 0.20, 0.56) * lei_luce * (0.85 * exp(-dl * dl * 0.60) + 0.16 * exp(-dl * 0.85)) * (0.70 + 0.6 * vn(v_r.xz * 2.7 + TIME * 0.35)) * smoothstep(0.05, 0.6, giu);
	vela = mix(vela, 1.0 - exp(-giu * 22.0), clamp(lei_luce, 0.0, 1.0) * exp(-dl * dl * 0.12));
	float al = clamp(f + (1.0 - f) * vela, 0.0, 1.0) * smoothstep(0.0, 0.03, spesso);
	ALBEDO = vec3(0.0); ROUGHNESS = 0.25; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = (cr * f + fondo * vela * (1.0 - f)) / max(clamp(f + (1.0 - f) * vela, 0.0, 1.0), 0.02);
	ALPHA = al;
}
