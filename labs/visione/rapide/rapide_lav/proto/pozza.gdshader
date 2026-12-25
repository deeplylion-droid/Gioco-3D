shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://cielo.gdshaderinc"
uniform float forza = 1.0;
uniform vec3 lei = vec3(0.0,-50.0,0.0);      // la luce di lei (mondo)
uniform float rosa = 0.0;
uniform float mosso = 0.0;                   // 0 calma, 1 lei arriva
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float alt(vec2 p){
	float h = (vn(p*0.9+vec2(TIME*0.10,0.0))-0.5)*0.030 + (vn(p*2.3-vec2(0.0,TIME*0.16))-0.5)*0.010;
	vec2 q = p-lei.xz; float r = length(q);
	h += mosso*0.035*sin(r*9.0-TIME*7.0)*exp(-r*0.55);
	return h;
}
void fragment(){
	vec2 e = vec2(0.03,0.0);
	float h0=alt(wp.xz);
	vec3 n = normalize(vec3(-(alt(wp.xz+e.xy)-h0)/e.x, 1.0, -(alt(wp.xz+e.yx)-h0)/e.x));
	vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 V = normalize(wp-cam);
	vec3 R = reflect(V,n); R.y = abs(R.y);
	// raggio contro il cilindro del cielo
	vec2 o = wp.xz-RAP_C; float A = dot(R.xz,R.xz); float B = dot(o,R.xz); float Cc = dot(o,o)-RAP_R*RAP_R;
	float t = (-B+sqrt(max(B*B-A*Cc,0.0)))/max(A,1e-5);
	vec3 hit = wp+R*t; vec3 cr = hit.y < RAP_ALTO ? cielo_rapide(atan(hit.z-RAP_C.y,hit.x-RAP_C.x), hit.y, 0.0)*forza : vec3(0.004,0.005,0.007);
	// il vulcano davanti: nero
	float tm = -B/max(A,1e-5); float dm = length(o+R.xz*tm); float ym = wp.y+R.y*tm;
	if (tm>0.0 && ym < 8.0 && dm < 8.7-(ym+1.0)*0.767) cr *= 0.03;
	float f = 0.02+0.98*pow(1.0-clamp(dot(-V,n),0.0,1.0),5.0);
	f = mix(f, 1.0, 0.10);
	vec3 fondo = vec3(0.006,0.016,0.016);
	// il rosa da dentro
	float d = length(vec3(wp.xz-lei.xz, (wp.y-lei.y)*1.0).xyz);
	vec3 r3 = vec3(1.0,0.20,0.55)*rosa*(1.6*exp(-d*d*0.55)+0.35*exp(-d*0.7));
	fondo += r3*(0.75+0.5*vn(wp.xz*3.0+TIME*0.4));
	ALBEDO = vec3(0.0); ROUGHNESS = 0.05; SPECULAR = 0.5; METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	EMISSION = mix(fondo, cr, f);
}
