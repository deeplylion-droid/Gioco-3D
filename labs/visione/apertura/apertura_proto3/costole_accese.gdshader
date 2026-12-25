// Sopra il ferro della cupola (material_overlay): le costole e gli anelli diventano i canali della campana.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 centro = vec3(0.0, 12.5, -5.0);
uniform float raggio = 13.0;
uniform float campana = 0.0;
uniform float battito = 0.0;
uniform vec3 colore_lei : source_color = vec3(1.0, 0.17, 0.52);
void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float rr = length(wp.xz - centro.xz) / raggio;
	float dentro = step(rr, 1.02) * step(centro.y - 0.6, wp.y);
	float anello = exp(-pow((rr - battito * 1.25) / 0.13, 2.0));
	float resto = exp(-max(battito * 1.25 - rr, 0.0) * 3.0) * step(rr, battito * 1.25);
	float fr = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = colore_lei * campana * dentro * (anello * 2.6 + resto * 0.55 + 0.05) * (0.35 + 0.9 * fr);
}
