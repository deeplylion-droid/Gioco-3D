// Il telo dietro i teatrini della giostra (ScenaGiostra): un lenzuolo teso coi suoi rattoppi, acceso da dietro. Davanti le
// sagome sono nere. Spento è stoffa scura.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 calda : source_color = vec3(1.0, 0.58, 0.20);
uniform vec3 bordo : source_color = vec3(0.75, 0.13, 0.03);
uniform vec3 stoffa : source_color = vec3(0.10, 0.085, 0.07);
uniform float energia = 1.6;
/** Dove sta la lampada dietro il telo (uv). */
uniform vec2 lampada = vec2(0.5, 0.62);
uniform float forza = 0.0;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = texture(rumore, UV * vec2(1.6, 0.9)).r;
	float n2 = texture(rumore, UV * vec2(9.0, 1.1) + 0.3).r;
	float pieghe = 0.72 + 0.5 * n2;
	vec2 d = (UV - lampada) * vec2(1.55, 1.0);
	float r = length(d);
	float luce = exp(-r * r * 7.0) * 1.35 + exp(-r * r * 1.7) * 0.42;
	// le cuciture dei lenzuoli, più scure
	vec2 q = abs(fract(UV * vec2(4.0, 3.0) + vec2(n * 0.02, 0.0)) - 0.5);
	float cucito = 1.0 - 0.45 * smoothstep(0.488, 0.497, max(q.x, q.y));
	float macchie = 0.75 + 0.35 * smoothstep(0.35, 0.7, n);
	ALBEDO = stoffa * pieghe;
	ROUGHNESS = 1.0;
	EMISSION = mix(bordo, calda, clamp(luce * 1.1, 0.0, 1.0)) * luce * pieghe * macchie * cucito * energia * forza;
}
