// L'acqua della piscina a onde: una sola onda lunga per ogni respiro, da sud (muro) a nord (spiaggia).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 nero : source_color = vec3(0.010, 0.018, 0.022);
uniform vec3 rosa : source_color = vec3(1.0, 0.36, 0.72);
uniform float fase = 0.0;       // 0 parte dal muro, 0.62 frange sulla riva
uniform float altezza = 0.22;
uniform float rosa_e = 0.0;     // si accende solo se lei è in quest'acqua
uniform float z_sud = 5.0;
uniform float z_nord = -13.0;
uniform float tempo = 0.0;
varying vec3 wp;
varying float cr;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float zc = mix(z_sud + 1.0, z_nord, clamp(fase / 0.62, 0.0, 1.0));
	float largo = mix(1.9, 0.9, smoothstep(-4.0, -12.0, zc));
	float d = (wp.z - zc) / largo;
	float c = exp(-d * d);
	float amp = altezza * mix(1.0, 1.7, smoothstep(-5.0, -11.5, zc));
	float rip = (n2(wp.xz * 1.7 + tempo * 0.6) + 0.5 * n2(wp.xz * 4.1 - tempo * 0.9)) * 0.03;
	VERTEX.y += c * amp + rip;
	float dz = -2.0 * d / largo * c * amp;
	NORMAL = normalize(vec3(0.0, 1.0, -dz));
	cr = c;
}
void fragment() {
	float e = 0.06;
	float a = n2(wp.xz * 3.2 + tempo * 0.7); float bx = n2((wp.xz + vec2(e, 0.0)) * 3.2 + tempo * 0.7); float bz = n2((wp.xz + vec2(0.0, e)) * 3.2 + tempo * 0.7);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - bx) * 0.9, 0.0, (a - bz) * 0.9, 0.0)).xyz);
	float schiuma = smoothstep(0.72, 1.0, cr + 0.25 * (n2(wp.xz * 9.0) - 0.5)) * smoothstep(0.35, 0.65, n2(wp.xz * 14.0));
	ALBEDO = mix(nero, vec3(0.75), schiuma * 0.8);
	ROUGHNESS = mix(0.05, 0.6, schiuma);
	SPECULAR = 0.6;
	EMISSION = rosa * rosa_e * (pow(cr, 2.0) * 1.0 + 0.10 * n2(wp.xz * 0.8 + tempo * 0.2) + schiuma * 1.2);
}
