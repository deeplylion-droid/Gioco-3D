shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform float apre = 0.0;
uniform float pupilla = 0.30;
uniform vec2 sguardo = vec2(0.0);
uniform float lampo = 0.0;
varying vec2 q; varying vec3 wp;
void vertex(){ q = (UV-0.5)*2.0; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p = q * vec2(1.75, 1.0);
	// le palpebre: due archi che si aprono
	float ap = apre * 0.86;
	float arco = ap * (1.0 - pow(abs(q.x), 2.2));
	float dentro = smoothstep(arco+0.015, arco-0.03, abs(q.y + 0.04*q.x));
	// la pelle chiusa: pieghe, quasi nera
	float pieghe = vn(vec2(p.x*3.0, (abs(q.y)-arco)*26.0 + vn(p*2.0)*3.0));
	vec3 pelle = vec3(0.020,0.016,0.030) * (0.35+0.9*pieghe);
	pelle += vec3(0.55,0.10,0.24) * apre * exp(-max(abs(q.y)-arco,0.0)*14.0) * 0.55;
	// l'iride
	vec2 e = p - sguardo;
	float r = length(e); float a = atan(e.y, e.x);
	float fil = vn(vec2(a*22.0, r*3.0))*0.6 + vn(vec2(a*61.0, r*7.0))*0.4;
	vec3 iride = mix(vec3(0.95,0.20,0.42), vec3(0.28,0.04,0.17), smoothstep(pupilla, 1.05, r));
	iride *= 0.45 + 1.15*fil;
	iride += vec3(1.0,0.50,0.62)*exp(-abs(r-pupilla-0.05)*22.0)*0.7;
	iride = mix(iride, vec3(0.06,0.01,0.04), smoothstep(0.98,1.12,r));
	float pup = smoothstep(pupilla+0.02, pupilla-0.02, r + 0.02*vn(vec2(a*7.0,1.0)));
	iride = mix(iride, vec3(0.002,0.001,0.003), pup);
	vec3 c = mix(pelle, iride*0.75, dentro);
	ALBEDO = mare_vela(c*1.9, wp, CAMERA_POSITION_WORLD, TIME, lampo, 0.42);
}
