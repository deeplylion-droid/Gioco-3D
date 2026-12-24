// La marcia dei riflessi sullo schermo per il pelo dell'acqua, presa da water_surface.gdshader (addon acqua) e messa a
// parte perché la usino più acque. Chi la include mette gli uniform screen_tex e depth_tex prima dell'include.
#ifndef RIFLESSI_ACQUA_INC
#define RIFLESSI_ACQUA_INC

vec3 rif_vista_da_profondita(vec2 uv, float d, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}

vec2 rif_vista_a_uv(vec3 pv, mat4 proj) {
	vec4 c = proj * vec4(pv, 1.0);
	return (c.xy / c.w) * 0.5 + 0.5;
}

// Il riflesso lungo dir_v da origin_v (spazio vista): rgb e quanto ci si può fidare (0: fuori schermo o niente colpito).
// passi 8-28, lontano = metri della marcia, quota = sotto questa y del mondo non riflette (il fondo).
vec4 rif_marcia(vec3 origin_v, vec3 dir_v, mat4 proj, mat4 inv_proj, mat4 inv_view, float quota, int passi, float lontano,
		float sgranato, float sfaso) {
	if (dir_v.z > 0.25 || passi <= 0) {
		return vec4(0.0);
	}
	const float CRESCE = 1.16;
	float passo = lontano * (CRESCE - 1.0) / (pow(CRESCE, float(passi)) - 1.0);
	float t = passo * (0.4 + 0.6 * sfaso);
	float prima = 0.0;
	vec2 hit = vec2(-1.0);
	bool preso = false;
	for (int i = 0; i < 40; i++) {
		if (i >= passi) {
			break;
		}
		vec3 p = origin_v + dir_v * t;
		vec2 uv = rif_vista_a_uv(p, proj);
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0 || p.z > -0.05) {
			break;
		}
		float z = rif_vista_da_profondita(uv, textureLod(depth_tex, uv, 0.0).r, inv_proj).z;
		float diff = z - p.z;
		if (diff > 0.0 && diff < 0.5 + passo * 1.6) {
			float a = prima;
			float b = t;
			for (int j = 0; j < 4; j++) {
				float m = 0.5 * (a + b);
				vec3 pm = origin_v + dir_v * m;
				vec2 uvm = rif_vista_a_uv(pm, proj);
				if (rif_vista_da_profondita(uvm, textureLod(depth_tex, uvm, 0.0).r, inv_proj).z > pm.z) {
					b = m;
				} else {
					a = m;
				}
			}
			vec3 ph = origin_v + dir_v * b;
			hit = rif_vista_a_uv(ph, proj);
			preso = (inv_view * vec4(ph, 1.0)).y > quota;
			break;
		}
		prima = t;
		passo *= CRESCE;
		t += passo;
	}
	if (!preso) {
		return vec4(0.0);
	}
	vec2 bordo = smoothstep(vec2(0.0), vec2(0.1), hit) * smoothstep(vec2(0.0), vec2(0.1), vec2(1.0) - hit);
	float k = bordo.x * bordo.y * (1.0 - smoothstep(0.0, 0.25, dir_v.z + 0.1)) * (1.0 - smoothstep(lontano * 0.6, lontano, t));
	return vec4(textureLod(screen_tex, hit, sgranato).rgb, k);
}
#endif
