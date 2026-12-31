shader_type spatial;
// La gomma dei gommoni dopo trent'anni: metà del colore se n'è andata, la giuntura è annerita, colature di muffa dall'alto, una crosta di
// sale dove si è asciugata l'acqua, strisci neri. Sopra, a chiazze, è bagnata: lì prende il filo della luce.
uniform vec3 colore : source_color = vec3(0.95, 0.42, 0.10);
uniform float resta = 0.48;        // quanto del colore di allora
uniform float giro = 1.15;         // il raggio del tubolare (m): attorno a quello si misurano colature e giuntura
varying vec3 v_l; varying vec3 v_n;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { v_l = VERTEX; v_n = NORMAL; }
void fragment() {
	float ang = atan(v_l.z, v_l.x), fuori = length(v_l.xz) - giro, su = v_n.y;
	vec3 p = v_l * vec3(1.0, 1.3, 1.0) + 40.0;
	float grande = n3(p * 2.1) * 0.62 + n3(p * 5.3) * 0.38, fine_ = n3(p * 19.0) * 0.6 + n3(p * 47.0) * 0.4;
	vec3 c = mix(vec3(dot(colore, vec3(0.30, 0.59, 0.11))), colore, resta) * vec3(0.60, 0.58, 0.56);
	// scolorita a chiazze, più in alto dove prendeva il faro
	c *= mix(0.62, 1.12, smoothstep(0.30, 0.72, grande)) * mix(0.88, 1.06, fine_);
	// la giuntura sul fianco: due strisce di colla e una riga nera; ogni tanto una toppa
	float g = abs(v_l.y); float lato = smoothstep(0.02, 0.10, fuori);
	c *= 1.0 - 0.72 * lato * smoothstep(0.007, 0.002, g); c *= 1.0 - 0.28 * lato * smoothstep(0.050, 0.044, g) * smoothstep(0.004, 0.010, g);
	// colature: partono dall'alto e scendono lungo il tubo
	float riga = n3(vec3(ang * 9.0, 3.0, 1.0)) * 0.6 + n3(vec3(ang * 31.0, 7.0, 2.0)) * 0.4;
	float cola = smoothstep(0.52, 0.78, riga) * smoothstep(0.95, 0.15, su) * (0.55 + 0.45 * n3(vec3(ang * 14.0, v_l.y * 4.0, 5.0)));
	c = mix(c, vec3(0.020, 0.021, 0.018), 0.72 * cola);
	// il nero nelle pieghe e sotto
	c = mix(c, vec3(0.016, 0.017, 0.015), 0.80 * smoothstep(0.10, -0.75, su)); c = mix(c, vec3(0.03, 0.03, 0.026), 0.65 * smoothstep(0.56, 0.74, n3(p * 3.7 + 9.0)) * smoothstep(0.35, 0.6, fine_));
	// strisci: scarpe, corde, roccia
	float st = smoothstep(0.86, 0.93, n3(vec3(ang * 4.0 + v_l.y * 7.0, fuori * 38.0, 11.0))) * step(0.45, grande); c = mix(c, vec3(0.012), 0.6 * st);
	// sale: una crosta pallida, opaca, a mezza altezza
	float sale = smoothstep(0.055, 0.0, abs(v_l.y + 0.11 + 0.03 * sin(ang * 5.0) + 0.05 * (grande - 0.5))) * lato * smoothstep(0.35, 0.7, fine_);
	c = mix(c, vec3(0.34, 0.33, 0.30), 0.55 * sale);
	float bagna = smoothstep(0.44, 0.62, n3(p * 1.7 + 21.0) + 0.16 * su) * (1.0 - sale);
	ALBEDO = c * mix(1.0, 0.62, bagna); ROUGHNESS = mix(0.72, 0.20, bagna) + 0.10 * fine_ * (1.0 - bagna); SPECULAR = 0.42;
	NORMAL = normalize(NORMAL + (n3(p * 11.0) - 0.5) * 0.10 * (1.0 - bagna) * vec3(1.0, 0.6, 0.0) + vec3(0.0, 1.0, 0.0) * 0.22 * lato * smoothstep(0.05, 0.0, g) * sign(v_l.y));
}
