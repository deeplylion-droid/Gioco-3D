shader_type spatial;
varying vec3 wp; varying vec3 wn;
uniform vec3 tinta : source_color = vec3(0.03,0.26,0.31);
uniform float passo = 0.09;
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3,289.1)))*15731.7); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 a=abs(wn); vec2 q = a.y>0.7 ? wp.xz : (a.x>a.z ? wp.zy : wp.xy);
	vec2 g=q/passo; vec2 id=floor(g); vec2 f=abs(fract(g)-0.5);
	float fuga=smoothstep(0.40,0.47,max(f.x,f.y));
	float r=h(id);
	ALBEDO=mix(tinta*(0.55+0.7*r), vec3(0.09,0.085,0.075), fuga)*(r>0.985?0.2:1.0);
	ROUGHNESS=mix(0.18+0.2*r,0.8,fuga); SPECULAR=0.5;
}
