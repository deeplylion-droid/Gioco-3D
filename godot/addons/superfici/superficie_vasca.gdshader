shader_type spatial;
render_mode diffuse_burley;
// Le superfici delle zone con le vasche: la stessa pelle di superficie.gdshader e del mazzo di mattonelle, piu' l'acqua
// dell'addon (caustiche, banda bagnata, pozzanghere coi cerchi, riflesso planare). water_receiver e' della squadra acqua.
// Non si crea a mano: Superfici.materiale(nome, zona, {"vasca": true}).
#include "res://addons/acqua/shaders/water_receiver.gdshaderinc"
#include "res://addons/superfici/superficie.gdshaderinc"

uniform bool mazzo = false;
uniform float umidita : hint_range(0.0, 1.0) = 0.25;
uniform float pozzanghere : hint_range(0.0, 1.0) = 0.0;
uniform float scala_pozze = 0.07;

group_uniforms mazzo;
/** mattonelle diverse per lato nella texture */
uniform float per_lato = 8.0;
/** i pavimenti a scacchi: l'altro colore (uguale a tinta = niente scacchi) */
uniform bool scacchi = false;
uniform vec3 tinta_due : source_color = vec3(1.0);
uniform vec3 fuga : source_color = vec3(0.33, 0.32, 0.29);
/** mezza fuga, in mattonelle */
uniform float fuga_meta = 0.012;
/** quanto pende ognuna (0,016 = quasi un grado) */
uniform float inclina = 0.014;
uniform float rotte = 0.04;
uniform float mancanti = 0.0;
/** quante sono state rimesse con mattonelle di un'altra partita, e il loro colore */
uniform float rimesse : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tinta_rimesse : source_color = vec3(0.3);
/** sposta la griglia (m) */
uniform vec2 origine = vec2(0.0);

group_uniforms pannelli;
uniform bool pannelli = false;
uniform float passo_pannelli = 1.25;
/** metri dal pavimento */
uniform float quota_giunto = 1.85;
/** m: la lamiera imbozzata fra una costa e l'altra */
uniform float bombatura = 0.007;

varying vec3 v_p;
varying vec3 v_n;
varying vec3 v_q;
varying vec3 v_m;
varying vec4 v_bordi;
varying vec3 v_col;
varying float v_depth_below;
varying vec3 v_absorption;
varying float v_turbidity;
varying float v_caustics;
varying float v_caustics_scale;
varying float v_caustics_lod;
varying float v_f0;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_q = VERTEX;
	v_m = NORMAL;
	v_bordi = CUSTOM0;
	v_col = COLOR.rgb;
}

void fragment() {
	vec3 ng = normalize(v_n);
	vec3 T;
	vec3 B;
	vec2 uv;
	if (proiezione == 2) {
		T = (INV_VIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
		B = (INV_VIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz;
		uv = UV * uv_metri;
	} else {
		vec3 q = proiezione == 1 ? v_q : v_p;
		sup_assi(proiezione == 1 ? v_m : ng, T, B);
		uv = vec2(dot(q, T), -dot(q, B));
		if (proiezione == 1) {
			T = normalize((MODEL_MATRIX * vec4(T, 0.0)).xyz);
			B = normalize((MODEL_MATRIX * vec4(B, 0.0)).xyz);
		}
	}
	Sup s = sup_nuova(v_p, ng, uv, v_bordi, VERTEX, NORMAL, INV_VIEW_MATRIX);
	if (mazzo) {
		sup_mazzo(s, per_lato, scacchi ? tinta_due : tinta, fuga, fuga_meta, inclina, rotte, mancanti, rimesse, tinta_rimesse, origine);
	} else if (pannelli) {
		sup_pannelli(s, passo_pannelli, quota_giunto, bombatura);
	} else {
		sup_strato(s, vec2(0.0));
	}
	if (usa_vertici) {
		s.alb *= v_col;
	}
	sup_mani(s);
	sup_mare(s);
	sup_pozza(s);
	sup_marea(s);
	sup_polvere(s);
	// --- l'acqua delle vasche
	vec3 wp = v_p;
	WaterBody wb = water_body_at(wp, 0.08);
	float sotto = wb.found ? (wb.level - wp.y) : -1.0;
	bool immerso = sotto > 0.0;
	float su = smoothstep(0.7, 0.95, ng.y);
	float umido = umidita * smoothstep(0.30, 0.75, s.macro);
	umido = max(umido, water_wet_band(wb, wp.y));
	if (wb.found && !immerso) {        // il velo appena sopra il pelo: si legge la riva
		float film = (1.0 - smoothstep(0.0, 0.05, wp.y - wb.level)) * (0.85 + 0.3 * s.n2);
		float rd = min(min(wp.x - wb.rect.x, wb.rect.z - wp.x), min(wp.z - wb.rect.y, wb.rect.w - wp.z));
		umido = max(umido, clamp(film * smoothstep(-0.05, 0.45, rd), 0.0, 1.0) * 0.9);
	}
	// le pozzanghere: riempiono prima le fughe e le mattonelle basse
	float pozza = immerso ? 0.0 : puddle_mask(wp, s.h, pozzanghere, scala_pozze, ng.y);
	s.bagnato = immerso ? 0.55 : max(s.bagnato, max(umido * 0.55, pozza));
	sup_bagna(s);
	// (i cerchi delle gocce si cercano solo dove si vedono, per terra e sul bagnato: sono ventiquattro letture)
	float cerchi = max(pozza, umido * 0.2) * su;
	if (cerchi > 0.0) {
		vec3 giri = water_drop_rings(wp.xz);
		s.n += vec2(-giri.x, giri.y) * cerchi;
	}
	s.cav = mix(s.cav, 1.0, pozza);
	float spec = 0.5;
	if (immerso) {                     // sott'acqua il riflesso quasi sparisce
		spec = 0.125;
		s.rgh = max(s.rgh, 0.3);
	}
	sup_lei_cresce(s);
	ALBEDO = s.alb;
	ROUGHNESS = clamp(s.rgh, 0.08, 1.0);
	METALLIC = s.met;
	SPECULAR = spec;
	AO = s.cav;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = s.emi;
	NORMAL = sup_normale(s, T, B, VIEW_MATRIX);
	if (!immerso) {                     // le vene di luce che l'acqua vicina manda su muri e soffitti
		EMISSION += s.alb * acqua_rimbalzo(wp, ng) * 6.0;
	}
	v_depth_below = sotto;
	v_absorption = wb.absorption;
	v_turbidity = wb.turbidity;
	v_caustics = wb.found ? wb.caustics : 0.0;
	v_caustics_scale = wb.caustics_scale;
	v_caustics_lod = max(log2(s.px * 256.0 / max(wb.caustics_scale, 0.05)), 0.0);
	v_f0 = 0.16 * spec * spec;
	// riflesso planare: niente sotto il pelo dell'acqua
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = water_reflection_clip(wp, CAMERA_VISIBLE_LAYERS, CAMERA_POSITION_WORLD) ? 0.0 : 1.0;
}

void light() {
	vec3 light_world = (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
	vec3 lmod = water_light_modulation(light_world, v_p, v_depth_below, v_absorption, v_turbidity,
			v_caustics, v_caustics_scale, v_caustics_lod);
	vec3 lc = LIGHT_COLOR * ATTENUATION * lmod;
	if (LIGHT_IS_AREA) {
		DIFFUSE_LIGHT += LIGHT_AREA_DIFFUSE_MULTIPLIER * lc;
		SPECULAR_LIGHT += LIGHT_AREA_SPECULAR_MULTIPLIER * lc * SPECULAR_AMOUNT;
	} else {
		float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		float ndv = clamp(dot(NORMAL, VIEW), 1e-4, 1.0);
		vec3 h = normalize(VIEW + LIGHT);
		float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		// diffusa di Burley, come quella di Godot
		float fd90m1 = 2.0 * ldh * ldh * ROUGHNESS - 0.5;
		float fdv = 1.0 + fd90m1 * pow(1.0 - ndv, 5.0);
		float fdl = 1.0 + fd90m1 * pow(1.0 - ndl, 5.0);
		DIFFUSE_LIGHT += lc * (fdv * fdl * ndl / PI);
		if (ROUGHNESS > 0.0) {
			float a = ROUGHNESS * ROUGHNESS;
			float f0 = v_f0;
			float f90 = clamp(50.0 * f0, METALLIC, 1.0);
			vec3 f0c = mix(vec3(f0), ALBEDO, METALLIC);
			vec3 fr = f0c + (vec3(f90) - f0c) * pow(1.0 - ldh, 5.0);
			SPECULAR_LIGHT += lc * ndl * wr_d_ggx(ndh, a) * wr_v_ggx(ndl, ndv, a) * fr * SPECULAR_AMOUNT;
		}
	}
	// mai valori non validi nei buffer: si spargerebbero con riflessi e bagliore
	if (any(isnan(DIFFUSE_LIGHT)) || any(isinf(DIFFUSE_LIGHT))) {
		DIFFUSE_LIGHT = vec3(0.0);
	}
	if (any(isnan(SPECULAR_LIGHT)) || any(isinf(SPECULAR_LIGHT))) {
		SPECULAR_LIGHT = vec3(0.0);
	}
}
