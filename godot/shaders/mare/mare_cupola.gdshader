shader_type spatial;
// Il mare aperto: sta sempre in fondo, attorno a chi guarda (camere dei riflessi comprese).
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform, depth_draw_never;
#include "mare_comune.gdshaderinc"
uniform int passi = 26;
varying vec3 verso;
void vertex() {
	verso = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = 1e-7 * POSITION.w;
}
void fragment() {
	vec3 d = normalize(verso);
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 c = mare_dentro(o, d, 95.0, passi, FRAGCOORD.xy);
	// un dorso immenso, sotto, lontano: si legge solo coi lampi, e nessuno ne parla
	float az = atan(d.x, d.z);
	float dorso = -0.24 + 0.13 * cos(az * 1.3 + 0.7) + 0.012 * nave_rumore(vec2(az * 7.0, 3.0));
	c *= 1.0 - 0.8 * smoothstep(dorso + 0.015, dorso - 0.05, d.y) * smoothstep(0.02, 0.4, nave_lampo);
	ALBEDO = c;
}
