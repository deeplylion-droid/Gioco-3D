// Il mare fuori dal tunnel: un colore solo per tutto quello che sta oltre il vetro.
float h21(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(h21(i),h21(i+vec2(1,0)),u.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),u.x),u.y); }
vec3 mare_fondo(vec3 d, vec3 occhio, float t, float lampo){
	float su = d.y;
	vec3 c = mix(vec3(0.0006,0.0020,0.0046), vec3(0.0040,0.0200,0.0310), smoothstep(-0.60,0.10,su));
	c = mix(c, vec3(0.0110,0.0600,0.0780), smoothstep(0.02,0.80,su));
	float inc = 0.0;
	if (su > 0.04) {
		vec2 p = occhio.xz + d.xz / su * 20.0;
		inc = vn(p*0.22 + vec2(t*0.35, t*0.2)) * 0.6 + vn(p*0.55 - vec2(t*0.5, t*0.3)) * 0.4;
		inc = smoothstep(0.42, 0.78, inc) * smoothstep(0.04, 0.45, su);
	}
	c += vec3(0.008,0.040,0.050) * inc;
	c += lampo * vec3(0.10,0.23,0.28) * (0.10 + 0.55*smoothstep(-0.35,0.85,su) + 1.1*inc);
	return c;
}
vec3 mare_vela(vec3 col, vec3 pos, vec3 occhio, float t, float lampo, float densita){
	vec3 v = pos - occhio; float dist = length(v); vec3 d = v / max(dist, 1e-3);
	vec3 ass = exp(-dist * vec3(0.115, 0.045, 0.035) * densita);
	float k = 1.0 - exp(-dist * 0.040 * densita);
	return mix(col * ass, mare_fondo(d, occhio, t, lampo), k);
}
