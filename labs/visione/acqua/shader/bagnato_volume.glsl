#[compute]
#version 450
// Il volume del bagnato: una scatola di celle intorno al giocatore. R = acqua chiara, G = acqua sua (che fa luce).
// La chiara cola e si asciuga dov'e'. La sua cola fino a terra e poi TORNA A CASA: cammina verso il suo specchio d'acqua.
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image3D src;
layout(rgba16f, set = 1, binding = 0) uniform restrict writeonly image3D dst;
layout(set = 2, binding = 0, std430) restrict readonly buffer Colpi { vec4 d[]; } colpi;
layout(push_constant, std430) uniform P {
	vec4 a;   // celle x y z, numero di colpi
	vec4 b;   // quanto si asciuga la chiara, quanto si spegne la sua, quanto cola, quanto perde a ogni cella
	vec4 s;   // spostamento della scatola in celle; w: numero del passo
	vec4 casa;  // casa sua in celle (x, z), altezza del pavimento in celle, velocita' 0..1
} p;
vec4 leggi(ivec3 q, ivec3 n) { return (any(lessThan(q, ivec3(0))) || any(greaterThanEqual(q, n))) ? vec4(0.0) : imageLoad(src, q); }
void main() {
	ivec3 n = ivec3(p.a.xyz); ivec3 c = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(c, n))) return;
	ivec3 q = c + ivec3(p.s.xyz);
	vec4 v = leggi(q, n); vec4 su = leggi(q + ivec3(0, 1, 0), n);
	v.r = max(v.r - p.b.x, mix(v.r, su.r - p.b.w, p.b.z));
	// la sua: sopra il pavimento cola; a terra si sposta di peso verso casa, un asse alla volta, a turno
	if (float(c.y) > p.casa.z + 1.0) {
		v.g = max(v.g - p.b.y * 3.0, mix(v.g, su.g - p.b.w * 0.5, p.b.z));
	} else {
		vec2 verso = p.casa.xy - (vec2(c.xz) + 0.5);
		float m = abs(verso.x) + abs(verso.y);
		float turno = fract(p.s.w * 0.61803 + float((c.x * 7 + c.z * 13) & 15) / 16.0);
		ivec3 passo = turno * m < abs(verso.x) ? ivec3(int(sign(verso.x)), 0, 0) : ivec3(0, 0, int(sign(verso.y)));
		float arriva = max(leggi(q - passo, n).g, su.g);
		v.g = max(mix(v.g, arriva, p.casa.w) - p.b.y, 0.0);
	}
	for (int i = 0; i < int(p.a.w); i++) {
		vec4 e = colpi.d[i * 2]; vec4 f = colpi.d[i * 2 + 1];
		float k = 1.0 - smoothstep(e.w * 0.55, e.w, distance(vec3(c) + 0.5, e.xyz));
		v.r = max(v.r, f.x * k); v.g = max(v.g, f.y * k);
	}
	imageStore(dst, c, clamp(v, vec4(0.0), vec4(1.0)));
}
