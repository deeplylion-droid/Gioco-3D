// La cupola come campana: luce rosa che scorre nei 32 costoloni (posizione nel mondo, niente UV).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 ferro : source_color = vec3(0.10, 0.11, 0.11);
uniform vec3 rosa : source_color = vec3(1.0, 0.36, 0.72);
uniform vec3 cuore : source_color = vec3(1.0, 0.72, 0.86);
uniform vec3 centro = vec3(0.0, 0.0, -5.0);
uniform float raggio = 13.0;
uniform float apre = 0.0;        // 0 spenta, 1 accesa fino al bordo (parte dall'oculo)
uniform float energia = 2.2;
uniform float battito = 0.0;     // fase 0..1 del battito (la muove lo script, uguale per luce e audio)
uniform vec3 punto = vec3(0.0);  // dove sta lei
uniform float attenta = 0.0;     // 0 calma, 1 sta arrivando: i costoloni verso di lei prevalgono
uniform float iride = 0.0;       // 1: la cupola è un occhio
uniform vec2 pupilla_c = vec2(0.0); // m, dove guarda
uniform float pupilla_r = 3.0;   // m
uniform float palpebra = 0.0;    // 0 aperta, 1 chiusa
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz - centro.xz;
	float r = clamp(length(q) / raggio, 0.0, 1.0);
	float az = atan(q.y, q.x);
	float k = az * 32.0 / TAU;
	float d = abs(fract(k + 0.5) - 0.5) / 32.0 * TAU * r * raggio;   // metri dal costolone più vicino
	float cost = 1.0 - smoothstep(0.05, 0.16, d);
	float dentro = smoothstep(0.0, 0.10, apre * 1.1 - r);
	float onda = exp(-pow((fract(battito - r * 0.55) - 0.5) * 5.0, 2.0));
	float vivo = 0.45 + 0.55 * n2(vec2(r * 26.0, floor(k + 0.5) * 7.3));
	vec2 dp = normalize(punto.xz - centro.xz + vec2(1e-4));
	float verso = pow(max(dot(normalize(q + vec2(1e-4)), dp), 0.0), 10.0);
	float quanto = mix(1.0, 0.18 + 2.6 * verso, attenta);
	float e = dentro * quanto * (0.22 + 0.95 * onda) * vivo * mix(0.10, 1.0, cost);
	float dp2 = length(q - pupilla_c);
	float aperta = 1.0 - smoothstep(0.96, 1.0, abs(q.y) / max(raggio * (1.0 - palpebra) * sqrt(max(1.0 - (q.x * q.x) / (raggio * raggio * 1.04), 0.0)), 0.01));
	e = mix(e, 0.75 * smoothstep(pupilla_r, pupilla_r + 0.7, dp2) * mix(1.25, 0.55, r) * aperta * mix(0.25, 1.0, cost), iride);
	ALBEDO = ferro;
	ROUGHNESS = 0.55;
	METALLIC = 0.4;
	EMISSION = mix(rosa, cuore, onda * cost) * e * energia;
}
