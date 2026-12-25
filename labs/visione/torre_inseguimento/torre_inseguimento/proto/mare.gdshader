// Il mare sotto l'anello: cinque onde di Gerstner, schiuma sulle creste, e per mezzo secondo l'occhio.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float lampo = 0.0;
uniform float apre = 0.0;                      // 0 chiuso, 1 aperto
uniform vec2 occhio = vec2(0.0);               // x, z nel mondo
uniform vec2 guarda = vec2(0.0);               // dove guarda la pupilla (m)
uniform float raggio = 34.0;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
varying vec3 w; varying float cresta;
const vec4 O[5] = vec4[](vec4(0.8,0.6,120.0,2.6), vec4(0.95,-0.3,73.0,1.5), vec4(0.3,0.95,41.0,0.9), vec4(0.7,0.7,23.0,0.45), vec4(-0.4,0.9,11.0,0.2));
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 q = p; vec3 n = vec3(0.0, 1.0, 0.0); cresta = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 d = normalize(O[i].xy); float k = TAU / O[i].z; float a = O[i].w; float f = k * dot(d, p.xz) - sqrt(9.8 * k) * TIME;
		q.xz += d * a * 0.75 * cos(f); q.y += a * sin(f); n.xz -= d * k * a * cos(f); cresta += a * sin(f);
	}
	w = q; VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz; NORMAL = normalize(n);
}
void fragment() {
	vec2 u = w.xz;
	float a = texture(rumore, u * 0.021 + TIME * 0.012).r, b2 = texture(rumore, u * 0.057 - TIME * 0.02).r;
	vec3 nm = normalize(vec3((a - 0.5) * 1.6, 1.0, (b2 - 0.5) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(nm + vec3(0.0, 0.6, 0.0)), 0.0)).xyz * 0.6 + NORMAL * 0.4);
	float sch = smoothstep(1.7, 4.2, cresta + (a - 0.5) * 5.0) * smoothstep(0.42, 0.66, b2);
	ALBEDO = mix(vec3(0.004, 0.012, 0.018), vec3(0.55, 0.62, 0.66), sch);
	ROUGHNESS = mix(0.12, 0.7, sch); SPECULAR = 0.5;
	// l'occhio: sotto il pelo, mosso dalle onde. Tondo come il suo, con la palpebra sola che si alza (come nelle bambole)
	vec2 p = u - occhio + (vec2(a, b2) - 0.5) * 5.0 + NORMAL.xz * 2.0;
	float r = length(p); float ang = atan(p.y, p.x); vec2 pp = p - guarda;
	float fibre = texture(rumore, vec2(ang * 2.2, r * 0.008)).r;
	float pup = smoothstep(raggio * 0.36, raggio * 0.40, length(pp));
	float ir = smoothstep(raggio, raggio * 0.95, length(p - guarda * 0.6));
	float bordo = smoothstep(raggio * 0.78, raggio * 0.98, length(p - guarda * 0.6));
	float scl = smoothstep(raggio * 1.62, raggio * 1.45, r);
	float vene = smoothstep(0.60, 0.72, texture(rumore, vec2(ang * 3.0, r * 0.02)).r) * smoothstep(raggio * 0.9, raggio * 1.5, r);
	vec3 ci = mix(vec3(0.80, 0.10, 0.34), vec3(1.0, 0.40, 0.62), smoothstep(0.35, 0.7, fibre)) * mix(1.0, 0.12, bordo);
	vec3 cs = mix(vec3(0.34, 0.26, 0.33), vec3(0.45, 0.05, 0.12), vene * 0.7);
	vec3 col = mix(cs, ci, ir) * mix(1.0, 0.0, ir * (1.0 - pup));
	vec2 verso = normalize(guarda + vec2(0.001));
	float palp = smoothstep(-3.0, 3.0, mix(-raggio * 1.7, raggio * 1.7, apre) + dot(p, verso));   // si alza dal lato verso di te
	EMISSION = col * scl * palp * 0.62 * (1.0 - sch) + vec3(0.6, 0.72, 0.9) * lampo * (0.006 + 0.05 * sch + 0.02 * smoothstep(-2.0, 4.0, cresta));
	ALBEDO *= 1.0 - scl * palp * 0.9;
}
