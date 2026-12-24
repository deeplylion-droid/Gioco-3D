shader_type spatial;
render_mode unshaded, shadows_disabled;
// Quello che sta dietro al vetro tondo: nero di mare, e un disco che sembra la luna. Si chiude dall'alto e dal basso, e si riapre.
uniform float chiusa : hint_range(0.0, 1.0) = 0.0;
uniform float pupilla : hint_range(0.0, 1.0) = 0.0;
uniform float forza = 1.0;
uniform float raggio = 0.62;
float caso(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float morbido(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(caso(i), caso(i + vec2(1, 0)), f.x), mix(caso(i + vec2(0, 1)), caso(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = p + 0.018 * vec2(sin(p.y * 9.0 + TIME * 0.7), cos(p.x * 8.0 + TIME * 0.6));
	float r = length(q);
	float macchie = morbido(q * 3.2 + 4.0) * 0.6 + morbido(q * 8.0) * 0.4;
	float disco = smoothstep(raggio + 0.03, raggio - 0.03, r);
	// le palpebre: due archi che si incontrano appena sotto la metà
	float arco = sqrt(max(0.0, 1.0 - q.x * q.x / (raggio * raggio))) * raggio;
	float su = mix(arco + 0.05, -0.08 * arco, chiusa);
	float giu = mix(-arco - 0.05, -0.08 * arco, chiusa);
	float aperta = smoothstep(0.0, 0.035, su - (-q.y)) * smoothstep(0.0, 0.035, (-q.y) - giu);
	vec3 luna = mix(vec3(0.80, 0.70, 0.74), vec3(0.98, 0.90, 0.92), macchie);
	float raggi = 0.5 + 0.5 * sin(atan(q.y, q.x) * 41.0 + macchie * 9.0) * (0.35 + 0.65 * morbido(vec2(atan(q.y, q.x) * 7.0, r * 9.0)));
	float iride = smoothstep(0.44, 0.36, r) * smoothstep(0.13, 0.17, r);
	luna = mix(luna, mix(vec3(0.85, 0.30, 0.55), vec3(1.0, 0.62, 0.80), raggi), iride * pupilla);
	luna = mix(luna, vec3(0.05, 0.0, 0.03), smoothstep(0.165, 0.13, r) * pupilla);
	vec3 mare = vec3(0.004, 0.010, 0.014) + vec3(0.16, 0.10, 0.14) * exp(-max(0.0, r - raggio) * 5.0) * (1.0 - 0.85 * chiusa);
	ALBEDO = mix(mare, luna * (1.0 - 0.35 * r), disco * aperta) * forza;
}
