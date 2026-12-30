shader_type spatial;
// Il gorgo dentro il vulcano: imbuto, spirali di schiuma, il rosa di lei al centro e il rosso del cratere sull'orlo.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://assets/rapide/shader/cielo_rapide.gdshaderinc"
uniform float forza = 0.0;
varying vec2 q;
// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() { q = VERTEX.xz; float r = length(q); VERTEX.y += -0.9 * forza * exp(-r * r / 3.2) + 0.05 * forza * sin(atan(q.y, q.x) * 3.0 + r * 2.2 - adesso() * 3.2); }
void fragment() {
	float r = length(q), a = atan(q.y, q.x); float g = a - adesso() * (0.8 + 1.8 / (0.6 + r)) + 2.6 * log(r + 0.25);
	vec2 u = vec2(cos(g), sin(g)) * r; float s = fbm(u * 1.4) * 0.55 + fbm(vec2(g * 1.6, r * 1.8)) * 0.45;
	float righe = smoothstep(0.58, 0.74, s + 0.04 * sin(g * 5.0)); float vivo = smoothstep(0.0, 0.4, forza);
	vec3 n = normalize(vec3((s - 0.5) * 0.8, 1.0, (fbm(u * 1.4 + 5.0) - 0.5) * 0.8)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.11, 0.115, 0.12) * righe * vivo; ROUGHNESS = mix(0.2, 0.9, righe);
	EMISSION = vec3(0.002, 0.004, 0.005) + vec3(1.0, 0.17, 0.52) * vivo * (0.34 * exp(-r * 0.95) + 0.004) * (0.45 + s) + vec3(0.15, 0.018, 0.003) * fr * (0.5 + s) * vivo;
}
