// Il liquido nel tubicino della lancia. Il pelo è un piano con la sua normale (la dà ReservoirGauge: la nave che pende, lo
// sciabordio, e lei che lo tira): si vede solo quello che sta sotto. Menisco contro il vetro, più scuro dove è folto, bolle.
// depth_draw_always: con le facce interne disegnate (cull_disabled) e senza profondità scritta, alcuni triangoli interni
// finivano sopra quelli davanti e facevano una scaletta di righe chiare nel liquido.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.32, 0.72, 0.95, 0.88);
uniform vec3 centro = vec3(0.0);                  // un punto del pelo (mondo)
uniform vec3 normale = vec3(0.0, 1.0, 0.0);
uniform float emission_energy = 0.12;
// Opacità minima (il tubicino del serbatoio la alza: si legge meglio sulla lancia).
uniform float opacita_min = 0.0;
uniform float bolle = 0.15;                       // 0-1: salgono di più quando lo sbatti
uniform float tempo = 0.0;

// La profondità schiacciata della lancia in mano (LanceRig.CLIP_VICINO).
uniform float clip_vicino = 0.35;

varying vec3 mondo;
varying vec3 dentro_tubo;

float caso(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dentro_tubo = VERTEX;
}

void fragment() {
	float d = dot(mondo - centro, normale);
	if (d > 0.0) {
		discard;
	}
	// le facce interne sono il pelo visto da sopra: più chiare
	float interno = FRONT_FACING ? 0.0 : 1.0;
	float taglio = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = color.rgb * mix(1.0, 0.20, pow(taglio, 1.35)) * mix(0.30, 1.0, smoothstep(-0.085, 0.0, d));
	float pelo = smoothstep(-0.0065, -0.0005, d);
	c = mix(c, min(color.rgb * 1.3 + 0.10, vec3(1.0)), pelo * 0.75);
	// un filo di torbido che gira piano, come latte nell'acqua
	float velo = sin(dentro_tubo.y * 95.0 + sin(dentro_tubo.x * 120.0 + tempo * 0.7) * 1.6 + tempo * 0.4) * 0.5 + 0.5;
	c *= mix(0.80, 1.12, velo * (1.0 - pelo));
	// bolle rade, tonde, che salgono: due file sfalsate intorno al tubo
	float ang = atan(dentro_tubo.x, dentro_tubo.z) / TAU;
	vec2 g = vec2(ang * 9.0, (dentro_tubo.y - tempo * 0.035) * 46.0);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 id = floor(g);
	vec2 q = fract(g) - 0.5 - (vec2(caso(id + 3.1), caso(id + 9.7)) - 0.5) * 0.5;
	float r = mix(0.10, 0.22, caso(id + 5.3));
	float viva = step(1.0 - 0.32 * bolle, caso(id)) * (1.0 - smoothstep(r * 0.75, r, length(q)));
	c += viva * 0.22 * (1.0 - pelo);
	ALBEDO = mix(c, vec3(0.78, 0.93, 1.0), interno * 0.28);
	ALPHA = max(color.a, opacita_min);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	EMISSION = c * emission_energy * (1.0 + pelo * 1.1 + viva * 0.6);
}
