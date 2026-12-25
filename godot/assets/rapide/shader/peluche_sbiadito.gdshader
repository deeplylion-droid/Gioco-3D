shader_type spatial;
// Il peluche dell'agnellino alle rapide: sbiadito da trent'anni di sole finto, niente luce sua (il rosa acceso e' solo di lei).
// Controluce resta una sagoma, con un filo caldo sul bordo: e' il sole che gli passa nel pelo.
uniform sampler2D colore_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 sole = vec3(0.0);        // il colore del sole per quanto e' acceso
uniform vec3 verso_sole = vec3(1.0, 0.0, 0.0);   // nel mondo
void fragment() {
	vec3 c = texture(colore_tex, UV).rgb;
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	ALBEDO = mix(vec3(g), c, 0.14) * vec3(0.72, 0.64, 0.54) * 0.75;
	NORMAL_MAP = texture(normale_tex, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	float filo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.5);
	// (solo se il sole gli sta dietro, visto da qui)
	float contro = smoothstep(0.1, 0.9, dot(-VIEW, normalize((VIEW_MATRIX * vec4(verso_sole, 0.0)).xyz)));
	// (il sole gli sta sopra, dietro: il filo e' in cima e sulle spalle, non un contorno disegnato tutto attorno)
	float alto = smoothstep(-0.1, 0.75, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	EMISSION = sole * filo * contro * alto;
}
