shader_type spatial;
// Una scintilla: un puntino che brucia, girato verso chi guarda.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
void vertex() {
	mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[0]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = COLOR.rgb * 3.5;
	ALPHA = COLOR.a * smoothstep(1.0, 0.2, d);
}
