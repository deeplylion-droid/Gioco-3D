shader_type spatial;
render_mode cull_disabled;
// La palpebra bianca del bagnino: scende sull'occhio quando morde. Le UV vanno da 0 (sopra) a 1 (sotto).
uniform float chiusa : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	// il bordo di sotto è curvo e un poco più spesso
	float bordo = chiusa * 1.06 - 0.08 * pow(abs(UV.x - 0.5) * 2.0, 2.0) * step(0.01, chiusa);
	if (chiusa <= 0.01 || UV.y > bordo) {
		discard;
	}
	ALBEDO = mix(vec3(0.50, 0.46, 0.43), vec3(0.30, 0.20, 0.19), smoothstep(bordo - 0.10, bordo, UV.y));
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
