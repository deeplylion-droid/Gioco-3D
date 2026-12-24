// L'occhio di medusa_occhio.gdshader, piu' quello che ci si riflette: tre piani veri davanti alla cornea (la scritta del
// menu sul vetro, tu seduto li' davanti, la porta alle tue spalle), ognuno intersecato col raggio riflesso.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex_calmo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ruvidita = 0.18;
uniform float luce_propria = 0.22;
uniform float pupilla = 1.0;
uniform sampler2D rifl_ui : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rifl_stanza : filter_linear_mipmap, repeat_disable;
uniform float forza_riflesso = 1.0;
uniform float voce = 1.0;          // la voce scelta, da 0
uniform float bambino = 0.0;       // 0..1
uniform float z_vetro = -0.65;     // dove sta il vetro (vista), davanti alla camera
uniform vec2 mezzo_vetro = vec2(0.444, 0.25);
const vec2 CENTRO_PUPILLA = vec2(0.51, 0.491);
const float RAGGIO_PUPILLA = 0.14;
const float RAGGIO_IRIDE = 0.33;
vec2 uv_pupilla(vec2 uv) {
	float k = clamp(pupilla, 0.5, 2.0);
	vec2 d = uv - CENTRO_PUPILLA;
	float r = length(d);
	if (r >= RAGGIO_IRIDE || abs(k - 1.0) < 0.0001) { return uv; }
	float rp = RAGGIO_PUPILLA * k;
	float da = r < rp ? r / k : RAGGIO_PUPILLA + (r - rp) * (RAGGIO_IRIDE - RAGGIO_PUPILLA) / (RAGGIO_IRIDE - rp);
	return CENTRO_PUPILLA + d * (da / max(r, 0.000001));
}
void fragment() {
	vec3 c = texture(tex_calmo, uv_pupilla(UV)).rgb;
	ALBEDO = c;
	ROUGHNESS = ruvidita;
	SPECULAR = 0.5;
	vec3 r = reflect(-VIEW, normalize(NORMAL));
	vec3 rif = vec3(0.0);
	if (r.z > 0.02) {
		// 1. la porta e chi c'e' dentro, tre metri dietro di te
		vec3 p2 = VERTEX + r * ((2.6 - VERTEX.z) / r.z);
		vec2 u2 = vec2(p2.x / 4.6 + 0.5, 0.5 - (p2.y + 0.05) / 2.6);
		vec4 s2 = texture(rifl_stanza, clamp(u2, vec2(0.0), vec2(1.0)));
		float dentro2 = step(0.0, u2.x) * step(u2.x, 1.0) * step(0.0, u2.y) * step(u2.y, 1.0);
		vec3 stanza = vec3(0.035, 0.040, 0.050) + vec3(1.0, 0.72, 0.42) * s2.g * 0.55 * (1.0 - s2.b * bambino) * dentro2;
		// 2. tu, a mezzo metro dal vetro
		vec3 p1 = VERTEX + r * ((0.45 - VERTEX.z) / r.z);
		vec2 u1 = vec2(p1.x / 1.9 + 0.5, 0.5 - (p1.y - 0.02) / 1.07);
		vec4 s1 = texture(rifl_stanza, clamp(u1, vec2(0.0), vec2(1.0)));
		float dentro1 = step(0.0, u1.x) * step(u1.x, 1.0) * step(0.0, u1.y) * step(u1.y, 1.0);
		stanza = mix(stanza, vec3(0.004, 0.005, 0.008), s1.r * dentro1);
		stanza += vec3(0.30, 0.40, 0.55) * s1.a * dentro1 * 0.6;
		// 3. il vetro del menu, con le sue scritte
		vec3 p0 = VERTEX + r * ((z_vetro - VERTEX.z) / r.z);
		vec2 u0 = vec2(p0.x / (2.0 * mezzo_vetro.x) + 0.5, 0.5 - p0.y / (2.0 * mezzo_vetro.y));
		float dentro0 = smoothstep(0.0, 0.01, u0.x) * smoothstep(1.0, 0.99, u0.x) * smoothstep(0.0, 0.01, u0.y) * smoothstep(1.0, 0.99, u0.y);
		vec3 ui = texture(rifl_ui, clamp(u0, vec2(0.0), vec2(1.0))).rgb;
		float y0 = (312.0 + 52.0 * voce) / 720.0;
		float barra = step(y0, u0.y) * step(u0.y, y0 + 48.0 / 720.0) * step(56.0 / 1280.0, u0.x) * smoothstep(0.36, 0.05, u0.x);
		rif = stanza * dentro0 * 1.0 + (ui * 0.9 + vec3(1.0, 0.30, 0.55) * barra * 0.8) * dentro0;
		rif += vec3(0.05, 0.06, 0.075) * dentro0;
	}
	float fres = 0.35 + 0.65 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * luce_propria + rif * fres * forza_riflesso;
}
