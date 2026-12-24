// Il sipario d'acqua fra la vasca e il palco: un velo che cade, a fili fitti, e si apre dal centro. Prende la luce dei fari
// da dietro e la storce.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D normali : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float apertura : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tinta : source_color = vec3(0.55, 0.80, 0.86);
uniform vec3 luce_dietro : source_color = vec3(0.16, 0.42, 0.50);
uniform float forza_luce = 0.6;
uniform vec2 misura = vec2(18.0, 7.0);
global uniform float water_time;

float h1(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }

void fragment() {
	vec2 q = vec2((UV.x - 0.5) * misura.x, (1.0 - UV.y) * misura.y);
	float giu = 1.0 - UV.y;
	// i fili: gruppi larghi e fili sottili, che ondeggiano appena
	float x = q.x + 0.05 * sin(q.y * 1.7 + water_time * 2.3) + 0.02 * sin(q.y * 5.0 - water_time * 4.1);
	float gruppi = smoothstep(0.18, 0.72, n1(x * 2.1) * 0.6 + n1(x * 5.3 + 7.0) * 0.4);
	float cade = q.y * 0.55 + water_time * 2.6;
	float fili = n1(x * 34.0) * 0.6 + n1(x * 71.0 + 3.0) * 0.4;
	float gocce = texture(normali, vec2(x * 0.9, cade * 0.33)).r * 0.5 + texture(normali, vec2(x * 2.3, cade * 0.8)).g * 0.5;
	float corpo = mix(0.35, 1.0, gruppi) * smoothstep(0.25, 0.8, fili * 0.55 + gocce * 0.75);
	// si apre dal centro, col bordo che sfilaccia
	float ap = apertura * (misura.x * 0.5 + 0.6);
	float bordo = smoothstep(ap - 0.15, ap + 0.55, abs(q.x) + (gocce - 0.5) * 0.7);
	if (apertura <= 0.001) { bordo = 1.0; }
	vec3 nm = texture(normali, vec2(x * 0.7, cade * 0.25)).rgb * 2.0 - 1.0;
	vec2 storta = nm.xy * 0.022;
	vec3 dietro = textureLod(schermo, SCREEN_UV + storta, 2.2).rgb;
	NORMAL = normalize(NORMAL + (TANGENT * nm.x + BINORMAL * nm.y) * 0.9);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALBEDO = tinta * 0.12;
	float vela = corpo * bordo;
	EMISSION = dietro * mix(vec3(1.0), tinta, 0.6) * 0.75 * vela + luce_dietro * forza_luce * vela * (0.35 + 0.65 * giu) * (0.4 + fili);
	ALPHA = clamp(vela * 0.92, 0.0, 0.95);
}
