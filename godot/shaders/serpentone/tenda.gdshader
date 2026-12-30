// La tenda a strisce di gomma dei sipari: le strisce si piegano in avanti quando passi (apre 0-1) e ricadono sbattendo.
// Mesh: un piano di strisce, UV.x = quale striscia (0-1), UV.y = 0 in alto 1 in basso, UV2.x = numero della striscia.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float apre = 0.0;
uniform float tempo_da = 10.0;           // secondi da quando sei passato
uniform vec3 colore : source_color = vec3(0.055, 0.07, 0.06);
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
varying float alt;
// (il tempo passa da una funzione: letto dentro vertex(), o dentro fragment() con lo scarto, il motore crede che cambi anche l'ombra e rifa' a
// ogni fotogramma quelle di tutte le lampade vicine)
float adesso() { return TIME; }
void vertex() {
	float k = UV2.x;
	float b = apre * 1.35 + 0.05 * sin(adesso() * 1.1 + k * 2.4) + exp(-tempo_da * 2.2) * 0.5 * sin(tempo_da * 11.0 + k * 1.7) * step(0.0, tempo_da);
	float y = UV.y;
	float a = b * y;
	float L = UV2.y;
	// ruota intorno al bordo alto, sempre piu' verso la punta
	VERTEX.z += -sin(a) * y * L;
	VERTEX.y += (1.0 - cos(a)) * y * L;
	alt = y;
}
void fragment() {
	float n = texture(rumore, vec2(UV.x * 3.0, UV.y * 0.7)).r;
	ALBEDO = colore * mix(0.5, 1.4, n) * mix(1.0, 0.75, alt);
	ROUGHNESS = mix(0.18, 0.5, n);
	SPECULAR = 0.6;
	BACKLIGHT = vec3(0.10, 0.11, 0.08);
}
