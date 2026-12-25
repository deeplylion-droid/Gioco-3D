shader_type spatial;
render_mode specular_schlick_ggx;
uniform float lampo=0.0; varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=wp.xz; float t=TIME;
	vec2 s=vec2(cos(p.x*1.4+t),cos(p.y*1.7-t))*0.03+vec2(cos((p.x+p.y)*4.1+t*2.0))*0.02+vec2(cos(p.x*9.0+p.y*3.0+t*3.0),cos(p.y*8.0-p.x*2.0-t*2.4))*0.012;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(-s.x,1.0,-s.y)),0.0)).xyz);
	ALBEDO=vec3(0.004,0.030,0.036); ROUGHNESS=0.05; SPECULAR=0.6;
}
