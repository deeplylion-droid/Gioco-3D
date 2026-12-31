shader_type spatial;
// Il fondo del gommone: gomma gialla tesa. Da sotto la luce di lei la accende e la sua mano fa ombra, giusta sotto i piedi.
render_mode cull_disabled;
uniform float mano = 0.0;
uniform vec3 dito = vec3(0.0);     // x, z, quanto spinge
varying vec2 q;
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - mix(ra, rb, h); }
// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() { q = VERTEX.xz; float d = distance(q, dito.xy); VERTEX.y += dito.z * 0.045 * exp(-d * d * 90.0); NORMAL = normalize(vec3((q - dito.xy) * dito.z * 5.0 * exp(-d * d * 90.0), 1.0).xzy); }
void fragment() {
	if (length(q) > 1.09) discard;
	// una mano aperta, grande quasi quanto il gommone
	vec2 p = q + vec2(0.03 * sin(adesso() * 0.9), 0.03 * cos(adesso() * 0.7)); float m = 9.0;
	m = min(m, seg(p, vec2(0.0, 0.42), vec2(0.02, 0.06), 0.24, 0.27)); m = min(m, seg(p, vec2(0.02, 0.9), vec2(0.0, 0.42), 0.13, 0.19));
	m = min(m, seg(p, vec2(-0.20, 0.0), vec2(-0.36, -0.58), 0.085, 0.045)); m = min(m, seg(p, vec2(-0.05, -0.08), vec2(-0.09, -0.80), 0.09, 0.045));
	m = min(m, seg(p, vec2(0.11, -0.06), vec2(0.19, -0.74), 0.085, 0.043)); m = min(m, seg(p, vec2(0.24, 0.04), vec2(0.45, -0.50), 0.075, 0.038));
	m = min(m, seg(p, vec2(-0.18, 0.30), vec2(-0.62, 0.02), 0.09, 0.05));
	float ombra = smoothstep(-0.03, 0.10, m); float luce = mano * (0.35 + 0.65 * exp(-dot(p, p) * 0.9));
	float s = 0.85 + 0.15 * sin(q.x * 40.0) * sin(q.y * 40.0); float bozzo = dito.z * exp(-pow(distance(q, dito.xy) * 9.0, 2.0));
	// (scolorita e sporca come i tubolari: aloni d'acqua che si è asciugata, più scuri verso il bordo)
	float sp = 0.5 + 0.5 * sin(q.x * 5.3 + 2.0 * sin(q.y * 3.1)) * sin(q.y * 6.1 + 1.7 * sin(q.x * 2.7));
	ALBEDO = vec3(0.205, 0.135, 0.050) * s * mix(0.38, 1.0, sp) * (1.0 - 0.55 * smoothstep(0.55, 1.08, length(q))) * (1.0 - 0.5 * mano); ROUGHNESS = mix(0.30, 0.62, sp); SPECULAR = 0.5;
	EMISSION = vec3(1.0, 0.16, 0.46) * luce * (0.05 + 0.95 * ombra) * 0.42 * s * (1.0 - 0.7 * bozzo);
}
