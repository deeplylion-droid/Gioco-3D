shader_type spatial;
render_mode diffuse_burley;
#include "res://cielo.gdshaderinc"
uniform sampler2D col : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tinta = vec3(1.0);
uniform float scala = 0.35;
uniform vec4 pozze[8];                       // x, z, raggio della presa, quota del pelo
uniform int n_pozze = 0;
uniform vec3 lei = vec3(0.0,-50.0,0.0);
uniform float rosa = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
vec3 tri(sampler2D t, vec3 p, vec3 w){ return texture(t,p.zy).rgb*w.x+texture(t,p.xz).rgb*w.y+texture(t,p.xy).rgb*w.z; }
void fragment(){
	vec3 n=normalize(wn); vec3 w=pow(abs(n),vec3(5.0)); w/=w.x+w.y+w.z; vec3 p=wp*scala;
	vec3 a=tri(col,p,w)*tinta; vec3 o=tri(orh,p,w); vec3 nn=tri(nrm,p,w)*2.0-1.0;
	// vernice scrostata: sotto c'e' il gesso
	float sc = smoothstep(0.64,0.68,fbm(wp.xz*1.1+wp.y*0.8+3.0)); a = mix(a, vec3(0.50,0.46,0.40), sc*0.55);
	float bagn=0.0, riga=0.0, bava=0.0;
	for(int i=0;i<n_pozze;i++){
		float d=length(wp.xz-pozze[i].xy)+(vn(wp.xz*3.1)-0.5)*0.28;
		bagn=max(bagn, smoothstep(pozze[i].z+0.05,pozze[i].z-0.05,d));
		riga=max(riga, exp(-pow((d-pozze[i].z-0.06)/0.045,2.0)));
		bava=max(bava, smoothstep(pozze[i].z-0.1,pozze[i].z-0.7,d));
	}
	float su=smoothstep(0.2,0.7,n.y);
	a = mix(a, a*0.26, bagn*0.95); a = mix(a, vec3(0.62,0.60,0.55), riga*0.55*su);
	ALBEDO=a; ROUGHNESS=mix(clamp(o.g*1.05,0.55,1.0),0.10,bagn); SPECULAR=mix(0.35,0.6,bagn);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+(nn.x*vec3(1.0,0.0,0.0)+nn.y*vec3(0.0,0.0,1.0))*mix(0.9,0.45,bagn)),0.0)).xyz);
	// filo di bava rosa dentro la presa, e la rete di luce di lei che balla sulla roccia
	float fili=smoothstep(0.78,0.92,vn(vec2(wp.x*5.0+wp.z*2.0,wp.z*5.0-wp.x*1.4)))*bava*su;
	float dl=length(wp-lei); vec2 cq=wp.xz*1.7+wp.y*0.9;
	float ca=pow(1.0-abs(vn(cq+TIME*0.5)-vn(cq*1.27-TIME*0.4+5.0))*1.6,6.0);
	EMISSION=vec3(1.0,0.20,0.55)*(fili*0.10 + rosa*clamp(ca,0.0,1.0)*exp(-dl*0.42)*1.4);
}
