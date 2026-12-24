// Effetto sott'acqua a schermo intero (Jilly Jubilee). Un quad davanti alla camera, disegnato per
// primo tra gli oggetti trasparenti (render_priority minima): legge l'immagine della scena opaca e
// la profondita', e dove il punto vicino alla camera e' sott'acqua applica:
//  - assorbimento e diffusione in base alla distanza (le luci lontane si spengono nel blu/verde);
//  - distorsione ondulata e leggera sfocatura con la distanza;
//  - vignettatura.
// La superficie vista da sotto e gli oggetti trasparenti disegnati dopo si occupano da soli della
// propria nebbia. Sopra l'acqua, dopo un'emersione, simula le gocce che colano sull'obiettivo.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, blend_mix;

#include "res://addons/acqua/shaders/water_common.gdshaderinc"
#include "res://addons/acqua/shaders/water_vetro.gdshaderinc"
/** Dietro il vetro (distanza_vetro) quanto l'acqua ingrandisce: 1,333 come l'acqua vera, 1 = niente. */
uniform float ingrandisce : hint_range(1.0, 2.0) = 1.0;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

/** Ampiezza della distorsione (in frazione dello schermo). */
uniform float distortion = 0.006;
/** Moltiplicatore della densita' dell'acqua per la vista da sotto. */
uniform float density = 1.0;
/** Sfocatura con la distanza (livelli di mipmap per metro). */
uniform float blur_per_meter = 0.12;
uniform float vignette = 0.45;
/** Moltiplicatore del bagliore delle luci immerse (WaterGlowLight). */
uniform float glow_scatter = 1.0;
/** 0..1: gocce sull'obiettivo dopo essere riemersi. */
uniform float lens_wet = 0.0;
uniform float camera_near = 0.05;
/** La massa d'acqua scelta dallo script (UnderwaterEffect): la piu' vicina alla camera, solo se profonda. Il
 * pelo e il fondo si prendono da qui e non dalla prima vasca della tabella che contiene il punto: dove due
 * rettangoli si sovrappongono (canali a tratti, vasche vicine) la prima poteva avere il pelo sopra la testa
 * e dare la vista subacquea con la testa fuori dall'acqua. */
uniform bool has_body = false;
uniform float body_level = -1e6;
uniform float body_bottom = -1e6;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 view_from_depth(vec2 uv, float raw, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return v.xyz / v.w;
}

// gocce che colano sull'obiettivo: spostamento dell'immagine
vec2 lens_drops(vec2 uv, float t) {
	vec2 offs = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 grid = vec2(9.0 + fi * 5.0, 4.0 + fi * 2.0);
		vec2 p = uv * grid;
		vec2 cell = floor(p);
		vec4 rnd = texture(water_noise_tex, (cell + fi * 17.0) / 64.0);
		float speed = 0.15 + rnd.a * 0.5;
		vec2 c = vec2(rnd.b * 0.6 + 0.2, fract(rnd.r * 3.0 + t * speed));
		vec2 d = (fract(p) - c) * vec2(1.0, grid.x / grid.y * 0.6);
		float r = 0.12 + rnd.g * 0.1;
		float drop = smoothstep(r, r * 0.4, length(d));
		// scia sopra la goccia
		float trail = smoothstep(0.05, 0.0, abs(d.x)) * step(0.0, -d.y) * smoothstep(-0.9, 0.0, d.y) * 0.4;
		offs += d * drop * 0.08 + vec2(0.0, trail * 0.004);
	}
	return offs;
}

void fragment() {
	// direzione del raggio e punto vicino alla camera nel mondo
	vec3 ray_v = normalize(view_from_depth(SCREEN_UV, 0.5, INV_PROJECTION_MATRIX));
	vec3 ray_w = normalize((INV_VIEW_MATRIX * vec4(ray_v, 0.0)).xyz);
	vec3 near_w = CAMERA_POSITION_WORLD + ray_w * (camera_near / max(-ray_v.z, 0.1));
	WaterBody b = water_body_at(near_w, 0.0);
	float t = water_time;
	float surf = body_level
			+ 0.012 * sin(near_w.x * 2.1 + t * 1.7) + 0.01 * sin(near_w.z * 2.7 - t * 1.3);
	// Sotto il fondo (un tunnel che passa sotto la vasca) non si e' sott'acqua.
	bool under = has_body && near_w.y < surf && near_w.y > body_bottom - 0.05;
	float men = 0.0;   // -1..1 attraverso il menisco, 0 in mezzo
	bool nel_menisco = false;
	if (distanza_vetro > 0.0 && has_body) {
		near_w = punto_vetro(CAMERA_POSITION_WORLD, ray_w, ray_v.z);
		surf = pelo_sul_vetro(near_w, CAMERA_POSITION_WORLD, body_level, t);
		under = near_w.y < surf;
		b = water_body_at(vec3(near_w.x, body_level - 0.1, near_w.z), 0.0);
		men = (near_w.y - surf) / max(menisco, 1e-5);
		nel_menisco = menisco > 0.0 && abs(men) < 1.0;
	}

	if (nel_menisco) {
		// l'acqua che sale sul vetro: una lente cilindrica che capovolge quello che c'è dietro, scura sopra, e un filo
		// di luce sul bordo, più acceso dove qualcosa buca il pelo
		vec2 fuori = clamp(SCREEN_UV + vec2(0.0, men * 0.055), vec2(0.001), vec2(0.999));
		vec2 dentro = clamp(SCREEN_UV + vec2(0.0, men * 0.03), vec2(0.001), vec2(0.999));
		vec3 cm = mix(textureLod(screen_tex, dentro, 1.5).rgb, textureLod(screen_tex, fuori, 1.5).rgb, smoothstep(-0.2, 0.5, men));
		vec3 alto = textureLod(screen_tex, clamp(SCREEN_UV - vec2(0.0, 0.16), vec2(0.001), vec2(0.999)), 5.0).rgb;
		vec3 bagliore = water_glow_inscatter(CAMERA_POSITION_WORLD, normalize(ray_w - vec3(0.0, 0.05, 0.0)), 6.0,
				b.absorption + vec3(b.turbidity), (b.turbidity + 0.04) * density * glow_scatter);
		float filo = smoothstep(-0.05, 0.25, men) * (1.0 - smoothstep(0.35, 0.6, men));
		float buca = 0.0;
		if (dot(filo_colore, filo_colore) > 0.0) {
			for (int i = -2; i <= 2; i++) {
				vec2 q = dentro + vec2(float(i) * 0.0035, 0.004);
				float z = length(view_from_depth(q, textureLod(depth_tex, q, 0.0).r, INV_PROJECTION_MATRIX));
				buca += (z < filo_entro ? 1.0 : 0.0) * (1.0 - abs(float(i)) * 0.25);
			}
			buca = clamp(buca / 2.5, 0.0, 1.0);
		}
		cm = cm * mix(0.75, 0.30, smoothstep(-0.6, 0.9, men)) + bagliore * mix(0.7, 0.15, men * 0.5 + 0.5);
		cm += (alto * 1.4 + bagliore * 0.45 + vec3(0.006, 0.009, 0.012)) * filo + filo_colore * buca * filo;
		ALBEDO = (any(isnan(cm)) || any(isinf(cm))) ? b.fog_color : cm;
		ALPHA = 1.0;
	} else if (!under) {
		if (lens_wet <= 0.001) {
			ALPHA = 0.0;
			ALBEDO = vec3(0.0);
		} else {
			vec2 off = lens_drops(SCREEN_UV, t) * lens_wet;
			ALBEDO = textureLod(screen_tex, SCREEN_UV + off, length(off) * 120.0).rgb;
			ALPHA = clamp(length(off) * 400.0, 0.0, 1.0) * lens_wet;
		}
	} else {
		// distorsione ondulata
		vec2 w = vec2(sin(SCREEN_UV.y * 23.0 + t * 1.9) + sin(SCREEN_UV.y * 41.0 - t * 2.7) * 0.5,
				cos(SCREEN_UV.x * 19.0 + t * 1.6) + cos(SCREEN_UV.x * 37.0 + t * 2.3) * 0.5);
		vec2 base = SCREEN_UV;
		if (distanza_vetro > 0.0 && has_body && ingrandisce > 1.0) {
			// dietro il vetro c'è acqua: tutto è un terzo più grande e più vicino, e sulla linea del pelo le cose si
			// spezzano (come un cucchiaio nel bicchiere). Si ingrandisce dal pelo in giù: niente di sopra finisce sotto.
			float sotto = (surf - near_w.y) / distanza_vetro * PROJECTION_MATRIX[1][1] * 0.5;
<<<<<<< HEAD
			base.x = 0.5 + (base.x - 0.5) / ingrandisce;
			base.y -= max(sotto, 0.0) * (1.0 - 1.0 / ingrandisce);
=======
			base.x = 0.5 + (base.x - 0.5) / rifrazione_vetro;
			base.y -= max(sotto, 0.0) * (1.0 - 1.0 / rifrazione_vetro);
>>>>>>> origin/lavoro/stupore
		}
		vec2 uv = clamp(base + w * distortion, vec2(0.001), vec2(0.999));
		float raw = textureLod(depth_tex, uv, 0.0).r;
		float dist = length(view_from_depth(uv, raw, INV_PROJECTION_MATRIX));
		if (raw <= 0.0) {
			dist = 1e3;
		}
		vec3 col = textureLod(screen_tex, uv, clamp(dist * blur_per_meter, 0.0, 4.0)).rgb;
		vec3 sig = (b.absorption + vec3(b.turbidity)) * density;
		vec3 tr = exp(-sig * min(dist, 200.0));
		col = col * tr + b.fog_color * (vec3(1.0) - tr);
		col += water_glow_inscatter(CAMERA_POSITION_WORLD, ray_w, min(dist, 60.0), sig, (b.turbidity + 0.04) * density * glow_scatter);
		// vignettatura
		vec2 q = SCREEN_UV - 0.5;
		col *= 1.0 - vignette * dot(q, q) * 2.0;
		ALBEDO = (any(isnan(col)) || any(isinf(col))) ? b.fog_color : col;
		ALPHA = 1.0;
	}
}
