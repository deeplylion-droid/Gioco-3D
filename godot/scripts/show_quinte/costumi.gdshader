shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// I costumi appesi (nastri, strisce di plastica): pendono dalla sbarra, dondolano con la nave, si aprono intorno a chi
// passa e al getto, e tornano su con un rimbalzo. COLOR/INSTANCE_CUSTOM: x fase, y lunghezza, z tinta, w quanto e' largo.
uniform vec3 chi = vec3(0.0, -99.0, 0.0);      // il giocatore (mondo)
uniform vec3 prima = vec3(0.0, -99.0, 0.0);    // dov'era un attimo fa: il rimbalzo
uniform float apri = 0.62;
uniform float pende = 0.0;                     // radianti, lungo la sbarra
uniform float scosta = 0.0;                    // il varco aperto a mano (camerino): 0-1
uniform vec3 varco = vec3(0.0);                // centro del varco (mondo)
uniform vec3 lungo = vec3(1.0, 0.0, 0.0);      // la direzione della sbarra
varying float v_giu;
varying float v_tinta;
varying vec2 v_uv;
vec2 spingi(vec2 p, vec3 da, float r) {
	vec2 d = p - da.xz;
	float l = length(d) + 1e-4;
	return d / l * r * pow(clamp(1.0 - l / (r * 1.55), 0.0, 1.0), 0.7);
}
void vertex() {
	float giu = -VERTEX.y;                     // 0 alla sbarra, 1 in fondo (la striscia e' alta 1)
	float alto = INSTANCE_CUSTOM.y;
	v_giu = giu;
	v_tinta = INSTANCE_CUSTOM.z;
	v_uv = UV;
	float fase = INSTANCE_CUSTOM.x * 6.283;
	vec3 v = VERTEX;
	v.x *= INSTANCE_CUSTOM.w * (1.0 - 0.35 * giu * step(INSTANCE_CUSTOM.w, 0.08));
	v.y *= alto;
	float att = giu * alto;
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	// un nastro si avvita
	// (quelli larghi pendono quasi piatti: avvitandosi si attraverserebbero l'uno con l'altro)
	float av = sin(fase + giu * 5.0) * 0.9 * giu * mix(1.0, 0.10, step(0.15, INSTANCE_CUSTOM.w));
	vec3 lato = w - vec3(o.x, w.y, o.z);
	lato.xz = mat2(vec2(cos(av), sin(av)), vec2(-sin(av), cos(av))) * lato.xz;
	w.xz = o.xz + lato.xz;
	w += lungo * (sin(pende) * att + 0.018 * att * sin(TIME * 1.1 + fase + giu * 2.0));
	w.z += 0.012 * att * sin(TIME * 0.8 + fase * 1.7 + giu * 3.0);
	float peso = smoothstep(0.05, 0.55, giu);
	w.xz += spingi(w.xz, chi, apri) * peso * step(abs(o.y - 1.3 - chi.y), 2.5);
	w.xz += spingi(w.xz, prima, apri * 0.45) * peso * sin(TIME * 7.0 + fase) * 0.35 * step(abs(o.y - 1.3 - chi.y), 2.5);
	// (dal gancio del nastro, non dal vertice: se no la striscia in mezzo si tende da un lato all'altro del varco)
	float dv = dot(o - varco, lungo);
	w += lungo * sign(dv + 0.001) * scosta * 0.62 * smoothstep(0.75, 0.0, abs(dv));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec3 a = mix(vec3(0.42, 0.02, 0.18), vec3(0.62, 0.20, 0.34), v_tinta);
	if (v_tinta > 0.93) { a = vec3(0.60, 0.52, 0.40); }
	a *= 0.75 + 0.35 * sin(v_uv.x * 3.14);
	a *= mix(1.0, 0.55, smoothstep(0.55, 1.0, v_giu));
	// la plastica e' piegata da anni: grinze lungo la caduta, trasversali dove stava la gruccia
	float g1 = sin(v_uv.x * 17.0 + 2.6 * sin(v_giu * 5.0 + v_tinta * 20.0));
	float g2 = sin(v_uv.x * 41.0 - v_giu * 9.0 + v_tinta * 31.0);
	NORMAL = normalize(NORMAL + vec3(g1 * 0.42 + g2 * 0.16, 0.10 * sin(v_giu * 60.0 + g1), 0.0));
	a *= 0.72 + 0.28 * g1 * g1;
	ALBEDO = a;
	ROUGHNESS = mix(0.45, 0.10, smoothstep(0.4, 1.0, v_giu));
	SPECULAR = 0.6;
	BACKLIGHT = a * 0.35;
}
