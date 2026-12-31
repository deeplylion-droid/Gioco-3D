shader_type spatial;
render_mode cull_back;
// Un agnellino di pezza degli scaffali piccoli (deposito dei premi). La testa gira da sola: INSTANCE_CUSTOM x = giro (rad), y = in su o
// in giù (rad), z = 1 se gli occhi d'ottone raccolgono la luce, w = un numero a caso. Il rosso del vertice dice quanto segue la
// testa. Gli occhi non sono luci: rimandano quella di lei (rosa) e quella della tanica, tutti insieme.

uniform sampler2D pelo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 rosa : source_color = vec3(1.0, 0.30, 0.62);
uniform float rosa_forza = 0.0;
uniform float tanica_forza = 0.0;
// quello che respira: istanza e quanto (il suo pelo si scalda)
uniform float caldo = 0.0;
uniform float collo = 0.312;
uniform vec3 occhio = vec3(0.042, 0.366, 0.0165);

varying vec3 loc;
varying flat vec4 dati;

void vertex() {
	loc = VERTEX;
	dati = INSTANCE_CUSTOM;
	float w = COLOR.r;
	float a = INSTANCE_CUSTOM.x * w;
	float b = INSTANCE_CUSTOM.y * w;
	vec3 p = VERTEX - vec3(0.0, collo, 0.0);
	mat3 gx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	mat3 gy = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	VERTEX = gy * (gx * p) + vec3(0.0, collo, 0.0);
	NORMAL = gy * (gx * NORMAL);
}

void fragment() {
	vec3 c = texture(pelo, UV).rgb;
	// otto stoffe: il pelo chiaro prende la tinta, il fiocco, le corna e le toppe restano le loro
	float chiaro = smoothstep(0.10, 0.32, min(c.r, min(c.g, c.b)));
	float q = floor(fract(dati.w * 7.31) * 8.0);
	vec3 tinta = q < 1.0 ? vec3(0.98, 0.94, 0.86) : (q < 2.0 ? vec3(0.95, 0.42, 0.50) : (q < 3.0 ? vec3(0.36, 0.66, 0.92) : (q < 4.0 ? vec3(0.98, 0.76, 0.22)
			: (q < 5.0 ? vec3(0.42, 0.78, 0.46) : (q < 6.0 ? vec3(0.64, 0.46, 0.88) : (q < 7.0 ? vec3(0.96, 0.52, 0.22) : vec3(0.50, 0.36, 0.26)))))));
	c = mix(c, c * tinta, chiaro);
	// (dieci anni d'umido: tre su quattro hanno perso il colore; uno su quattro ce l'ha ancora)
	float vivo = step(0.75, fract(dati.w * 17.77));
	c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.62, 0.62, 0.58), c, mix(0.22, 0.85, vivo));
	// bagnati dal basso: più scuri e un po' lucidi
	float bagnato = 1.0 - smoothstep(0.05, 0.10 + 0.36 * dati.w, loc.y);
	c *= mix(0.92, 0.36, bagnato);
	float d = length(vec2(abs(loc.x) - occhio.x, loc.y - occhio.y));
	float o = (1.0 - smoothstep(occhio.z * 0.75, occhio.z, d)) * step(0.02, loc.z);
	ALBEDO = mix(c, c * 0.6 + vec3(0.10, 0.07, 0.02), o);
	METALLIC = 0.8 * o;
	ROUGHNESS = mix(mix(0.95, 0.42, bagnato), 0.28, o);
	SPECULAR = mix(0.12, 0.5, o);
	float verso = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// (il bottone resta un bottone: la croce del filo e il bordo si leggono anche acceso)
	float bottone = smoothstep(0.10, 0.42, dot(c, vec3(0.4, 0.4, 0.2)));
	EMISSION = o * min(dati.z, 1.0) * verso * (0.12 + 0.88 * bottone) * (rosa * rosa_forza + vec3(0.65, 0.85, 1.0) * tanica_forza);
	// quello vero, dopo un po', si scalda
	EMISSION += c * vec3(1.0, 0.62, 0.30) * caldo * step(1.5, dati.z);
}
