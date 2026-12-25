// Il ventaglio: l'acqua che si schiaccia dove arriva il getto e corre via sulla superficie in lame, dal centro verso
// fuori. Un disco appoggiato sulla cosa colpita (la normale e' l'asse Y), con l'orlo che si alza e si strappa.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.88, 0.94, 1.0);
uniform float bagliore = 0.0;
/** Luce minima al buio: conta solo dove intorno è quasi nero (l'arma deve dire dove cade), in una stanza illuminata è zero. */
uniform float minimo = 0.0;
uniform float forza : hint_range(0.0, 1.0) = 0.0;
// Quanto l'orlo si alza dalla superficie (la meta' del raggio per il metallo, quasi zero sul vetro).
uniform float alza = 0.35;
varying vec2 pp;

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
// rumore intorno al cerchio senza la cucitura
float giro(float a, float n, float r) {
	return mix(noise(vec2(a * n, r)), noise(vec2((a - 1.0) * n, r)), smoothstep(0.85, 1.0, a));
}

void vertex() {
	pp = VERTEX.xz * 2.0;
	float r = length(pp);
	float a = atan(pp.y, pp.x) / TAU + 0.5;
	VERTEX.y += pow(r, 2.2) * alza * (0.55 + 0.9 * giro(a, 9.0, TIME * 7.0));
}

void fragment() {
	float r = length(pp);
	float a = atan(pp.y, pp.x) / TAU + 0.5;
	float t = TIME;
	float g1 = giro(a, 17.0, r * 1.6 - t * 9.0);
	float g2 = giro(a, 43.0, r * 3.0 - t * 13.0);
	float g3 = giro(a, 9.0, t * 5.0);
	float vene = g1 * 0.5 + g2 * 0.35 + g3 * 0.15;
	float orlo = (0.45 + 0.6 * g3) * (0.35 + 0.65 * forza);
	float dentro = 1.0 - smoothstep(orlo * 0.55, orlo, r + (g2 - 0.5) * 0.35);
	float lame = smoothstep(0.28 + r * 0.45, 0.5 + r * 0.45, vene + 0.32 * exp(-r * 6.0));
	vec3 n = normalize(NORMAL + (g1 - 0.5) * 1.1 * TANGENT + (g2 - 0.5) * 1.1 * BINORMAL);
	NORMAL = n;
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	float schiuma = clamp(smoothstep(0.55, 0.8, vene) + exp(-r * 9.0), 0.0, 1.0);
	vec3 dietro = textureLod(schermo, SCREEN_UV + n.xy * 0.03, schiuma * 2.0).rgb;
	ALBEDO = mix(tint * 0.15, tint * 0.3 + vec3(0.5), schiuma);
	vec3 intorno = textureLod(schermo, SCREEN_UV, 5.5).rgb;
	EMISSION = (dietro * mix(1.0, 0.3, schiuma) + intorno * (1.8 * schiuma + 1.2 * fres)) * tint + tint * bagliore * (0.35 + 0.9 * schiuma + 0.5 * fres);
	EMISSION += tint * minimo * (1.0 - smoothstep(0.0, 0.08, dot(intorno, vec3(0.33)))) * (0.15 + 0.85 * schiuma);
	ROUGHNESS = mix(0.04, 0.35, schiuma);
	SPECULAR = 1.0;
	BACKLIGHT = tint * 0.35 * schiuma;
	ALPHA = clamp(dentro * lame * mix(0.5, 0.95, max(schiuma, fres)) * smoothstep(0.0, 0.25, forza), 0.0, 1.0);
}
