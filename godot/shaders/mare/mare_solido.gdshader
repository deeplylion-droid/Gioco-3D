shader_type spatial;
// Le cose nel mare: lo scafo, i gusci degli altri rami, i pilastri, l'ancora, le alghe, quello che affonda.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "mare_comune.gdshaderinc"
uniform sampler2DArray bib_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pelle : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 colore : source_color = vec3(0.10, 0.11, 0.12);
/** 0 cosa qualunque, 1 scafo, 2 guscio del tunnel, 3 alghe, 4 modello con la sua texture */
uniform int tipo = 0;
uniform int passi = 6;
uniform float lampade = 0.0;
uniform float davanti = 0.42;
/** quanto rosa le arriva da lei: posizione e forza */
global uniform vec4 lei_mare;
varying vec3 wp;
varying vec3 wn;
varying float sorte;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sorte = float(INSTANCE_ID % 97) / 97.0;
	if (tipo == 3) {
		float l = UV.y;
		float t = nave_moto.w;
		float f = sorte * 6.28 + wp.x * 0.35 + wp.z * 0.2;
		vec3 via = vec3(sin(t * 0.55 + f + l * 2.6) * 0.34 + nave_giu.x * 3.0, 0.0, cos(t * 0.43 + f * 1.7 + l * 2.1) * 0.30 + 0.35);
		wp += via * l * l * 1.5;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 tri(vec3 p, vec3 n, float strato) {
	vec3 a = pow(abs(n), vec3(4.0));
	a /= a.x + a.y + a.z;
	return texture(bib_a, vec3(p.zy, strato)).rgb * a.x + texture(bib_a, vec3(p.xz, strato)).rgb * a.y
			+ texture(bib_a, vec3(p.xy, strato)).rgb * a.z;
}

void fragment() {
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 n = normalize(FRONT_FACING ? wn : -wn);
	vec3 alb = colore;
	vec3 luce_sua = vec3(0.0);
	float bagliore = 0.0;
	if (tipo == 1) {
		// le lamiere: corsi lunghi lungo la nave, saldature in rilievo, chiodi, ruggine che cola, denti di cane
		float giro = wp.y > -9.5 ? wp.y : -9.5 - (25.0 - abs(wp.x));      // metri lungo la sezione
		vec2 q = vec2(wp.z / 7.4, giro / 2.3);
		float riga = floor(q.y);
		q.x += fract(riga * 0.5) + nave_hash(vec2(riga, 4.0)) * 0.3;
		vec2 id = vec2(floor(q.x), riga);
		vec2 f = fract(q);
		vec2 bordo = min(f, 1.0 - f) * vec2(7.4, 2.3);
		float lontano = length(wp - o);
		float largo = 0.022 + lontano * 0.0011;
		float giunto = 1.0 - smoothstep(largo * 0.5, largo * 1.6, min(bordo.x, bordo.y));
		vec2 ch = vec2(wp.z / 0.24, giro / 0.24);
		vec2 dc = abs(fract(ch) - 0.5);
		float chiodi = smoothstep(0.24, 0.12, length(dc)) * step(min(bordo.x, bordo.y), 0.17) * step(0.05, min(bordo.x, bordo.y))
				* smoothstep(26.0, 11.0, lontano);
		float pezza = nave_hash(id + 3.0);
		vec3 rug = tri(wp * 0.33, n, 1.0) * 4.0;
		vec3 ver = tri(wp * 0.21 + 0.37, n, 0.0) * 4.0;
		float macchia = nave_fbm3(vec2(wp.z * 0.16, giro * 0.23)) * 0.65 + nave_rumore(vec2(wp.z * 1.3, giro * 0.5)) * 0.35;
		float cola = nave_rumore(vec2(wp.z * 2.3 + riga, giro * 0.22)) * smoothstep(2.3, 0.2, f.y * 2.3);
		float r = smoothstep(0.42, 0.62, macchia + 0.22 * cola + 0.10 * (pezza - 0.5) + giunto * 0.15);
		alb = mix(vec3(0.150, 0.040, 0.032) * ver, vec3(0.120, 0.062, 0.034) * rug, r) * (0.72 + 0.56 * pezza);
		float denti = smoothstep(0.60, 0.74, nave_fbm3(vec2(wp.z * 0.41 + 9.0, giro * 0.55 + wp.x * 0.1))) * smoothstep(0.35, 0.65, nave_rumore(vec2(wp.z, giro) * 9.0));
		alb = mix(alb, vec3(0.20, 0.215, 0.17), denti * 0.8);
		alb = mix(alb, vec3(0.030, 0.050, 0.022), smoothstep(0.52, 0.75, nave_fbm3(vec2(wp.z * 0.13 - 4.0, giro * 0.2))) * 0.7);
		alb *= 1.0 - 0.72 * giunto;
		alb *= 1.0 + 0.9 * chiodi;
		// ogni lamiera gonfia un po': la luce ci gira sopra
		n = normalize(n + vec3(0.0, (f.y - 0.5) * 0.30, (f.x - 0.5) * 0.22 + (pezza - 0.5) * 0.10));
		// gli oblo' sul fianco: quasi tutti spenti
		if (abs(wn.y) < 0.45 && wp.y > -8.2) {
			vec2 g = vec2(wp.z / 3.7, (wp.y + 8.0) / 3.1);
			vec2 io = floor(g);
			vec2 p2 = (fract(g) - 0.5) * vec2(3.7, 3.1);
			float rr = length(p2);
			float vetro = smoothstep(0.40, 0.37, rr);
			float cornice = smoothstep(0.56, 0.53, rr) - vetro;
			float acceso = step(0.60, nave_hash(io + 11.0));
			float vivo = 0.80 + 0.20 * nave_rumore(vec2(nave_moto.w * 0.7, io.x * 7.0));
			alb = mix(alb, vec3(0.16, 0.13, 0.08), cornice);
			vec3 dentro = vec3(1.0, 0.55, 0.19) * (0.55 + 0.6 * smoothstep(-0.4, 0.35, p2.y)) * vivo;
			// in uno c'e' una testa quadrata
			if (io.x == 14.0 && io.y == 0.0) {
				acceso = 1.0;
				vec2 c = p2 - vec2(0.03 + nave_giu.x * 0.5, -0.12);
				float testa = step(max(abs(c.x), abs(c.y)), 0.155);
				float spalle = step(abs(c.x), 0.25) * step(c.y, -0.17);
				dentro *= 1.0 - 0.97 * max(testa, spalle);
			}
			alb = mix(alb, vec3(0.006), vetro);
			luce_sua += dentro * vec3(4.6, 1.0, 0.7) * vetro * acceso * 2.2;
			bagliore = acceso * exp(-max(rr - 0.38, 0.0) * 3.4) * (1.0 - vetro) * 0.055 * vivo;
		}
	} else if (tipo == 2) {
		vec3 rug = tri(wp * 0.6, n, 1.0) * 4.0;
		alb = colore * rug * (0.6 + 0.8 * nave_rumore(wp.xz * 0.5 + wp.y));
	} else if (tipo == 3) {
		alb = mix(vec3(0.030, 0.050, 0.016), vec3(0.085, 0.080, 0.020), sorte) * (0.6 + 0.6 * UV.y);
	} else if (tipo == 4) {
		alb = texture(pelle, UV).rgb * colore;
	}
	vec3 giu = mare_arriva(wp + n * 0.3);
	float faccia = dot(n, normalize(MARE_VERSO));
	// diretta coi fasci, poi quella che rimbalza dall'acqua: di lato piu' che da sotto
	vec3 l = giu * (tipo == 3 ? 0.55 + 0.45 * abs(faccia) : max(faccia, 0.0));
	vec3 fuori = wp + vec3(n.x, 0.0, n.z) * 7.0 + vec3(sign(wp.x - MARE_NAVE.x) * 3.0, -2.0, 0.0);
	float aperto = mare_ombra(fuori);
	l += vec3(0.16, 0.62, 0.68) * exp(-max(MARE_PELO - wp.y, 0.0) * 0.034) * aperto * (0.30 + 0.25 * n.y + 0.30 * (1.0 - abs(n.y))) * (0.9 + 1.6 * min(nave_lampo, 1.6));
	l += vec3(0.004, 0.012, 0.015);
	if (tipo == 1 || tipo == 3) {
		// nel lampo la nave si fa vedere: lamiere, chiodi, alghe, per un istante
		l += vec3(0.62, 0.80, 0.78) * (0.35 + 0.65 * max(dot(n, normalize(vec3(sign(wp.x) * 0.7, -0.5, 0.35))), 0.0)) * 1.5 * min(nave_lampo, 1.6);
	}
	// (quello che passa accanto al vetro prende un filo delle lampade di dentro)
	l += vec3(0.42, 0.30, 0.17) * lampade;
	vec3 vl = lei_mare.xyz - wp;
	float dl = length(vl);
	vec3 rosa = vec3(1.0, 0.26, 0.48) * lei_mare.w * (0.25 + 0.75 * max(dot(n, vl / max(dl, 0.01)), 0.0)) / (1.0 + 0.22 * dl * dl) * exp(-dl * 0.07);
	vec3 c = alb * (l * 0.62 + rosa) + luce_sua + vec3(3.2, 0.62, 0.15) * bagliore;
	ALBEDO = mare_vela(c, wp, o, passi, FRAGCOORD.xy, davanti);
}
