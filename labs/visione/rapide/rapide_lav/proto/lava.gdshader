shader_type spatial;
render_mode diffuse_burley;
#include "res://cielo.gdshaderinc"
uniform sampler2D col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float eruzione = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 n=normalize(wn); vec3 w=pow(abs(n),vec3(5.0)); w/=w.x+w.y+w.z; vec3 p=wp*0.30;
	vec3 a=(texture(col,p.zy).rgb*w.x+texture(col,p.xz).rgb*w.y+texture(col,p.xy).rgb*w.z);
	a=mix(vec3(dot(a,vec3(0.33))),a,0.35)*vec3(0.36,0.30,0.28);
	ALBEDO=a; ROUGHNESS=0.85; SPECULAR=0.3;
	float ang=atan(wp.z-RAP_C.y,wp.x-RAP_C.x);
	float c=abs(vn(vec2(ang*7.0+sin(wp.y*1.1)*0.7,wp.y*0.35))-0.5);
	float ven=smoothstep(0.045,0.0,c)*smoothstep(-1.0,1.0,wp.y);
	float vive=step(0.35,h21(vec2(floor(ang*7.0),floor(wp.y*1.1))));
	EMISSION=vec3(1.0,0.16,0.03)*ven*(0.05+eruzione*6.0*vive);
}
