// Un po' di lei rimasta nell'acqua: volute di luce a pelo d'acqua che si sciolgono. Additivo, niente bordo.
// INSTANCE_CUSTOM: x quanto se ne vede, y il seme.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.35, 0.6);
uniform float energia = 0.75;
varying vec2 dati;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	dati = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 q = p * 2.2 + dati.y * 37.0;
	vec2 w = vec2(noise(q + TIME * 0.13), noise(q + 9.0 - TIME * 0.11)) - 0.5;
	float a = noise(q * 1.3 + w * 3.4 + TIME * 0.05);
	float fili = pow(1.0 - abs(a * 2.0 - 1.0), 6.0);
	float velo = smoothstep(0.25, 0.9, noise(q * 0.8 + w * 1.5));
	float bordo = pow(clamp(1.0 - r, 0.0, 1.0), 1.4);
	ALBEDO = (colore * velo * 0.35 + mix(colore, vec3(1.0, 0.8, 0.88), 0.35) * fili * 0.8) * bordo * dati.x * energia;
}
