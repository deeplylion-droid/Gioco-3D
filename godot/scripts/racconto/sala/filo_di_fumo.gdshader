shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Il filo di fumo di una candelina appena spenta: sale, ondeggia, si allarga e si perde. Gira solo attorno alla verticale.
uniform float vita : hint_range(0.0, 1.0) = 0.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = normalize(vec3(CAMERA_POSITION_WORLD.x - o.x, 0.0, CAMERA_POSITION_WORLD.z - o.z));
	mat4 g = mat4(vec4(cross(vec3(0.0, 1.0, 0.0), d), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(d, 0.0), vec4(o, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * g;
}
void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0 - sin(y * 9.0 - vita * 11.0) * 0.30 * y - sin(y * 21.0 + vita * 7.0) * 0.10 * y;
	float largo = mix(0.07, 0.26, y);
	float su = smoothstep(vita * 3.2, vita * 3.2 - 0.35, y);
	float giu = smoothstep(vita * 1.3 - 0.45, vita * 1.3, y + 0.12);
	ALBEDO = vec3(0.40, 0.37, 0.34);
	ALPHA = exp(-x * x / (largo * largo)) * su * giu * (1.0 - y) * (1.0 - vita) * 0.42;
}
