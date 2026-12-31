// «La riga di marea»: la stanza si è riempita d'acqua fino a `quota` (m dal pavimento, nel mondo) e si è svuotata da poco.
// Un velo sopra i materiali veri (material_overlay): sotto la riga scurisce e lucida, sulla riga lascia il sale in rilievo,
// sotto ci sono tre righe più vecchie; sopra niente, solo un filo di polvere. Uno solo per tutta la stanza.
shader_type spatial;
// (con le ombre: senza, la luce rosa di lei passava il muro dalla vasca dell'oblò e si specchiava sul bagnato, un punto bianco nel corridoio)
render_mode blend_mix, depth_draw_never, cull_back;

global uniform sampler2D water_noise_tex;
/** Il pavimento della stanza, nel mondo. */
uniform float pavimento = 0.0;
uniform float quota = 1.12;
uniform float forza : hint_range(0.0, 1.0) = 1.0;
/** Quanto è ancora bagnato (0 asciutto). */
uniform float bagnato : hint_range(0.0, 1.0) = 0.8;

varying vec3 v_mondo;
varying vec3 v_norm;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_norm = MODEL_NORMAL_MATRIX * NORMAL;
}

float riga(float y, float centro, float larga) {
	float d = (y - centro) / larga;
	// netta sopra, che sfuma sotto: il sale si ferma dove si ferma l'acqua
	return d > 0.0 ? exp(-d * d * 9.0) : exp(-d * d * 1.2);
}

void fragment() {
	vec3 a = abs(normalize(v_norm));
	vec2 uv = a.y > 0.7 ? v_mondo.xz : (a.x > a.z ? v_mondo.zy : v_mondo.xy);
	float n1 = texture(water_noise_tex, uv * vec2(0.55, 0.9)).r;
	float n2 = texture(water_noise_tex, uv * vec2(2.3, 1.7) + 0.37).r;
	float n3 = texture(water_noise_tex, uv * vec2(7.0, 6.0) + 0.11).r;
	float cola = texture(water_noise_tex, vec2(uv.x * 3.1, uv.y * 0.16)).r;
	float y = v_mondo.y - pavimento + (n1 - 0.5) * 0.035 + (n2 - 0.5) * 0.014;
	float sotto = 1.0 - smoothstep(quota - 0.012, quota + 0.006, y);
	float piano = smoothstep(0.7, 0.95, normalize(v_norm).y);
	// l'umido: scuro, più scuro in basso e lungo le colature
	float umido = sotto * (0.30 + 0.22 * smoothstep(0.35, 0.65, cola) + 0.22 * (1.0 - clamp(y / quota, 0.0, 1.0)));
	// il sale: la riga di oggi e tre più vecchie, a grani
	float grana = smoothstep(0.32, 0.62, n3 * 0.6 + n2 * 0.5);
	float sale = riga(y, quota, 0.030) * (0.45 + 0.55 * grana);
	sale += (riga(y, 0.82, 0.018) * 0.34 + riga(y, 0.55, 0.016) * 0.26 + riga(y, 0.30, 0.02) * 0.22) * grana * (0.4 + n1);
	sale = clamp(sale * (1.0 - piano), 0.0, 1.0);
	vec3 scuro = vec3(0.012, 0.020, 0.018);
	vec3 bianco = vec3(0.60, 0.63, 0.60);
	float al = max(umido * (1.0 - 0.5 * piano), sale);
	ALBEDO = mix(scuro, bianco, clamp(sale / max(al, 0.001), 0.0, 1.0));
	ROUGHNESS = mix(mix(0.55, 0.10 + 0.16 * piano, bagnato), 0.95, clamp(sale * 1.5, 0.0, 1.0));
	SPECULAR = 0.55;
	ALPHA = clamp(al * forza, 0.0, 0.92);
}
