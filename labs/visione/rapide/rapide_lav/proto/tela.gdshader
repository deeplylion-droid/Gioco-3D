shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://cielo.gdshaderinc"
varying vec3 wp;
uniform float forza = 1.0;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float a = atan(wp.z-RAP_C.y, wp.x-RAP_C.x);
	VERTEX += NORMAL*0.10*sin(TIME*0.6+a*9.0)*sin(wp.y*0.5); }
void fragment(){
	float a = atan(wp.z-RAP_C.y, wp.x-RAP_C.x);
	ALBEDO = cielo_rapide(a, wp.y, 1.0)*forza;
}
