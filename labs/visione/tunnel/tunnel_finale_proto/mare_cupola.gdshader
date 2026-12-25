shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_opaque;
#include "mare_comune.gdshaderinc"
uniform float lampo = 0.0;
uniform float cosa = 1.0; // la sagoma che forse c'e'
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 o = CAMERA_POSITION_WORLD; vec3 d = normalize(wp - o);
	vec3 c = mare_fondo(d, o, TIME, lampo);
	// un dorso immenso, sotto: si legge solo quando lampeggia
	float az = atan(d.x, d.z);
	float dorso = -0.16 + 0.10*cos(az*1.3+0.7) + 0.02*vn(vec2(az*9.0, 3.0));
	float f = smoothstep(dorso+0.02, dorso-0.05, d.y);
	c = mix(c, c*0.12, f * cosa);
	ALBEDO = c;
}
