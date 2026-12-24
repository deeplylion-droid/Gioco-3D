shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform float lampo = 0.0;
uniform vec3 colore : source_color = vec3(0.10,0.11,0.12);
uniform float lamiere = 0.0;
uniform float oblo_accesi = 0.0;
uniform float densita = 1.0;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 n = wn * (FRONT_FACING ? 1.0 : -1.0);
	float alto = 0.5 + 0.5*n.y;
	vec3 luce = mix(vec3(0.010,0.018,0.022), vec3(0.05,0.16,0.20), alto) * (0.5 + 9.0*lampo);
	// un poco di luce di rimbalzo dal mare aperto sui fianchi
	luce += vec3(0.010,0.045,0.055) * (1.0 - abs(n.y)) * (1.0 + 6.0*lampo);
	vec3 alb = colore;
	if (lamiere > 0.5) {
		vec2 q = vec2(wp.z*0.22, wp.x*0.42 + wp.y*0.42);
		vec2 g = abs(fract(q)-0.5);
		float giunto = smoothstep(0.485,0.498,max(g.x,g.y));
		float mac = vn(wp.xz*0.35+wp.yy*0.3)*0.6 + vn(wp.xz*1.7+wp.yy)*0.4;
		alb *= mix(0.45,1.35,mac); alb *= 1.0 - 0.75*giunto;
		alb = mix(alb, vec3(0.05,0.07,0.05), smoothstep(0.55,0.8,mac)*0.6);
	}
	vec3 c = alb * luce * 3.0;
	if (oblo_accesi > 0.5) {
		vec2 q = vec2(wp.z/4.0, (wp.y+6.5)/3.2);
		vec2 id = floor(q); vec2 f = (fract(q)-0.5)*vec2(4.0,3.2);
		float vetro = smoothstep(0.42,0.36,length(f));
		float acc = step(0.80, h21(id+7.0)) * step(abs(n.y), 0.75);
		c += vetro*acc*vec3(1.6,0.95,0.42)*0.9;
	}
	ALBEDO = mare_vela(c, wp, o, TIME, lampo, densita);
}
