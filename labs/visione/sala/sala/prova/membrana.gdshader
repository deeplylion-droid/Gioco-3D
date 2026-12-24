// Il vetro fra i costoloni: di giorno vetro bagnato, poi velo appena rosato con le vene (membrana).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform vec3 rosa : source_color = vec3(1.0, 0.36, 0.72);
uniform float opacita = 0.14;
uniform float lampo = 0.0;
uniform vec3 centro = vec3(0.0, 0.0, -5.0);
uniform float raggio = 13.0;
uniform float apre = 0.0;
uniform float battito = 0.0;
uniform float iride = 0.0;
uniform vec2 pupilla_c = vec2(0.0);
uniform float pupilla_r = 3.0;
uniform float palpebra = 0.0;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz - centro.xz;
	float r = clamp(length(q) / raggio, 0.0, 1.0);
	float k = atan(q.y, q.x) * 32.0 / TAU;
	float d = abs(fract(k + 0.5) - 0.5) * 2.0;           // 0 sul costolone, 1 a metà lastra
	float dentro = smoothstep(0.0, 0.12, apre * 1.1 - r);
	float onda = exp(-pow((fract(battito - r * 0.55) - 0.5) * 5.0, 2.0));
	float vene = 1.0 - smoothstep(0.0, 0.10, abs(n2(vec2(k * 3.0, r * 9.0)) - 0.5));
	float velo = pow(1.0 - d, 3.0) * 0.8 + vene * 0.35 + 0.08;
	float az = atan(q.y - pupilla_c.y, q.x - pupilla_c.x);
	float dp = length(q - pupilla_c);
	float x = clamp((dp - pupilla_r) / max(raggio - pupilla_r, 0.1), 0.0, 1.0);
	float aperta = 1.0 - smoothstep(0.96, 1.0, abs(q.y) / max(raggio * (1.0 - palpebra) * sqrt(max(1.0 - (q.x * q.x) / (raggio * raggio * 1.04), 0.0)), 0.01));
	float fibre = pow(n2(vec2(az * 26.0 + 3.0 * n2(vec2(az * 6.0, x * 4.0)), x * 2.2)), 1.4);
	float cripte = smoothstep(0.30, 0.55, n2(vec2(az * 9.0, x * 5.0)));
	float iri = smoothstep(pupilla_r, pupilla_r + 0.5, dp) * (0.30 + 0.90 * fibre) * mix(0.55, 1.0, cripte) * mix(1.5, 0.45, x) * (1.0 - 0.75 * smoothstep(0.80, 1.0, x)) * aperta;
	float nero = (1.0 - smoothstep(pupilla_r - 0.1, pupilla_r + 0.2, dp)) + (1.0 - aperta);
	ALBEDO = mix(colore, vec3(0.004), iride * clamp(nero, 0.0, 1.0));
	ALPHA = clamp(opacita + dentro * 0.22 + iride * (0.55 * iri + 0.80 * clamp(nero, 0.0, 1.0)), 0.0, 1.0);
	ROUGHNESS = 0.1;
	vec3 veste = vec3(0.72, 0.8, 1.0) * lampo * 0.02 + rosa * dentro * velo * (0.10 + 0.5 * onda) * 0.5;
	EMISSION = mix(veste, mix(rosa, vec3(1.0, 0.62, 0.82), pow(1.0 - x, 3.0)) * iri * 1.1, iride);
}
