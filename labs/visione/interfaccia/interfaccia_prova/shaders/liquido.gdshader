// Il tubicino della lancia (al posto di shaders/liquid_fill.gdshader): il pelo e un piano con la sua normale, non piu
// solo una quota. La normale la da il codice: gravita, rollio, scossoni e lei che lo tira. Menisco, bolle, assorbimento.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;
uniform vec4 color : source_color = vec4(0.32, 0.72, 0.95, 0.88);
uniform vec3 centro = vec3(0.0);          // un punto del pelo (mondo)
uniform vec3 normale = vec3(0.0, 1.0, 0.0);
uniform float raggio = 0.0234;
uniform float emission_energy = 0.15;
uniform float opacita_min = 0.97;
uniform float bolle = 0.0;                // 0..1: sale con la paura
uniform float tempo = 0.0;
varying vec3 w;
float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = dot(w - centro, normale);
	// il menisco: contro il vetro il liquido risale di 2 mm
	if (d > 0.002) discard;
	float dentro = FRONT_FACING ? 0.0 : 1.0;
	// piu denso guardando di taglio (assorbimento), piu chiaro al pelo
	float taglio = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = color.rgb * mix(1.0, 0.42, pow(taglio, 1.5));
	float pelo = smoothstep(-0.010, 0.0, d);
	c = mix(c, color.rgb * 1.25 + 0.10, pelo * 0.65);
	// bolle che salgono lungo la normale
	vec2 cella = vec2(atan(w.x - centro.x, w.z - centro.z) * 5.0, (d + tempo * -0.05) * 90.0);
	vec2 f = fract(cella) - 0.5;
	float b = step(1.0 - 0.45 * bolle, h1(floor(cella))) * smoothstep(0.28, 0.16, length(f)) ;
	c += b * 0.35;
	ALBEDO = mix(c, vec3(0.80, 0.94, 1.0), dentro * 0.30);
	ALPHA = max(color.a, opacita_min);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	EMISSION = c * emission_energy * (1.0 + pelo * 1.2 + b);
}
