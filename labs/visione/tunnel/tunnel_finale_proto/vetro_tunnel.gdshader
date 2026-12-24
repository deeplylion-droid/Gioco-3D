shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform float lampo=0.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float f=pow(1.0 - clamp(abs(dot(NORMAL, VIEW)),0.0,1.0), 3.0);
	float alt=wp.y + 29.2;
	float alghe=smoothstep(1.4, 0.0, alt + (vn(wp.xz*1.4)-0.5)*1.6) ;
	float velo=vn(vec2(wp.z*0.9+wp.x*0.9, wp.y*0.18))*0.5+vn(vec2(wp.z*3.1+wp.x*3.1, wp.y*0.5))*0.5;
	float sporco=0.05 + 0.10*smoothstep(0.45,0.8,velo);
	ALBEDO=mix(vec3(0.02,0.06,0.07), vec3(0.018,0.035,0.016), alghe);
	ALPHA=clamp(sporco + alghe*0.75 + f*0.35, 0.0, 0.93);
	ALBEDO += vec3(0.05,0.11,0.13)*lampo*(f*0.8+0.10);
}
