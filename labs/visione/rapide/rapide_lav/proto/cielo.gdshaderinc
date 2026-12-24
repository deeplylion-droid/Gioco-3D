// Il cielo dipinto delle rapide: una funzione sola per la tela e per il suo riflesso nelle pozze.
// a = angolo attorno al vulcano (rad), y = quota (m, coordinate R).
global uniform float rap_ora;       // 0 = le cinque, 1 = notte
global uniform float rap_lampo;     // fulmine dietro la tela
global uniform vec4 rap_sole;       // angolo (rad), quota, raggio, energia
const vec2 RAP_C = vec2(22.0, 11.0);
const float RAP_R = 21.5;
const float RAP_ALTO = 9.4;

float h21(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(h21(i),h21(i+vec2(1,0)),f.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x), f.y); }
float fbm(vec2 p){ float s=0.0, a=0.5; for(int i=0;i<5;i++){ s+=a*vn(p); p=p*2.03+vec2(17.1,9.2); a*=0.5; } return s; }

vec3 tre(vec3 a, vec3 b, vec3 c, float v){ return v < 0.35 ? mix(a,b,smoothstep(0.0,0.35,v)) : mix(b,c,smoothstep(0.35,1.0,v)); }

// lo strappo sotto il sole: una bocca larga 8 m
float strappo(float x, float y){
	float w = 4.3; float c = 0.35 + 0.5*sin(x*0.35);
	float su = c + 1.25*sqrt(max(1.0-(x*x)/(w*w),0.0));
	float giu = c - 1.35*sqrt(max(1.0-(x*x)/(w*w),0.0));
	float fr = (vn(vec2(x*2.6,3.0))-0.5)*0.75 + (vn(vec2(x*9.0,7.0))-0.5)*0.28;
	return step(abs(x), w) * smoothstep(0.0,0.03, su+fr-y) * smoothstep(0.0,0.03, y-(giu-fr*0.7));
}
// il bambino col cubo aggrappato alla catena, in controluce (sagoma)
float sagoma(vec2 p){
	vec2 t = p - vec2(0.05,1.02); t = mat2(vec2(0.97,0.24),vec2(-0.24,0.97))*t;
	float testa = step(max(abs(t.x),abs(t.y)),0.19);
	float busto = step(length((p-vec2(0.0,0.62))/vec2(0.13,0.26)),1.0);
	float g1 = step(abs(p.x+0.10-(0.40-p.y)*-0.25),0.055)*step(0.0,p.y)*step(p.y,0.48);
	float g2 = step(abs(p.x-0.10-(0.40-p.y)*0.45),0.055)*step(0.0,p.y)*step(p.y,0.48);
	float br = step(abs((p.x-0.16)-(p.y-0.80)*0.55),0.045)*step(0.72,p.y)*step(p.y,1.45);
	return clamp(testa+busto+g1+g2+br,0.0,1.0);
}
// ritorna il colore (HDR) della tela; fine = 0 per i riflessi (senza dettagli)
vec3 cielo_rapide(float a, float y, float fine){
	float x = a*RAP_R;                         // metri lungo la tela
	float xs = (a - rap_sole.x)*RAP_R;         // dal sole
	float ora = rap_ora;
	float oriz = 1.15;
	float v = clamp((y-oriz)/7.6, 0.0, 1.0);
	vec3 g = tre(vec3(1.0,0.66,0.27), vec3(0.88,0.40,0.14), vec3(0.17,0.25,0.30), v);
	vec3 t = tre(vec3(0.95,0.27,0.05), vec3(0.40,0.10,0.05), vec3(0.035,0.055,0.095), v);
	vec3 n = tre(vec3(0.035,0.06,0.10), vec3(0.012,0.025,0.055), vec3(0.003,0.006,0.016), v);
	vec3 col = ora < 0.6 ? mix(g,t,smoothstep(0.0,0.6,ora)) : mix(t,n,smoothstep(0.6,1.0,ora));
	// nuvole a pennellate
	float nub = fbm(vec2(x*0.16+2.0, y*0.85));
	float b1 = smoothstep(0.50,0.68, nub)*smoothstep(0.02,0.25,v)*(1.0-0.6*v);
	vec3 nc = mix(vec3(0.42,0.20,0.14), vec3(0.09,0.07,0.09), smoothstep(0.2,0.8,ora));
	col = mix(col, nc, b1*0.75);
	float orlo = smoothstep(0.44,0.52,nub)*(1.0-smoothstep(0.52,0.60,nub))*smoothstep(0.02,0.25,v);
	col += orlo*vec3(1.0,0.55,0.22)*0.35*(1.0-ora);
	// mare dipinto
	float m = smoothstep(0.03,-0.03,y-oriz);
	float onda = vn(vec2(x*0.7, y*7.0));
	vec3 mare = mix(vec3(0.20,0.20,0.17), vec3(0.62,0.34,0.14), onda*onda)*(1.0-0.85*ora);
	mare += vec3(1.0,0.55,0.2)*exp(-xs*xs/6.0)*step(0.55,onda)*0.8*(1.0-ora);
	col = mix(col, mare, m);
	// luce della ribalta: forte in basso, qualche lampada morta
	float lam = 0.75+0.35*sin(x*1.6); lam *= 0.55+0.45*step(0.28,h21(vec2(floor(x/3.9),4.0)));
	float rib = mix(1.0*mix(1.0,lam,exp(-max(y+1.0,0.0)*0.45)), 0.42, smoothstep(0.0,1.0,v));
	col *= rib;
	// tela: pennello, trama, cuciture ogni 3 m, pieghe
	if (fine > 0.5){
		col *= 0.90+0.20*vn(vec2(x*1.3+y*0.6, y*13.0));
		col *= 0.95+0.10*vn(vec2(x*42.0,y*42.0));
		float cu = abs(fract(x/3.05)-0.5)*3.05; col *= mix(0.55,1.0,smoothstep(0.0,0.035,cu));
		col *= 0.90+0.14*sin(x*2.05+sin(y*0.8)*0.9);
		// colature di ruggine
		float cr = smoothstep(0.62,0.86, vn(vec2(x*2.3,1.0)))*vn(vec2(x*7.0,y*0.6)); col *= mix(vec3(1.0),vec3(0.55,0.38,0.27),cr*smoothstep(0.0,0.6,v));
	}
	// il sole dietro la tela
	float d = length(vec2(xs, y-rap_sole.y)); float rs = rap_sole.z;
	float disco = smoothstep(rs+0.10, rs-0.14, d);
	vec3 cs = mix(vec3(1.0,0.72,0.34), vec3(1.0,0.36,0.09), smoothstep(0.0,0.7,ora));
	col += cs*rap_sole.w*(disco*1.9 + 0.55*exp(-max(d-rs,0.0)*0.55) + 0.16*exp(-max(d-rs,0.0)*0.16));
	// dietro: scafo, coste, catena
	float costa = step(abs(fract(x/1.55)-0.5)*1.55,0.075); float corr = step(abs(fract((y+0.4)/2.3)-0.5)*2.3,0.055);
	float corda = step(abs(xs-3.15-0.12*sin(y*1.1)),0.03)+step(abs(xs),0.05)*step(rap_sole.y,y);
	float ossa = clamp(costa+corr+corda,0.0,1.0);
	float bimbo = sagoma(vec2(-(xs-0.35)-0.0, y-(rap_sole.y+rs+0.15)));
	vec3 scafo = vec3(0.030,0.020,0.016)*(0.6+0.8*vn(vec2(x*1.1,y*1.6)));
	scafo = mix(scafo, vec3(0.012,0.010,0.010), ossa);
	// il sole nudo: un telaio di lampadine
	vec2 q = vec2(xs, y-rap_sole.y); vec2 gq = q/0.46; gq.x += 0.5*mod(floor(gq.y),2.0);
	float viva = step(0.36,h21(floor(gq)+3.0)); float lp = exp(-dot(fract(gq)-0.5,fract(gq)-0.5)*26.0);
	float dentro = step(d, rs); float anello = step(abs(d-rs),0.07)+step(abs(q.y),0.035)*dentro+step(abs(q.x),0.035)*dentro;
	scafo += dentro*lp*viva*vec3(1.0,0.62,0.26)*7.0*rap_sole.w + dentro*vec3(0.30,0.12,0.03)*rap_sole.w;
	scafo = mix(scafo, vec3(0.02), clamp(anello,0.0,1.0)*0.85);
	// scrostature lungo le cuciture e in alto
	float cu2 = abs(fract(x/3.05)-0.5)*3.05;
	float buco = smoothstep(0.66,0.70, fbm(vec2(x*0.55+7.0,y*0.75+3.0))+0.10*smoothstep(0.6,0.0,cu2)+0.13*smoothstep(0.55,1.0,v));
	float st = strappo(xs, y);
	float ap = max(buco*(1.0-disco*0.7), st);
	// lampo: la tela diventa un foglio in controluce
	vec3 lam3 = vec3(0.62,0.76,1.0)*rap_lampo*(0.75+0.5*vn(vec2(x*0.25,y*0.3)));
	float opaco = clamp(ossa*0.85+bimbo*1.0,0.0,1.0);
	col = mix(col, col*0.35+lam3*1.25*(1.0-opaco), clamp(rap_lampo,0.0,1.0)*0.85);
	scafo += lam3*1.6*(1.0-opaco)*rap_lampo;
	col = mix(col, scafo, ap);
	// bordo arricciato della tela
	if (fine > 0.5){ float b2 = st*(1.0-strappo(xs*1.03, 0.35+(y-0.35)*1.06)); col = mix(col, vec3(0.55,0.36,0.2)*(1.0-0.8*ora)*rib, b2*0.8); }
	return max(col, vec3(0.0));
}
