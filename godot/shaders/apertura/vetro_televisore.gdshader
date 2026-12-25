// Il vetro del televisore che ti hanno trascinato accanto: il punto bianco che muore dopo lo spot, il fosforo che resta un
// momento, poi vetro nero e bombato, con la polvere e l'impronta di una manina.
shader_type spatial;
render_mode cull_disabled;
uniform float punto = 0.0;       // 1 appena spento: la riga che si chiude in un punto; 0 morto
uniform float bagliore = 0.0;    // il fosforo
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float capsula(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
float manina(vec2 p) {
	float d = length(p * vec2(1.0, 0.92)) - 0.30;
	d = min(d, capsula(p, vec2(-0.20, 0.24), vec2(-0.27, 0.56), 0.062));
	d = min(d, capsula(p, vec2(-0.07, 0.28), vec2(-0.09, 0.68), 0.066));
	d = min(d, capsula(p, vec2(0.07, 0.28), vec2(0.09, 0.66), 0.064));
	d = min(d, capsula(p, vec2(0.20, 0.22), vec2(0.27, 0.52), 0.058));
	d = min(d, capsula(p, vec2(0.24, -0.06), vec2(0.50, 0.14), 0.066));
	return d;
}
void fragment() {
	vec2 c = UV - 0.5;
	float bordo = smoothstep(0.80, 0.30, length(c * vec2(1.0, 1.15)));
	float d = manina((UV - vec2(0.68, 0.60)) * vec2(3.5, -2.6) * mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)));
	float mano = smoothstep(0.02, -0.02, d) * (0.45 + 0.55 * vn(UV * 160.0));
	float polvere = vn(UV * vec2(38.0, 30.0)) * 0.6 + vn(UV * 210.0) * 0.4;
	ALBEDO = vec3(0.010, 0.012, 0.012) + vec3(0.050, 0.052, 0.050) * polvere * 0.6 + vec3(0.16) * mano;
	ROUGHNESS = 0.07 + 0.22 * polvere + 0.35 * mano;
	SPECULAR = 0.7;
	// la riga si accorcia e diventa un punto
	float largo = mix(0.004, 0.46, smoothstep(0.55, 1.0, punto));
	float alto = mix(0.004, 0.010, punto);
	float riga = exp(-max(abs(c.x) - largo, 0.0) * max(abs(c.x) - largo, 0.0) / 0.000036) * exp(-c.y * c.y / (alto * alto)) * smoothstep(0.0, 0.12, punto);
	float alone = exp(-length(c * vec2(0.8, 1.6)) * 9.0) * punto;
	EMISSION = vec3(0.86, 0.96, 1.0) * (riga * 7.0 + alone * 0.6) + vec3(0.10, 0.17, 0.16) * bagliore * bordo * (0.8 + 0.2 * vn(UV * 90.0));
}
