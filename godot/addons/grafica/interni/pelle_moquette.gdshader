shader_type spatial;
// La moquette delle cabine: bordeaux a squame di conchiglia, fradicia a chiazze, consumata nel mezzo dove si cammina.
#include "res://addons/grafica/interni/pelle_comune.gdshaderinc"

uniform vec3 fondo : source_color = vec3(0.150, 0.026, 0.030);
uniform vec3 filo : source_color = vec3(0.40, 0.27, 0.10);
uniform float passo = 0.32;
uniform vec2 corsia = vec2(-0.95, 0.32);   // x del centro del passaggio, mezza larghezza (coordinate della zona)

void vertex() {
	pz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nz = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// squame: distanza dal bordo dell'arco che copre il punto
float squama(vec2 q) {
	vec2 g = q / passo;
	float d = 9.0;
	for (int r = 0; r < 3; r++) {
		float riga_ = floor(g.y * 2.0) - float(r);
		float sx = mod(riga_, 2.0) * 0.5;
		vec2 c = vec2(floor(g.x - sx) + 0.5 + sx, riga_ * 0.5);
		float l = length(g - c);
		if (l < 0.5 && g.y >= c.y) { return l; }
	}
	return 0.5;
}

void fragment() {
	vec2 q = pz.xz * vec2(1.0, -1.0);
	float lq = mip(dFdx(q), dFdy(q));
	float s = squama(q);
	float w = fwidth(s) * 1.2;
	float dis = max(smoothstep(0.045 + w, 0.030, abs(s - 0.46)), max(0.7 * smoothstep(0.022 + w, 0.010, abs(s - 0.31)), 0.6 * smoothstep(0.085 + w, 0.07, s)));
	float a = vrum(q * 60.0);
	float b = vrum(q * 420.0);
	float vicino = 1.0 - smoothstep(1.5, 5.0, length(VERTEX));
	float usura = smoothstep(corsia.y * 1.5, corsia.y * 0.4, abs(pz.x - corsia.x)) * smoothstep(0.3, 0.7, ruml2(q * 0.6, lq - 0.737));
	vec3 alb = mix(fondo, filo, dis * (0.75 - 0.45 * usura));
	alb = mix(alb, vec3(0.115, 0.075, 0.055), usura * 0.55);
	alb *= mix(1.0, mix(0.55, 1.35, b), vicino) * mix(0.75, 1.1, a);
	float um = smoothstep(0.46, 0.66, ruml2(q * 0.27 + 0.2, lq - 1.889) * 0.75 + a * 0.25);
	alb *= mix(1.0, 0.42, um);
	NORMAL = rilievo(NORMAL, VERTEX, (a * 0.0022 + b * 0.0014) * vicino * (1.0 - um * 0.55));
	ALBEDO = alb;
	ROUGHNESS = mix(0.98, 0.30, um * (0.75 + 0.25 * b));
	SPECULAR = 0.4;
}
