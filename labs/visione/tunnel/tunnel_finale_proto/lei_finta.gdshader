shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform float lampo=0.0; uniform vec3 colore : source_color = vec3(1.0,0.3,0.55); uniform float forza=0.6;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float f=pow(1.0-abs(dot(NORMAL,VIEW)),1.6);
	vec3 c=colore*forza*(0.25+1.6*f);
	ALBEDO=mare_vela(c, wp, CAMERA_POSITION_WORLD, TIME, lampo, 0.6);
}
