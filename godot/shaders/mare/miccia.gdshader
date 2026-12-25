shader_type spatial;
// Lei che corre sott'acqua nel canale: un punto rosa con la scia, visto da sopra il pelo. UV.y: 0 la coda, 1 davanti.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform float quanto = 0.0;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	float t = TIME;
	vec2 q = vec2((UV.x - 0.5) * 7.4, (UV.y - 0.82) * 11.0);
	q.x += (nave_rumore(wp.xz * 1.7 + t * 1.3) - 0.5) * 0.9;
	float testa = exp(-dot(q, q) * 0.75);
	float scia = exp(-q.x * q.x * 1.6) * smoothstep(0.0, 0.82, UV.y) * step(q.y, 0.0) * 0.35;
	float onde = 0.65 + 0.5 * nave_rumore(wp.xz * 6.0 - t * 2.0);
	vec3 c = mix(vec3(1.0, 0.16, 0.40), vec3(1.0, 0.62, 0.72), testa * testa);
	ALBEDO = c * (testa * 1.1 + scia) * onde * quanto;
}
