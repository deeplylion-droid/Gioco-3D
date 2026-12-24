shader_type spatial;
// La neve marina: grani che scendono piano fuori dal vetro, attorno a chi guarda. Mai dentro il tunnel.
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "mare_comune.gdshaderinc"
uniform vec3 riquadro = vec3(44.0, 26.0, 44.0);
// l'asse del tunnel vicino alla camera: punto, direzione, curva
uniform vec3 asse_p = vec3(0.0);
uniform vec3 asse_d = vec3(0.0, 0.0, 1.0);
uniform vec3 asse_k = vec3(0.0);
varying vec3 luce;
void vertex() {
	vec3 o = CAMERA_POSITION_WORLD;
	float t = nave_moto.w;
	vec4 c = INSTANCE_CUSTOM;
	vec3 base = c.xyz * riquadro;
	base += vec3(sin(t * 0.13 + c.w * 40.0) * 0.6 + nave_giu.x * 6.0, -t * (0.05 + 0.09 * c.w), cos(t * 0.11 + c.w * 23.0) * 0.6);
	vec3 p = o + mod(base - o, riquadro) - riquadro * 0.5;
	vec3 v = p - asse_p;
	float s = dot(v, asse_d);
	vec3 a = asse_p + asse_d * s + asse_k * s * s * 0.5;
	float lato = length(p.xz - a.xz);
	float fuori = (lato > 6.9 || p.y > -21.9 || p.y < -31.8) ? 1.0 : 0.0;
	float dist = length(p - o);
	float g = (0.008 + 0.014 * fract(c.w * 17.0)) * (1.0 + dist * 0.035);
	vec4 vp = VIEW_MATRIX * vec4(p, 1.0);
	vp.xy += VERTEX.xy * g * 2.0 * fuori;
	VERTEX = vp.xyz;
	POSITION = PROJECTION_MATRIX * vp;
	luce = (mare_arriva(p) * 0.34 + vec3(0.002, 0.005, 0.006)) * mare_resta(dist) * (0.35 + 0.65 * fract(c.w * 7.0));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = luce * smoothstep(1.0, 0.2, r);
}
