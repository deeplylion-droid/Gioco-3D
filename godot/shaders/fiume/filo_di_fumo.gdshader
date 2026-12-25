// Un filo di vapore (la settima tazza della Colazione) o d'acqua che cade (l'annaffiatoio del Bagnetto): una striscia che gira
// verso la camera, con la trama che scorre. verso < 0 sale, > 0 scende.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec3 colore : source_color = vec3(0.55, 0.38, 0.24);
uniform float forza = 0.0;
uniform float verso = -0.35;
uniform float ondeggia = 0.5;
void vertex() {
	vec3 su = normalize(MODEL_MATRIX[1].xyz);
	vec3 a = normalize(cross(su, INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(a * length(MODEL_MATRIX[0].xyz), 0.0), MODEL_MATRIX[1], vec4(normalize(cross(a, su)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float y = 1.0 - UV.y;
	float n = texture(rumore, vec2(UV.x * 0.25 + 0.2, UV.y * 0.5 - TIME * verso * 0.5)).r;
	float x = UV.x - 0.5 + (n - 0.5) * ondeggia * (verso < 0.0 ? y : 0.15);
	float w = verso < 0.0 ? mix(0.05, 0.30, y) : 0.16;
	float a = exp(-x * x / (w * w)) * smoothstep(0.0, 0.08, y) * (verso < 0.0 ? 1.0 - y : 1.0) * (0.35 + n);
	ALBEDO = colore * a * forza;
}
