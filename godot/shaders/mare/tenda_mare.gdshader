shader_type spatial;
// Il mare che entra di traverso dal vetro rotto: un getto pieno, bianco, che si sfrangia. UV.x lungo il getto (0 il vetro, 1 dove
// cade), UV.y di traverso.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float quanto = 0.0;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 rosa = vec3(1.0, 0.45, 0.62);
void vertex() {
	float t = TIME;
	VERTEX += NORMAL * (nave_rumore(vec2(UV.x * 3.0 - t * 4.0, UV.y * 4.0 + 3.0)) - 0.5) * (0.15 + 0.75 * UV.x);
}
void fragment() {
	float t = TIME;
	// l'acqua accelera cadendo: il disegno si allunga
	float corre = UV.x * (3.4 - 1.2 * UV.x) - t * 3.6;
	float storto = nave_fbm3(vec2(corre * 0.8, UV.y * 3.0)) - 0.5;
	float masse = nave_fbm3(vec2(corre * 1.3, UV.y * 4.5 + storto * 2.6));
	float fili = nave_rumore(vec2(corre * 2.2, UV.y * 17.0 + storto * 7.0));
	float gocce = nave_rumore(vec2(corre * 11.0, UV.y * 38.0 + storto * 5.0));
	float f = masse * 0.55 + fili * 0.27 + gocce * 0.18;
	float y = UV.y + storto * 0.34 * (0.3 + UV.x);
	float bordo = smoothstep(0.0, 0.20, y) * smoothstep(1.0, 0.80, y);
	float testa = smoothstep(quanto * 1.35, quanto * 1.35 - 0.30, UV.x + (masse - 0.5) * 0.3);
	float schiuma = smoothstep(0.40, 0.66, f + 0.12 * UV.x);
	float volume = 0.35 + 0.65 * smoothstep(0.25, 0.75, fili * 0.6 + gocce * 0.4);
	vec3 c = mix(vec3(0.07, 0.22, 0.23), vec3(0.86, 0.95, 0.95), schiuma);
	ALBEDO = c;
	EMISSION = c * mix(vec3(0.16, 0.26, 0.27), rosa * 0.34, UV.x * UV.x) * (0.35 + 1.05 * schiuma) * volume;
	ROUGHNESS = 0.45;
	// dove tocca l'acqua o la banchina si sfa in schiuma: niente taglio dritto
	vec4 dietro = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(profondita, SCREEN_UV).r, 1.0);
	float vicino = (VERTEX.z - dietro.z / dietro.w);
	float tocca = smoothstep(0.0, 0.55, vicino + (gocce - 0.5) * 0.30);
	float pieno = smoothstep(0.15, 0.38, f + 0.30 * bordo - 0.10 * UV.x);
	ALPHA = clamp(pieno * smoothstep(0.02, 0.5, bordo) * testa * smoothstep(1.02, 0.72, UV.x + gocce * 0.16) * tocca, 0.0, 0.96);
}
