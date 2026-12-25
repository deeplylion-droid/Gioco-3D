shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_lambert, specular_disabled;
// proiezione: la lastra della lavagna luminosa (SubViewport): 1 = luce piena, 0 = cartone
uniform sampler2D proiezione : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D bagnato : hint_default_black, repeat_disable, filter_linear;
uniform float usa_proiezione = 1.0;
// quanto le sagome tagliano anche la luce davanti (le ombre dei bambini accanto alla tua)
uniform float ombre_davanti = 0.0;
uniform vec2 misura = vec2(16.8, 6.2);
uniform float trasmette = 0.85;
uniform float alfa_bagnato = 0.30;
uniform vec4 palle[13];
uniform int quante_palle = 0;
varying vec3 v_proj;
varying float v_wet;
varying float v_seam;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); vec2 u=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y); }
void vertex() {
	// pieghe del telo e rollio
	float x = UV.x * misura.x;
	float y = (1.0 - UV.y) * misura.y;
	float giu = smoothstep(misura.y, 0.0, y);
	float piega = 0.045 * sin(x * 3.1 + sin(y * 0.7) * 0.8) + 0.02 * sin(x * 7.7 + 1.3);
	float h = 0.0;
	for (int i = 0; i < quante_palle; i++) {
		vec2 d = vec2(x, y) - palle[i].xy;
		float r = palle[i].z;
		h = max(h, palle[i].w * exp(-dot(d, d) / (r * r)));
	}
	float tenda = smoothstep(0.0, 0.12, h);
	VERTEX += NORMAL * (piega * (0.35 + 0.65 * giu) * (1.0 - tenda) + h);
}
void fragment() {
	vec2 m = UV * misura;
	// lenzuoli cuciti: pezze da 2,1 x 1,55 m, tinte diverse, cuciture
	vec2 q = m / vec2(2.07, 1.55);
	q.x += 0.35 * step(1.0, mod(floor(q.y), 2.0));
	vec2 id = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float cucitura = smoothstep(0.482, 0.496, max(f.x, f.y));
	vec3 tinte[4] = vec3[](vec3(0.82,0.78,0.68), vec3(0.62,0.72,0.78), vec3(0.80,0.74,0.55), vec3(0.78,0.62,0.63));
	int k = int(floor(hash(id + 3.7) * 3.999));
	vec3 base = tinte[k] * (0.82 + 0.18 * noise(m * 1.7));
	float marea = smoothstep(0.72, 1.0, UV.y + 0.05 * noise(m * 2.0)) ;
	base = mix(base, base * vec3(0.55, 0.47, 0.40), marea * 0.7);
	base *= mix(1.0, 0.55, cucitura);
	float trama = 0.94 + 0.06 * noise(m * 180.0);
	float w = texture(bagnato, UV).r;
	v_wet = w;
	v_seam = cucitura;
	ALBEDO = base * trama * mix(1.0, 0.5, w);
	ROUGHNESS = mix(0.95, 0.35, w);
	vec3 p = texture(proiezione, FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y)).rgb;
	v_proj = mix(vec3(1.0), p, usa_proiezione);
	ALPHA = mix(1.0, alfa_bagnato, w);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (nl > 0.0) {
		float buio = mix(1.0, smoothstep(0.0, 0.5, v_proj.r), ombre_davanti);
		DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR * buio / PI;
	} else {
		// da dietro: passa attraverso, filtrata dalla lastra; bagnato passa di piu'
		float t = trasmette * mix(1.0, 1.7, v_wet) * mix(1.0, 0.45, v_seam);
		DIFFUSE_LIGHT += pow(-nl, 0.6) * ATTENUATION * LIGHT_COLOR * v_proj * t / PI;
	}
}
