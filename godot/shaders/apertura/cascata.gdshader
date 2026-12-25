// Il mare che entra da una lastra rotta: un getto che si sfilaccia cadendo. Il tempo lo scrive Traversata.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float forza = 0.0;       // 0 chiusa, 1 piena
uniform float cade = 1.0;        // fin dove è arrivata la testa del getto (0 in alto, 1 a terra)
uniform float stacco = 0.0;      // da dove comincia ancora (quando si spezza dall'alto)
uniform float tempo = 0.0;
uniform float seme = 0.0;
uniform float fuori = 1.0;       // 0 il cuore del getto, 1 il velo che si sfilaccia, 2 gli spruzzi larghi
uniform vec3 colore_luce : source_color = vec3(0.42, 0.95, 0.86);
uniform float rada = 0.0;        // 0 piena, 1 sfilacciata: fili staccati che si rompono in gocce
uniform float storta = 0.3;      // di quanto si piega cadendo (m)
uniform float lei = 0.0;          // quanta luce di lei c'è dentro
uniform float battito_giu = -1.0; // dove sta il colpo di luce lungo la colonna (0 in alto, 1 in basso)
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);
float quad(float x) { return x * x; }
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
// rumore che si richiude intorno al cilindro (x ha periodo "per")
float vn(vec2 p, float per) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, per), x1 = mod(i.x + 1.0, per);
	return mix(mix(h2(vec2(x0, i.y)), h2(vec2(x1, i.y)), f.x), mix(h2(vec2(x0, i.y + 1.0)), h2(vec2(x1, i.y + 1.0)), f.x), f.y);
}
void vertex() {
	float giu = UV.y;
	float corsa = sqrt(giu + 0.02) * 7.0 - tempo * 2.4;
	float n = vn(vec2(UV.x * 7.0, corsa + seme), 7.0) * 0.6 + vn(vec2(UV.x * 15.0, corsa * 2.3 + seme), 15.0) * 0.4;
	float largo = mix(1.0, 1.0 + 1.5 * pow(giu, 1.5), clamp(fuori, 0.0, 1.0)) + 1.5 * max(fuori - 1.0, 0.0) * giu;
	VERTEX.xz *= (0.35 + 1.25 * n) * largo;
	VERTEX.xz += vec2(sin(seme * 5.1), cos(seme * 3.7)) * storta * giu * giu;
	VERTEX.xz += vec2(sin(giu * 3.4 - tempo * 1.3 + seme), cos(giu * 2.7 - tempo * 1.1 + seme)) * 0.22 * giu;
}
void fragment() {
	float giu = UV.y;
	// l'acqua accelera: la trama si allunga scendendo
	float corsa = sqrt(giu + 0.02) * 9.0 - tempo * 3.2;
	float fili = vn(vec2(UV.x * 14.0, corsa * 0.7 + seme), 14.0) * 0.45 + vn(vec2(UV.x * 37.0, corsa * 1.7 + seme * 2.0), 37.0) * 0.35
			+ vn(vec2(UV.x * 90.0, corsa * 5.0 + seme), 90.0) * 0.20;
	float soglia = 0.30 + (0.10 + 0.22 * giu) * fuori + rada * (0.06 + 0.24 * giu);
	// più è rada, prima si spezza in tratti
	float tratti = smoothstep(0.25, 0.60, vn(vec2(UV.x * 9.0, sqrt(giu + 0.02) * 16.0 - tempo * 4.1 + seme), 9.0) + 1.0 - rada * smoothstep(0.15, 0.8, giu));
	float vuoti = smoothstep(soglia, soglia + 0.34, fili);
	float c = abs(dot(NORMAL, VIEW));
	float bordo = smoothstep(0.0, 0.75, c);
	float testa = smoothstep(cade + 0.02, cade - 0.06, giu + (fili - 0.5) * 0.25) * smoothstep(stacco - 0.06, stacco + 0.05, giu + (fili - 0.5) * 0.30);
	float bianca = vuoti * (0.30 + 0.70 * smoothstep(0.1, 0.9, giu));
	ALBEDO = mix(vec3(0.12, 0.30, 0.32), vec3(0.70, 0.85, 0.86), bianca);
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
	BACKLIGHT = vec3(0.10, 0.16, 0.16);
	float velo = fuori < 0.5 ? 0.25 + 0.75 * vuoti : vuoti * (fuori < 1.5 ? 0.75 : 0.40);
	// addosso alla camera sfuma: dentro la colonna non si resta davanti a un muro bianco
	velo *= smoothstep(0.4, 3.0, -VERTEX.z) * tratti;
	ALPHA = clamp(velo * forza * bordo * testa, 0.0, 1.0);
	// la luce che scende dal vetro ci corre dentro, più forte in alto
	EMISSION = colore_luce * forza * (0.02 + 0.30 * vuoti * vuoti) * (0.12 + 0.88 * exp(-giu * 2.6));
	float colpo = exp(-quad((giu - battito_giu) / 0.13));
	EMISSION += colore_lei * lei * (0.16 + 0.55 * vuoti + 3.2 * colpo * (0.4 + vuoti));
}
