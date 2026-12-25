shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform int tipo = 0; // 0 mosaico, 1 graniglia, 2 acciaio, 3 acqua
uniform float lampo = 0.0;
uniform vec4 lamp[6];
uniform vec3 lamp_col = vec3(1.0,0.76,0.5);
uniform vec4 rosa = vec4(0.0,0.0,0.0,0.0);
uniform float blu = 1.0;
varying vec3 wp; varying vec3 wn; varying vec2 su;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); su=UV; }
void fragment(){
	vec3 o=CAMERA_POSITION_WORLD; vec3 v=normalize(o-wp); vec3 n=wn; if(dot(n,v)<0.0) n=-n;
	vec3 alb; float luc; 
	if(tipo==0){ vec3 a=abs(n); vec2 q=a.y>0.7?wp.xz:vec2(su.x,wp.y); vec2 g=q/0.09; vec2 f=abs(fract(g)-0.5); float r=h21(floor(g)); float fu=smoothstep(0.40,0.47,max(f.x,f.y));
		alb=mix(vec3(0.010,0.075,0.095)*(0.55+0.7*r),vec3(0.03,0.028,0.024),fu); luc=mix(0.55,0.08,fu); }
	else if(tipo==1){ vec2 g=wp.xz/0.6; vec2 f=abs(fract(g)-0.5); float fu=smoothstep(0.485,0.495,max(f.x,f.y)); float r=vn(wp.xz*9.0)*0.6+vn(wp.xz*31.0)*0.4;
		alb=vec3(0.16,0.145,0.125)*(0.45+0.8*r)*(1.0-0.7*fu); luc=0.55*smoothstep(0.35,0.7,vn(wp.xz*1.1)); }
	else if(tipo==2){ alb=vec3(0.045,0.05,0.052)*(0.6+0.8*vn(vec2(wp.y*5.0,su.x*5.0))); luc=0.35; }
	else { float t=TIME; vec2 p=wp.xz; vec2 s=vec2(cos(p.x*1.4+t),cos(p.y*1.7-t))*0.03+vec2(cos((p.x+p.y)*4.1+t*2.0))*0.02+vec2(cos(p.x*9.0+p.y*3.0),cos(p.y*8.0-p.x*2.0))*0.012; n=normalize(vec3(-s.x,1.0,-s.y)); alb=vec3(0.002,0.014,0.017); luc=1.0; }
	vec3 c=vec3(0.0);
	for(int i=0;i<6;i++){ vec3 l=lamp[i].xyz-wp; float d=length(l); l/=max(d,1e-3); float a=pow(clamp(1.0-d/12.0,0.0,1.0),1.3)/(1.0+0.35*d*d); 
		float df=max(dot(n,l),0.0); vec3 h=normalize(l+v); float sp=pow(max(dot(n,h),0.0),90.0)*luc*3.0;
		c+=lamp_col*lamp[i].w*a*(alb*df*9.0+vec3(sp)*0.9); }
	if(rosa.w>0.0){ vec3 l=rosa.xyz-wp; float d=length(l); l/=max(d,1e-3); float df=max(dot(n,l),0.0); vec3 h=normalize(l+v); c+=vec3(1.0,0.28,0.50)*rosa.w*(alb*df*2.2+vec3(pow(max(dot(n,h),0.0),40.0)*luc*0.12)); }
	// il mare entra dal vetro: un filo di azzurro dall'alto e il riflesso sul bagnato
	c+=alb*vec3(0.10,0.50,0.62)*0.10*blu*(0.35+0.65*max(n.y,0.0));
	vec3 r=reflect(-v,n); float fr=0.03+0.97*pow(1.0-max(dot(n,v),0.0),5.0);
	float cost=smoothstep(0.42,0.46,abs(fract((su.x+su.y*0.35)/3.0)-0.5)); // le costole viste nel riflesso
	c+=mare_fondo(r,wp,TIME,lampo)*fr*luc*2.2*blu*(1.0-0.8*cost);
	// il lampo: le ombre delle costole sul pavimento
	float om=1.0-0.85*smoothstep(0.40,0.45,abs(fract((su.x+(wp.y+22.0)*0.30+su.y*0.25)/3.0)-0.5));
	c+=alb*vec3(0.45,0.80,0.95)*lampo*1.5*blu*max(dot(n,normalize(vec3(0.45,0.85,-0.25))),0.0)*om;
	ALBEDO=c;
}
