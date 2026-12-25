// Il televisore che si spegne, riflesso sul pavimento bagnato: un foglio a filo di terra. Per ogni punto si rimbalza lo sguardo
// sul velo d'acqua (appena mosso) e si guarda dove tocca lo schermo. Vale per tutti i preset, non costa una sonda.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/apertura/tubo_catodico.gdshaderinc"
uniform vec3 centro;       // il centro dello schermo (mondo)
uniform vec3 asse_x;       // mezza larghezza, verso destra
uniform vec3 asse_y;       // mezza altezza, verso l'alto
uniform sampler2D onde : hint_default_black, repeat_enable, filter_linear_mipmap;
varying vec3 mondo;
void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 a = texture(onde, mondo.xz * 1.9 + vec2(TIME * 0.010, 0.0)).rg - 0.5;
	vec2 b = texture(onde, mondo.xz * 4.3 - vec2(0.0, TIME * 0.016)).rg - 0.5;
	vec3 n = normalize(vec3((a.x + b.x * 0.6) * 0.062, 1.0, (a.y + b.y * 0.6) * 0.062));
	vec3 v = normalize(mondo - CAMERA_POSITION_WORLD);
	vec3 r = reflect(v, n);
	vec3 fuori = normalize(cross(asse_x, asse_y));
	float s = dot(centro - mondo, fuori) / min(dot(r, fuori), -0.0001);
	vec3 h = mondo + r * s - centro;
	vec2 uv = vec2(0.5 + 0.5 * dot(h, asse_x) / dot(asse_x, asse_x), 0.5 - 0.5 * dot(h, asse_y) / dot(asse_y, asse_y));
	float fresnel = 0.10 + 0.90 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0);
	float bagnato = smoothstep(0.30, 0.55, texture(onde, mondo.xz * 0.55).b + 0.18);
	vec2 bordo = smoothstep(vec2(0.0), vec2(0.16), UV) * smoothstep(vec2(0.0), vec2(0.16), 1.0 - UV);
	ALBEDO = tubo(uv, 0.03) * fresnel * mix(0.35, 1.0, bagnato) * bordo.x * bordo.y * step(0.0, s) * 0.85;
}
