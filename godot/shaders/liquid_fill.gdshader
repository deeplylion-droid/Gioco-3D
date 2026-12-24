// Liquido in un contenitore trasparente (finestrella del serbatoio sulla pistola ad acqua):
// si vede solo sotto la quota level_y (in coordinate del mondo), così il pelo dell'acqua
// resta orizzontale anche quando l'oggetto si inclina. depth_draw_always: con le facce interne disegnate
// (cull_disabled) e senza profondità scritta, alcuni triangoli interni finivano sopra quelli davanti e facevano
// una scaletta di righe chiare nel liquido.
// Con viva > 0 è acqua di lei (LanternaViva): fili di luce che si torcono, faville che salgono, e il battito.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.32, 0.72, 0.95, 0.88);
uniform float level_y = 0.0;
uniform float emission_energy = 0.35;
// Opacità minima (il tubicino del serbatoio la alza: si legge meglio sulla lancia).
uniform float opacita_min = 0.0;
// Acqua viva: quanta ce n'è (0-1) e quanto fa luce adesso (battito, mano, spegnimento).
uniform float viva : hint_range(0.0, 1.0) = 0.0;
uniform float luce_viva = 0.0;
uniform vec3 colore_vivo : source_color = vec3(1.0, 0.16, 0.5);

varying float world_y;
varying vec3 locale;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	locale = VERTEX;
}

void fragment() {
	if (world_y > level_y) {
		discard;
	}
	// Le facce interne (il "pelo" visto da sopra) un po' più chiare.
	float inner = FRONT_FACING ? 0.0 : 1.0;
	ALBEDO = mix(color.rgb, vec3(0.75, 0.92, 1.0), inner * 0.35 * (1.0 - viva));
	ALPHA = max(color.a, opacita_min);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = color.rgb * emission_energy * (1.0 - viva);
	if (viva > 0.0) {
		float a = atan(locale.z, locale.x) / TAU + 0.5;
		float y = locale.y * 34.0;
		float torce = noise(vec2(y * 0.35 - TIME * 0.23, 3.0)) * 1.6;
		float fili = noise(vec2(a * 7.0 + torce + TIME * 0.11, y * 0.55 - TIME * 0.35));
		fili = pow(1.0 - abs(fili * 2.0 - 1.0), 5.0);
		vec2 g = vec2(a * 22.0, y * 2.2 - TIME * 1.1);
		vec2 c = floor(g);
		float favilla = step(0.86, hash(c)) * smoothstep(0.42, 0.05, length(fract(g) - 0.5)) * (0.5 + 0.5 * sin(TIME * 5.0 + hash(c + 7.0) * 40.0));
		float pelo = smoothstep(0.012, 0.0, level_y - world_y);
		float cuore = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		// Il centro e' un cuore caldo, i fianchi scendono nel magenta scuro: si legge tondo, non piatto.
		vec3 chiaro = mix(colore_vivo, vec3(1.0, 0.6, 0.72), 0.5);
		vec3 fondo = colore_vivo * vec3(0.75, 0.35, 0.8);
		float pieno = smoothstep(0.0, 0.25, viva);
		vec3 corpo = mix(fondo * 0.3, colore_vivo * 1.1, pow(cuore, 2.0));
		EMISSION = mix(EMISSION, corpo * (0.1 + luce_viva * 0.75) + luce_viva * chiaro * (fili * 0.22 + favilla * 0.9 + pelo * 0.35), pieno);
		ALBEDO = mix(ALBEDO, colore_vivo * 0.12, pieno);
		SPECULAR = mix(0.7, 0.35, pieno);
	}
}
