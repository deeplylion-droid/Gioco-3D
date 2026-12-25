import sys, re, os
L = sys.argv[1]
src = os.path.join(L, "addons/acqua/shaders"); dst = os.path.join(L, "addons/acqua2")
def rd(n): return open(os.path.join(src, n), encoding="utf-8").read()
def wr(n, t): open(os.path.join(dst, n), "w", encoding="utf-8").write(t)
def sost(t, a, b, n=1):
    assert t.count(a) >= 1, "non trovo: " + a[:70]
    return t.replace(a, b, n)

# ---------------------------------------------------------------- comune
c = rd("water_common.gdshaderinc")
c = sost(c, "global uniform int water_glow_count;", """global uniform int water_glow_count;
// le onde che disegnano le caustiche (R, G pendenza, B altezza, A cresta): stessa superficie di water_caustics_tex
global uniform sampler3D water_onde_tex;
// lei (una sola in tutto il gioco): x, z nel mondo, raggio della chiazza (m), presenza 0..1
global uniform vec4 water_lei;
// arrivo 0..1 (anelli che si chiudono e cupola), fiato trattenuto 0..1 (tutto lo specchio), quota del pelo, tempo della fase
global uniform vec4 water_lei_stato;
// la nave: pendenza x, pendenza z (tangente), sciabordio (m), burrasca 0..1
global uniform vec4 water_nave;
// luce che arriva su ogni massa d'acqua (rgb) e fin dove rimbalza (m)
global uniform sampler2D water_rimbalzo_tex;""")
c = sost(c, "// Trasmittanza dell'acqua su un tratto lungo `dist` metri.", """// Pendenza (dh/dx, dh/dz), altezza (m) e cresta delle onde vive: due copie della stessa superficie delle caustiche.
// `scala` = metri per ripetizione (la stessa di caustics_scale: l'onda che si vede disegna la luce sul fondo).
vec4 water_onda_una(vec2 p, float t, float scala, float lod) {
	vec4 o = textureLod(water_onde_tex, vec3(p, t), lod);
	return vec4((o.rg * 2.0 - 1.0) * 0.5, (o.b * 2.0 - 1.0) * 0.012 * scala, o.a);
}

vec4 water_onde(vec2 xz, float scala, float lod) {
	float t = water_time * 0.22;
	vec4 a = water_onda_una(xz / scala, t, scala, lod);
	mat2 m = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	vec4 b = water_onda_una(m * (xz / (scala * 2.7)) + vec2(0.31, 0.77), t * 0.61 + 0.5, scala * 2.7, lod);
	b.xy = b.xy * m;    // pendenza riportata nel mondo (m ortogonale)
	return vec4(a.xy + b.xy, a.z + b.z, max(a.w, b.w * 0.6));
}

// Quanto l'acqua e' ferma in un punto: la chiazza di specchio intorno a lei, o tutta nel fiato trattenuto.
float water_quiete(vec2 xz) {
	float d = length(xz - water_lei.xy);
	float chiazza = water_lei.w * (1.0 - smoothstep(water_lei.z * 0.45, water_lei.z, d));
	return clamp(max(chiazza, water_lei_stato.y), 0.0, 1.0);
}

// Contro natura: anelli che si chiudono verso il punto (altezza, dh/dr) e la cupola che sale.
vec2 water_anelli_al_contrario(float r) {
	float k = 9.0;
	float f = r * k + water_time * 7.0;     // + : corrono verso il centro
	float env = water_lei_stato.x * (1.0 - water_lei_stato.y) * exp(-r * 0.55) * smoothstep(0.05, 0.4, r);
	float h = sin(f) * 0.02 * env;
	float dh = cos(f) * k * 0.02 * env;
	float cup = 0.05 * water_lei_stato.x * exp(-r * r / 0.22);
	return vec2(h + cup, dh - cup * 2.0 * r / 0.22);
}

// La luce di lei che esce dall'acqua: le onde la strizzano in vene sui muri e sul soffitto. `lp` la luce, `liv` il pelo.
vec3 water_vene_fuori(vec3 wp, vec3 lp, float liv, float scala, vec3 absorption, float turbidity) {
	float hw = max(liv - lp.y, 0.05);
	float ha = max(wp.y - liv, 0.0);
	// dove il raggio attraversa il pelo (Snell per angoli piccoli)
	float k = hw / (hw + 1.333 * ha);
	vec2 dd = wp.xz - lp.xz;
	vec2 q = lp.xz + dd * k;
	float lungo = length(vec3(dd * k, hw));
	// oltre l'angolo limite la luce resta sotto: niente a filo d'acqua
	float esce = smoothstep(0.02, 0.35, ha / (length(dd) + 0.05));
	float lod = clamp(1.2 - ha * 0.15, 0.0, 2.0);
	float t = water_time * 0.22;
	float c1 = water_caustics_raw(q / scala, t, lod);
	float c2 = water_caustics_raw(mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * (q / (scala * 1.37)) + vec2(0.31, 0.77), t * 0.83 + 0.5, lod + 0.5);
	float v = mix(1.0, c1 * mix(1.0, c2, 0.6), 0.95) * (1.0 - 0.6 * water_lei_stato.y) + 0.6 * water_lei_stato.y;
	return exp(-(absorption + vec3(turbidity * 0.35)) * lungo) * v * esce;
}

// La luce delle lampade che rimbalza sul pelo e balla su muri e soffitti intorno alle vasche.
vec3 water_rimbalzo(vec3 wp, vec3 n) {
	vec3 acc = vec3(0.0);
	float su = max(1.0 - n.y, 0.0);          // niente sui pavimenti, pieno sui soffitti
	if (su < 0.3) {
		return acc;
	}
	for (int i = 0; i < WATER_MAX_BODIES; i++) {
		if (i >= water_body_count) {
			break;
		}
		vec4 e = texelFetch(water_rimbalzo_tex, ivec2(i, 0), 0);
		if (e.a <= 0.0) {
			continue;
		}
		vec4 r = texelFetch(water_bodies_tex, ivec2(i * 4, 0), 0);
		vec4 a = texelFetch(water_bodies_tex, ivec2(i * 4 + 1, 0), 0);
		float h = wp.y - a.x;
		if (h < 0.0) {
			continue;
		}
		vec2 c = clamp(wp.xz, r.xy, r.zw);
		float d = length(wp.xz - c);
		float w = exp(-(h + d * 1.2) / e.a);
		if (w < 0.02) {
			continue;
		}
		// piu' in alto sul muro = acqua piu' lontana dal muro (specchio): il disegno non si stira in verticale
		vec2 q = wp.xz + n.xz * h * 0.8;
		float scala = max(a.w, 0.05) * (1.0 + h * 0.22);
		float t = water_time * 0.22;
		float lod = clamp(0.8 + h * 0.45, 0.0, 3.0);
		q += (vec2(textureLod(water_noise_tex, q * 0.11 + vec2(t * 0.11, 0.0), 0.0).r, textureLod(water_noise_tex, q * 0.11 + vec2(0.43, 0.71 - t * 0.09), 0.0).r) - 0.5) * 1.6;
		float chiazze = 0.25 + 1.5 * smoothstep(0.35, 0.75, textureLod(water_noise_tex, q * 0.06 + vec2(0.2, t * 0.05), 0.0).r);
		float c1 = water_caustics_raw(q / scala, t, lod);
		float c2 = water_caustics_raw(mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * (q / (scala * 1.37)) + vec2(0.31, 0.77), t * 0.83 + 0.5, lod + 0.5);
		float v = smoothstep(0.3, 2.6, c1 * mix(1.0, c2, 0.7)) * chiazze;
		acc += e.rgb * v * w * su * smoothstep(0.0, 0.12, h) * (1.0 - water_lei_stato.y);
	}
	return acc;
}

// Trasmittanza dell'acqua su un tratto lungo `dist` metri.""")
c = sost(c, "		vec3 ext = exp(-sigma_t * (tc + dc));\n		acc += c.rgb * (ang / h) * ext * fade;", "		// la luce di lei tinge l'acqua che attraversa: si spegne prima il verde, mai il rosso (se no il rosa diventa grigio)\n		vec3 sg = sigma_t * 0.25 + vec3(0.08, 0.95, 0.42);\n		vec3 ext = exp(-sg * (tc + dc));\n		acc += c.rgb * vec3(1.0, 0.30, 0.62) * (ang / h) * ext * fade;")
wr("comune2.gdshaderinc", c)

# ---------------------------------------------------------------- ricevitori
r = rd("water_receiver.gdshaderinc")
r = sost(r, 'res://addons/acqua/shaders/water_common.gdshaderinc', 'res://addons/acqua2/comune2.gdshaderinc')
r = sost(r, """		float in_water = depth_below > 0.0 ? glow_r : 0.0;
		if (depth_below <= 0.0) {
			// punto all'asciutto illuminato da sotto la superficie: tratto in acqua approssimato
			in_water = min(glow_r, 0.6);
		}
		return water_transmittance(absorption, turbidity * 0.35, in_water);""", """		if (depth_below > 0.0) {
			return water_transmittance(absorption, turbidity * 0.35, glow_r);
		}
		// punto all'asciutto: la luce di lei esce dal pelo in vene
		return water_vene_fuori(wpos, wpos + normalize(light_world) * glow_r, water_lei_stato.z, 1.1,
				vec3(0.25, 0.75, 0.45), turbidity);""")
wr("ricevitori2.gdshaderinc", r)

w = rd("wet_surface.gdshader")
w = sost(w, 'res://addons/acqua/shaders/water_receiver.gdshaderinc', 'res://addons/acqua2/ricevitori2.gdshaderinc')
w = sost(w, "	ALBEDO = albedo;\n", "	ALBEDO = albedo;\n	if (!submerged) {\n		EMISSION = albedo * water_rimbalzo(wp, n_world);\n	}\n")
w = sost(w, "varying vec3 v_wpos;", "// il volume del bagnato (VolumeBagnato): R bagnato, G luce sua; box = origine nel mondo, celle per metro\nglobal uniform sampler3D water_bagnato_tex : filter_linear, repeat_disable;\nglobal uniform vec4 water_bagnato_box;\nglobal uniform vec4 water_casa;   // casa sua: x, z\nuniform vec3 rosa_viva : source_color = vec3(1.0, 0.18, 0.52);\n\nvarying vec3 v_wpos;")
w = sost(w, "	if (submerged) {\n		wet = 1.0;\n		puddle = 0.0;\n	}\n", """	float viva = 0.0;
	if (water_bagnato_box.w > 0.0 && !submerged) {
		vec3 uvw = (wp + ng * 0.06 - water_bagnato_box.xyz) * water_bagnato_box.w / vec3(textureSize(water_bagnato_tex, 0));
		if (all(greaterThan(uvw, vec3(0.0))) && all(lessThan(uvw, vec3(1.0)))) {
			vec4 vb = textureLod(water_bagnato_tex, uvw, 0.0);
			// sui muri la soglia e' un rumore stirato in verticale: il bagnato scende in fili, non in blocco
			float lungo = dot(wp.xz, vec2(ng.z, -ng.x));
			float filo = mix(texture(water_noise_tex, wp.xz * 0.55).g, texture(water_noise_tex, vec2(lungo * 1.3, wp.y * 0.10)).g * 0.7 + texture(water_noise_tex, vec2(lungo * 4.1, wp.y * 0.22 + 0.4)).g * 0.3, smoothstep(0.7, 0.3, abs(ng.y)));
			float b = smoothstep(0.42, 0.56, vb.r * (0.45 + 1.0 * filo));
			wet = max(wet, b);
			// la sua a terra corre in fili che puntano tutti verso casa
			vec2 vc = wp.xz - water_casa.xy;
			float raggi = texture(water_noise_tex, vec2(atan(vc.y, vc.x) * 1.9, length(vc) * 0.10)).g;
			float filo_suo = mix(filo, mix(filo, raggi, 0.7), smoothstep(0.7, 0.9, ng.y));
			viva = smoothstep(0.30, 0.75, vb.g * (0.45 + 1.0 * filo_suo));
			wet = max(wet, smoothstep(0.1, 0.5, viva));
		}
	}
	if (submerged) {
		wet = 1.0;
		puddle = 0.0;
	}
""")
w = sost(w, "	if (!submerged) {\n		EMISSION = albedo * water_rimbalzo(wp, n_world);\n	}\n", "	if (!submerged) {\n		EMISSION = albedo * water_rimbalzo(wp, n_world) + rosa_viva * viva * (0.35 + 0.65 * viva) * 1.1;\n	}\n")
wr("bagnato2.gdshader", w)

# ---------------------------------------------------------------- superficie
s = rd("water_surface.gdshader")
s = sost(s, 'res://addons/acqua/shaders/water_common.gdshaderinc', 'res://addons/acqua2/comune2.gdshaderinc')
s = sost(s, "uniform float roughness : hint_range(0.0, 1.0) = 0.035;", """uniform float roughness : hint_range(0.0, 1.0) = 0.035;
/** Onde vive (le stesse delle caustiche): metri per ripetizione e forza (1 = come nella texture). */
uniform float onde_scala = 2.0;
uniform float onde_forza : hint_range(0.0, 3.0) = 0.5;
/** Rettangolo dell'acqua (centro x, z; mezzo lato x, z): serve al rollio e allo sciabordio. */
uniform vec4 onde_rect = vec4(0.0, 0.0, 4.0, 4.0);""")
s = sost(s, """void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = water_ripple_height_tex(ripple_tex, ripple_rect, wp.xz) * ripple_height_scale - flow_dip(wp.xz);
""", """// il pelo che resta orizzontale mentre la nave si inclina, piu' la prima onda stazionaria della vasca (altezza, pendenza)
vec3 rollio(vec2 xz) {
	vec2 d = xz - onde_rect.xy;
	vec2 q = clamp(d / max(onde_rect.zw, vec2(0.1)), vec2(-1.0), vec2(1.0));
	float sc = water_nave.z;
	float h = dot(d, water_nave.xy) + sc * sin(q.x * 1.5708);
	vec2 g = water_nave.xy + vec2(sc * 1.5708 / max(onde_rect.z, 0.1) * cos(q.x * 1.5708), 0.0);
	return vec3(h, g);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float quiete = water_quiete(wp.xz);
	float h = (water_ripple_height_tex(ripple_tex, ripple_rect, wp.xz) * ripple_height_scale
			+ water_onde(wp.xz, onde_scala, 1.0).z * onde_forza) * (1.0 - quiete) - flow_dip(wp.xz);
	h += rollio(wp.xz).x * (1.0 - water_lei_stato.y);
	if (water_lei_stato.x > 0.0) {
		h += water_anelli_al_contrario(length(wp.xz - water_lei.xy)).x;
	}
""")
s = sost(s, "	vec2 flow_v = flow_velocity(wp.xz);\n", "	float quiete = water_quiete(wp.xz);\n	vec2 flow_v = flow_velocity(wp.xz);\n")
s = sost(s, "	float e = 0.03;\n	vec2 dip_slope", "	float lod_o = max(log2(max(length(dFdx(wp.xz)), length(dFdy(wp.xz))) * 128.0 / onde_scala), 0.0);\n	vec4 ov = water_onde(wp.xz, onde_scala, lod_o);\n	s = s * 0.45 + ov.xy * onde_forza;\n	s *= 1.0 - quiete;\n	s += rollio(wp.xz).yz * (1.0 - water_lei_stato.y);\n	float e = 0.03;\n	vec2 dip_slope")
s = sost(s, "	s += rip.xy * ripple_normal_strength;\n", """	s += rip.xy * ripple_normal_strength * (1.0 - quiete * 0.9);
	if (water_lei_stato.x > 0.0) {
		vec2 dl = wp.xz - water_lei.xy;
		float rl = length(dl) + 1e-4;
		s += dl / rl * water_anelli_al_contrario(rl).y;
	}
""")
s = sost(s, "uniform float planar_distortion", "/** Modo 3: sopra i riflessi veri, quello che c'e' solo nello specchio (camera speculare che vede un solo strato, sfondo trasparente). */\nuniform float avanti_forza = 9.0;\nuniform float planar_distortion")
s = sost(s, "} else if (reflection_mode == 1) {", "} else if (reflection_mode == 1 || reflection_mode == 3) {")
s = sost(s, "		// --- schiuma e sporco ---", """		if (reflection_mode == 3) {
			vec2 auv = clamp(vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + vec2(-s.x, s.y) * far_fade * planar_distortion, vec2(0.002), vec2(0.998));
			vec4 av = textureLod(planar_reflection_tex, auv, 0.0);
			refl = mix(refl, av.rgb * avanti_forza, clamp(av.a, 0.0, 1.0));
		}

		// --- schiuma e sporco ---""")
wr("superficie2.gdshader", s)
print("ok")
