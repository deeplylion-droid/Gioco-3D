shader_type spatial;
// L'acqua che torna: un nastro lungo la gola e il canale. Il fronte corre (fronte, in metri lungo la strada), alto e schiumoso;
// dietro resta il pelo. UV.x attraverso (0..1), UV.y in metri lungo la strada.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled, shadows_disabled;
#include "res://assets/rapide/shader/cielo_rapide.gdshaderinc"
uniform float fronte = -5.0;
uniform float alto = 1.1;
uniform float rosa = 0.0;
uniform float corsa = 3.0;
uniform vec3 lampada = vec3(0.15, 0.018, 0.004);      // il rosso del cratere sull'acqua
varying float dietro; varying vec2 uvm; varying vec3 v_r;
void vertex() {
	float d = fronte - UV.y; dietro = d; uvm = UV; float c = 1.0 - pow(abs(UV.x - 0.5) * 2.0, 4.0) * 0.4;
	float cresta = alto * exp(-pow((d - 0.7) / (d > 0.7 ? 1.6 : 0.45), 2.0)) * c;
	float mosso = 0.04 * sin(UV.y * 3.1 - TIME * corsa * 2.4 + sin(UV.x * 7.0)) + 0.03 * sin(UV.y * 5.7 + UV.x * 9.0 - TIME * corsa * 3.3);
	VERTEX.y += d < -0.3 ? -1.6 : cresta + mosso * smoothstep(0.0, 1.5, d);
	v_r = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - rap_origine;
}
void fragment() {
	if (dietro < -0.25) discard;
	vec2 p = vec2(uvm.x * 3.2, uvm.y - TIME * corsa);
	float s = fbm(vec2(p.x * 1.6, p.y * 0.9)) * 0.6 + fbm(vec2(p.x * 5.0, p.y * 2.4)) * 0.4;
	float bordo = smoothstep(0.32, 0.5, abs(uvm.x - 0.5)); float cresta = exp(-pow((dietro - 0.4) / 0.8, 2.0));
	float schiuma = smoothstep(0.60 - 0.30 * cresta - 0.14 * bordo, 0.72 - 0.2 * cresta, s);
	vec3 n = normalize(vec3((vn(p * vec2(2.0, 1.2)) - 0.5) * 0.9, 1.0, (vn(p * vec2(2.0, 1.2) + 7.0) - 0.5) * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = vec3(0.002, 0.006, 0.007) + lampada * fr * smoothstep(0.42, 0.66, s) * 0.55 + vec3(1.0, 0.17, 0.52) * rosa * (0.03 + 0.26 * exp(-abs(dietro - 1.4) * 0.35)) * (0.4 + s);
	ALBEDO = mix(vec3(0.0), vec3(0.26, 0.275, 0.28), schiuma); ROUGHNESS = mix(0.15, 0.9, schiuma); EMISSION = c * (1.0 - 0.75 * schiuma);
	ALPHA = mix(0.93, 1.0, schiuma);
}
