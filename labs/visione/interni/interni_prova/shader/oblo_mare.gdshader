shader_type spatial;
render_mode unshaded, cull_back;
// Il mare dietro il vetro: cielo e lampo sopra il pelo, acqua verde sotto. Tutto nello shader.
#include "res://shader/rumore.gdshaderinc"
uniform float pelo = 0.0;       // quota del mare rispetto al centro dell'oblo' (m)
uniform float lampo = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = (UV - 0.5) * 0.45; q.y = -q.y;
	vec3 vd = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec2 par = vec2(vd.x, vd.y) / max(abs(vd.z), 0.25);
	vec2 far = q + par * 1.4;
	float t = TIME;
	float cresta = pelo + 0.03 * sin(q.x * 11.0 + t * 1.7) + 0.02 * (vn(vec2(q.x * 20.0, t)) - 0.5);
	float nubi = fbm(far * vec2(1.2, 2.2) + vec2(t * 0.03, 0.0));
	vec3 cielo = mix(vec3(0.010, 0.016, 0.030), vec3(0.05, 0.075, 0.12), nubi) * (1.0 + lampo * 14.0 * smoothstep(0.35, 0.8, nubi));
	vec3 mare = mix(vec3(0.004, 0.022, 0.020), vec3(0.018, 0.085, 0.070), fbm(far * 2.0 + vec2(0.0, t * 0.2)) * smoothstep(-0.6, 0.1, q.y - cresta + 0.3)) * (1.0 + lampo * 3.0);
	float bolle = smoothstep(0.80, 0.86, vn(vec2(q.x * 60.0, q.y * 60.0 - t * 5.0)));
	mare += vec3(0.05, 0.09, 0.08) * bolle * smoothstep(0.25, 0.0, cresta - q.y);
	float sopra = smoothstep(-0.004, 0.004, q.y - cresta);
	vec3 c = mix(mare, cielo, sopra);
	c += vec3(0.10, 0.13, 0.14) * exp(-pow((q.y - cresta) / 0.010, 2.0)) * (0.5 + lampo);
	float r = length(UV - 0.5) * 2.0;
	c *= smoothstep(1.02, 0.80, r);
	float gocce = smoothstep(0.72, 0.80, vn(vec2(q.x * 90.0, q.y * 34.0 + t * 0.8))) * sopra;
	c += vec3(0.04, 0.05, 0.06) * gocce;
	ALBEDO = c * 2.2;
}
