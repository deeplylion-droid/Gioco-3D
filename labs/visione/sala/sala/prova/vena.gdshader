// Il tubo dello scivolo: vetroresina colorata che di notte lascia passare la luce di lei dall'interno.
// UV.x = metri lungo il tubo, UV.y = 0..1 intorno (0 = fondo): TubeBuilder.build_tube.
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform vec3 tinta : source_color = vec3(0.45, 0.07, 0.06);
uniform vec3 rosa : source_color = vec3(1.0, 0.30, 0.66);
uniform vec3 cuore : source_color = vec3(1.0, 0.78, 0.88);
uniform float luce_s = -100.0;    // dove sta lei nel tubo (m)
uniform float luce_larga = 1.5;
uniform float luce_energia = 0.0;
uniform float acqua = 0.0;        // 0 asciutto, 1 l'acqua scorre: filo rosa sul fondo del tubo
uniform float giunto = 3.0;       // un collare opaco ogni tanti metri
uniform float tempo = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float g = abs(fract(u / giunto + 0.5) - 0.5) * giunto;          // metri dal collare più vicino
	float collare = 1.0 - smoothstep(0.07, 0.09, g);
	float sporco = 0.6 + 0.4 * n2(vec2(u * 1.3, v * 9.0));
	float x = u - luce_s;                                             // davanti a lei positivo
	float alone = exp(-pow(x / luce_larga, 2.0)) + 0.45 * exp(-abs(x) / (luce_larga * 2.6)) * step(x, 0.0);
	// la sua sagoma: corpo scuro contro la parete, i tentacoli dietro come strisce
	float lato = abs(fract(v + 0.5) - 0.5) * 2.0;                      // 0 fondo, 1 cima
	float corpo = exp(-pow((x + 0.1) / 0.55, 2.0)) * smoothstep(0.75, 0.25, lato);
	float strisce = smoothstep(0.52, 0.75, n2(vec2(v * 26.0, u * 0.7 - tempo * 1.4))) * smoothstep(0.2, -0.6, x) * smoothstep(-4.0, -0.5, x);
	float ombra = clamp(corpo * 0.85 + strisce * 0.6, 0.0, 0.92);
	float filo = acqua * smoothstep(0.42, 0.05, lato) * (0.5 + 0.5 * n2(vec2(u * 2.0 - tempo * 6.0, v * 14.0)));
	ALBEDO = tinta * sporco * mix(1.0, 0.35, collare);
	ROUGHNESS = 0.32;
	SPECULAR = 0.5;
	vec3 dentro = mix(rosa, cuore, clamp(alone, 0.0, 1.0) * 0.6) * mix(vec3(1.0), tinta * 2.0 + 0.25, 0.35);
	EMISSION = (1.0 - collare) * (dentro * alone * (1.0 - ombra) * luce_energia * sporco + rosa * filo * 0.10);
}
