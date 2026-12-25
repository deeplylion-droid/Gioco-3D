shader_type spatial;
render_mode cull_back;
// La treccia che pende dal buio della torre: capelli rossi bagnati di pioggia. Quando sale si raccoglie sotto il ferro (taglio, quota del mondo).
uniform vec3 tinta : source_color = vec3(0.72, 0.085, 0.022);
uniform float taglio = 100.0;
float r1(float x) { return fract(sin(x * 91.7) * 43758.5453); }
float n1(float x) { float i = floor(x); return mix(r1(i), r1(i + 1.0), smoothstep(0.0, 1.0, x - i)); }
void vertex() { VERTEX.y -= max((MODEL_MATRIX * vec4(VERTEX, 1.0)).y - taglio, 0.0); }
void fragment() {
	// (UV.x attorno alla ciocca, UV.y lungo)
	float f = n1(UV.x * 90.0 + 2.5 * sin(UV.y * 9.0)) * 0.6 + n1(UV.x * 37.0 + 1.3 * sin(UV.y * 4.0)) * 0.4;
	ALBEDO = tinta * (0.30 + 1.0 * f);
	ROUGHNESS = 0.34 + 0.25 * f;
	SPECULAR = 0.55;
	EMISSION = ALBEDO * 0.035;     // (un filo di luce del temporale che passa fra i capelli: nel nero resta un rosso)
	NORMAL = normalize(NORMAL + TANGENT * (f - 0.5) * 0.22);
	ANISOTROPY = 0.6;
}
