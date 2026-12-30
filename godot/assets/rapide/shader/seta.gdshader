shader_type spatial;
// La fiamma finta: tre lembi di seta con un ventilatore sotto e una lampadina arancione. aria = 0: si affloscia.
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float aria = 1.0;
instance uniform float fase = 0.0;
varying float k;
// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	k = UV.y; float t = adesso() * 6.0 + fase * 17.0;
	vec3 su = VERTEX; su.x += (sin(t - k * 5.0) * 0.050 + sin(t * 1.7 - k * 9.0) * 0.024) * k * 1.4; su.z += sin(t * 1.3 - k * 6.0 + 2.0) * 0.045 * k; su.y *= 0.90 + 0.12 * sin(t * 0.8);
	vec3 giu = vec3(VERTEX.x * 0.8 + 0.15 * k, 0.07 * sin(k * 3.1) - 0.26 * k * k, VERTEX.z + 0.08 * k); VERTEX = mix(giu, su, aria);
}
void fragment() {
	float t = adesso() * 6.0 + fase * 17.0; float x = abs(UV.x - 0.5) * 2.0;
	float w = 0.92 * pow(1.0 - k, 0.75) * (0.55 + 1.5 * k * (1.0 - 0.35 * k)); w *= 0.86 + 0.14 * sin(k * 11.0 - t * 1.5 + UV.x * 3.0); w = mix(0.7 * (1.0 - 0.5 * k), w, aria);
	if (x > w) discard;
	float c = 1.0 - x / max(w, 0.01);
	vec3 col = mix(vec3(0.30, 0.022, 0.001), vec3(0.82, 0.20, 0.014), smoothstep(0.0, 0.8, c * (1.15 - k))); col *= 0.90 + 0.10 * sin(UV.x * 44.0 + k * 3.0);
	ALBEDO = col * mix(0.015, 1.0, aria);
}
