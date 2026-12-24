#[compute]
#version 450
// LUT VIVA: la gradazione del momento, ricalcolata solo quando cambia e letta dal tone mapping del motore
// (Environment.adjustment_color_correction = Texture3DRD). Nessun passaggio a schermo in più, 16 bit, prima del dither.
// Tre gradi mescolati coi pesi: la zona (già sfumata fra prima e adesso), la nebbia viola, lei vicina.
// La stessa formula in GDScript, per i test e per chi non ha i compute: LutViva.colora. Se cambia qui, cambia là.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image3D uscita;
// un grado = 5 vec4: pavimento rgb | contrasto e perno (z, w) | tinta ombre rgb + larghezza | tinta luci rgb + saturazione
layout(set = 0, binding = 1, std430) restrict readonly buffer Gradi { vec4 g[]; } gradi;
layout(push_constant, std430) uniform P { vec4 pesi; float gamma; float lato; float contrasto; float saturazione; } p;
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 grado(vec3 c, int b) {
	vec4 pav = gradi.g[b], con = gradi.g[b + 1], omb = gradi.g[b + 2], luc = gradi.g[b + 3];
	float l = dot(c, LUMA);
	vec3 x = con.y * pow(max(c, vec3(0.0)) / con.y, vec3(con.x * p.contrasto));   // contrasto a potenza: scurisce ma non taglia mai a zero
	x = mix(x, 0.7 + 0.3 * (1.0 - exp(-(x - 0.7) / 0.3)), step(0.7, x));             // la spalla: i rossi forti si piegano, non si bruciano
	x = mix(vec3(dot(x, LUMA)), x, luc.w * p.saturazione);
	x *= mix(luc.rgb, omb.rgb, 1.0 - smoothstep(0.0, omb.w, l));                   // le tinte moltiplicano: girano il colore, non rubano luce
	return pav.rgb + max(x, vec3(0.0)) * (1.0 - pav.rgb);                           // il pavimento del nero: colorato, mai (0,0,0)
}

void main() {
	ivec3 q = ivec3(gl_GlobalInvocationID);
	vec3 c = (vec3(q) + 0.5) / p.lato;      // CENTRO del texel (test_lut_neutra.gd)
	c *= vec3(greaterThan(q, ivec3(0)));    // tranne il primo, che è il nero vero: sotto non c'è niente, il fondo dei buchi non si vela
	vec3 x = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		if (p.pesi[i] > 0.0) {
			x += grado(c, i * 4) * p.pesi[i];
		}
	}
	x = pow(clamp(x, 0.0, 1.0), vec3(1.0 / p.gamma));
	imageStore(uscita, q, vec4(x, 1.0));
}
