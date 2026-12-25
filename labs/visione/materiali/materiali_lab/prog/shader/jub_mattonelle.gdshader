shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// PROVA: il mazzo di mattonelle. Ogni cella del pavimento pesca a caso una mattonella della texture (8 x 8 = 64 carte, piu'
// lo specchio): nessun disegno si ripete e le fughe restano continue. Ogni mattonella ha la sua inclinazione (0,3-1,2 gradi:
// i riflessi si spezzano), qualcuna e' crepata o manca, e sotto c'e' la malta. L'acqua riempie prima le fughe e i vuoti.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D altezza_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray bib_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bib_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D fili : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler3D memoria : filter_linear, repeat_disable;
uniform vec3 mem_min; uniform vec3 mem_misura;
uniform float per_lato = 8.0;
uniform float inclina = 0.016;
uniform float rotte = 0.05;
uniform float mancanti = 0.02;
uniform vec3 tinta : source_color = vec3(1.0);
global uniform float lei_presenza;
global uniform float lei_battito;
varying vec3 v_p;
void vertex() { v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec3 p = v_p;
	vec2 g = UV * per_lato;
	vec2 cella = floor(g);
	vec2 d = fract(g);
	vec2 dx = dFdx(UV); vec2 dy = dFdy(UV);
	float h1 = hash(cella + 3.7); float h2 = hash(cella + 19.1); float h3 = hash(cella * 1.7 + 41.0); float h4 = hash(cella + 77.7);
	vec2 specchio = vec2(h3 < 0.5 ? 1.0 : -1.0, h4 < 0.5 ? 1.0 : -1.0);
	vec2 dm = mix(1.0 - d, d, step(vec2(0.0), specchio));
	vec2 carta = floor(vec2(h1, h2) * per_lato);
	vec2 uv = (carta + dm) / per_lato;
	vec3 mano = vec3(specchio, 1.0);
	vec3 alb = textureGrad(albedo_tex, uv, dx * specchio, dy * specchio).rgb * tinta;
	vec2 n = (textureGrad(normal_tex, uv, dx * specchio, dy * specchio).rg * 2.0 - 1.0) * mano.xy;
	float rgh = textureGrad(rough_tex, uv, dx * specchio, dy * specchio).g;
	float alt = textureGrad(altezza_tex, uv, dx * specchio, dy * specchio).r;
	vec4 mem = texture(memoria, (p + vec3(0.0, 0.05, 0.0) - mem_min) / mem_misura);
	float n1 = texture(rumore, p.xz * 0.62).r;
	float n2 = texture(rumore, p.xz * 3.1 + 0.4).r;
	float macro = texture(rumore, p.xz * 0.09 + 0.2).r;
	alb *= mix(0.86, 1.10, h2) * mix(0.82, 1.08, macro);
	rgh = clamp(rgh + (h1 - 0.5) * 0.14, 0.05, 1.0);
	n += (vec2(h3, h4) - 0.5) * 2.0 * inclina * smoothstep(0.0, 0.06, min(min(d.x, 1.0 - d.x), min(d.y, 1.0 - d.y))) * 2.0;
	float cav = mix(0.45, 1.0, smoothstep(0.2, 0.8, alt));
	// la crepa: una linea che attraversa la mattonella, storta col rumore
	float bordo = min(min(d.x, 1.0 - d.x), min(d.y, 1.0 - d.y));
	float usura = clamp(mem.g + mem.r * 0.5, 0.0, 1.0);
	if (h1 < rotte * (0.6 + 2.5 * usura)) {
		float a = h4 * 6.28; vec2 v = vec2(cos(a), sin(a));
		float l = dot(d - 0.5, v) + (n2 - 0.5) * 0.10 + (h2 - 0.5) * 0.3;
		float cr = smoothstep(0.022, 0.004, abs(l));
		alb *= 1.0 - 0.75 * cr; cav *= 1.0 - 0.6 * cr; rgh = mix(rgh, 0.9, cr);
		n += v * sign(l) * smoothstep(0.05, 0.0, abs(l)) * 0.18;
		alb *= l > 0.0 ? 1.0 : 0.93; alt -= cr * 0.8;
	}
	// quella che manca: malta 8 mm piu' sotto, ombra al bordo
	float manca = step(h2, mancanti * (0.4 + 4.0 * usura)) * smoothstep(0.020, 0.032, bordo + (n2 - 0.5) * 0.03);
	if (manca > 0.0) {
		vec2 giu = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy * 0.0;
		vec4 m1 = textureGrad(bib_a, vec3(p.xz * 0.9 + giu, 3.0), dFdx(p.xz) * 0.9, dFdy(p.xz) * 0.9);
		vec4 m2 = textureGrad(bib_b, vec3(p.xz * 0.9, 3.0), dFdx(p.xz) * 0.9, dFdy(p.xz) * 0.9);
		alb = mix(alb, m1.rgb * vec3(0.62, 0.56, 0.48), manca); n = mix(n, m2.rg * 2.0 - 1.0, manca); rgh = mix(rgh, 0.92, manca);
		cav = mix(cav, mix(0.35, 1.0, smoothstep(0.0, 0.18, bordo)), manca); alt = mix(alt, -0.6, manca);
	}
	// sporco nelle fughe e nel cammino; bagnato: prima le fughe, poi le mattonelle basse, poi la pozza
	alb = mix(alb, alb * vec3(0.55, 0.50, 0.43), smoothstep(0.45, 0.8, n1) * 0.45);
	float livello = mem.r * 1.25 + (macro - 0.5) * 0.35 + 0.05;
	float acqua = smoothstep(alt * 0.55 + h3 * 0.16, alt * 0.55 + h3 * 0.16 + 0.05, livello);
	float umido = smoothstep(-0.10, 0.30, livello - alt * 0.25);
	alb *= 1.0 - 0.38 * umido;
	rgh = mix(rgh, 0.30, umido * 0.7); rgh = mix(rgh, 0.03, acqua);
	n *= 1.0 - 0.94 * acqua; cav = mix(cav, 1.0, acqua);
	vec3 emi = vec3(0.0);
	float pres = smoothstep(mem.a - 0.02, mem.a + 0.13, lei_presenza + (n1 - 0.5) * 0.12) * step(0.001, lei_presenza);
	if (pres > 0.002) {
		vec2 uf = p.xz / 1.2;
		vec3 f = texture(fili, uf).rgb;
		vec2 df = vec2(texture(fili, uf + vec2(0.0028, 0.0)).r - f.r, texture(fili, uf + vec2(0.0, 0.0028)).r - f.r);
		float s2 = (1.0 - pres) * 0.62;
		float filo = 0.0 * smoothstep(s2, s2 + 0.10, f.r); float velo = mix(0.55, 1.0, f.g) * smoothstep(0.30, 1.0, pres) * smoothstep(0.25, 0.60, n1 * 0.6 + n2 * 0.4);
		alb = mix(alb, alb * vec3(0.60, 0.42, 0.62), velo * 0.65); rgh = mix(rgh, 0.20, velo * 0.7);
		alb = mix(alb, mix(vec3(0.20, 0.045, 0.13), vec3(0.46, 0.20, 0.36), f.r), filo * 0.92); rgh = mix(rgh, 0.13, filo);
		n = mix(n, vec2(-df.x, df.y) * 2.6, filo);
		float onda = pow(0.5 + 0.5 * cos(6.28318 * (mem.a * 7.0 - lei_battito)), 9.0);
		emi = vec3(1.0, 0.13, 0.55) * pres * (filo * (0.035 + 0.55 * onda) + velo * 0.045 * onda);
	}
	ALBEDO = alb; ROUGHNESS = clamp(rgh, 0.02, 1.0); SPECULAR = 0.5; AO = cav; AO_LIGHT_AFFECT = 0.45; EMISSION = emi;
	vec3 nw = normalize(vec3(n.x, 1.0, -n.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
