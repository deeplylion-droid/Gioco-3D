// La pioggia che entra dalle lastre rotte: ogni istanza è una goccia allungata che cade lungo la verticale vera
// (nave_giu), quindi quando la nave pende la colonna pende. Tutto nel vertex shader: una MultiMesh sola per tutti i buchi.
// La base dell'istanza non è una rotazione: x e z sono le misure del buco, y quanto è alta la caduta (m).
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float velocita = 9.0;
uniform vec2 goccia = vec2(0.005, 0.7);
uniform vec3 tinta : source_color = vec3(0.72, 0.8, 0.9);
uniform vec3 rosa : source_color = vec3(1.0, 0.3, 0.62);
varying float v_a;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying float v_rosa;
varying vec2 v_uv;
void vertex() {
	float ferma = nave_acqua.w;   // il mare trattiene il fiato: la goccia si ferma e torna tonda
	vec3 o = MODEL_MATRIX[3].xyz;
	vec4 s = INSTANCE_CUSTOM;
	vec3 giu = normalize(nave_giu.xyz);
	float lungo = MODEL_MATRIX[1].y / max(-giu.y, 0.2);
	float k = fract(s.x + nave_moto.w * velocita * (0.85 + 0.3 * s.w) / lungo);
	vec3 p = o + vec3((s.y - 0.5) * MODEL_MATRIX[0].x, 0.0, (s.z - 0.5) * MODEL_MATRIX[2].z) + giu * k * lungo;
	vec3 lato = normalize(cross(giu, CAMERA_POSITION_WORLD - p));
	float dist = distance(CAMERA_POSITION_WORLD, p);
	// mai sotto due pixel e mezzo (il bordo sfuma, il centro resta uno): più sottile, inclinata, sarebbe un tratteggio
	float px = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float w = max(mix(goccia.x, 0.013 * (0.6 + 0.8 * s.w), ferma), px * 2.6);
	// in calma gocce corte, nel lampo lunghe
	float chiaro = clamp(nave_lampo * 2.0, 0.0, 1.0);
	float lunga = mix(goccia.y * mix(0.25 + 0.35 * s.z, 0.6 + 0.8 * s.w, chiaro), w * 1.25, ferma);
	p += lato * VERTEX.x * w + giu * VERTEX.y * lunga;
	vec3 dl = nave_richiamo.xyz - p;
	v_rosa = nave_richiamo.w * 9.0 / (1.5 + dot(dl, dl)) * mix(0.25, 1.0, ferma);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD - p, 0.0)).xyz);
	v_uv = UV;
	v_a = nave_acqua.x * mix(min(goccia.x * 1.6 / w, 1.0), 1.0, ferma) * step(s.w, 0.25 + 0.75 * nave_acqua.x) * smoothstep(0.0, 0.03, k);
	// righe irregolari: a raffiche, e ognuna con la sua forza
	float raffica = 0.35 + 1.1 * nave_rumore(vec2(s.x * 6.0 + nave_moto.w * 0.7, o.x * 3.0 + s.y * 2.0));
	v_a *= mix(raffica * (0.35 + 1.0 * s.z), 1.0, max(ferma, chiaro));
	// vicinissima agli occhi sparisce
	v_a *= smoothstep(0.25, 0.7, dist);
}
void fragment() {
	float ferma = nave_acqua.w;
	float a = smoothstep(0.5, 0.1, abs(v_uv.x - 0.5)) * smoothstep(0.0, 0.3, v_uv.y) * smoothstep(1.0, 0.6, v_uv.y);
	vec2 q = v_uv * 2.0 - 1.0;
	float r2 = dot(q, q);
	float perla = smoothstep(1.0, 0.7, r2) * (0.12 + 0.55 * smoothstep(0.35, 0.95, r2) + 1.6 * smoothstep(0.12, 0.0, length(q - vec2(-0.35, -0.4))));
	a = mix(a, perla, ferma);
	// In calma nessuna luce propria: una goccia porta la luce che ha DIETRO (lo schermo sfocato), quindi si vede davanti a una
	// lampada e al suo alone, mai contro il nero. Le lampade vicine la sfiorano appena; la luna e la direzionale del lampo
	// non la toccano (SalaNave la mette sullo strato 20). Al buio la pioggia è suono, cerchi e schizzi.
	float calma = 1.0 - max(ferma, clamp(nave_lampo * 3.0, 0.0, 1.0));
	vec3 dietro = min(textureLod(schermo, SCREEN_UV, 4.0).rgb, vec3(2.0));
	float chiara = dot(dietro, vec3(0.3, 0.5, 0.2));
	ALBEDO = tinta * mix(0.35, 1.0, max(ferma, clamp(nave_lampo * 3.0, 0.0, 1.0)));
	BACKLIGHT = vec3(1.0);
	EMISSION = tinta * (0.13 * ferma + 1.7 * nave_lampo) + dietro * calma * 2.2 * smoothstep(0.015, 0.12, chiara) + rosa * v_rosa * 1.4;
	ALPHA = a * v_a * 0.85;
}
