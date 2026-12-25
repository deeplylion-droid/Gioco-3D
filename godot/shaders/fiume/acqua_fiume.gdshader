// L'acqua del fiume lento (docs/visione/reparti/risalita_fiume.md, 3). Viene da water_flow (addon acqua) e si legge in
// quattro stati: corrente (scorre e riflette), gonfia (una gobba liscia: lui), specchio (calma = 1: lei), rosa.
// I metri del flusso arrivano già integrati (metri): cambiare velocità non fa saltare le onde.
// UV.x = metri lungo / 5; UV.y = 0..1 di traverso nei nastri, metri / 5 nelle lastre delle conche.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_occlusion_disabled;

#include "res://addons/acqua/shaders/water_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://shaders/fiume/riflessi_acqua.gdshaderinc"

uniform sampler2D normal_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_tex : filter_linear_mipmap, repeat_enable;

/** Metri di corrente passati (integrati da FiumeAcqua). */
uniform float metri = 0.0;
/** Quanto di quei metri si sposta questa acqua (le conche quasi niente). */
uniform float scorre = 1.0;
uniform bool lastra = false;
uniform float largo = 3.18;
/** 0 = corrente, 1 = specchio. */
uniform float calma : hint_range(0.0, 1.0) = 0.0;
uniform float onda = 0.2;
uniform float ruvida : hint_range(0.0, 1.0) = 0.07;
uniform vec3 assorbe = vec3(1.15, 0.62, 0.66);
uniform vec3 torbida : source_color = vec3(0.012, 0.022, 0.02);
uniform vec3 foam_color : source_color = vec3(0.5, 0.54, 0.52);
uniform float bordo_schiuma = 0.35;
/** I corpi nell'acqua: x, z del mondo, raggio (m), altezza della gobba (m). */
uniform vec4 corpi[4];
/** Dove vanno i corpi: x, z del verso, quanto è forte la scia, quanta schiuma. */
uniform vec4 versi[4];
uniform int passi_riflesso = 16;
uniform float lontano_riflesso = 26.0;
uniform vec3 riserva : source_color = vec3(0.012, 0.013, 0.016);
uniform float rosa = 1.0;
/** La volta di stelle della Galleria, riflessa per calcolo: quota del mondo (0 forza = niente). */
uniform sampler2D stelle_tex : filter_linear_mipmap, repeat_enable;
uniform float stelle_forza = 0.0;
uniform float stelle_quota = 0.0;
uniform vec4 stelle_piano = vec4(0.0, 0.0, 0.125, 0.125);   // origine xz del mondo, scala uv
uniform vec4 stelle_zona = vec4(0.0);                        // min x, min z, max x, max z del soffitto (locali del fiume)
uniform float stelle_onda = -10.0;
uniform vec3 stelle_colore : source_color = vec3(0.62, 1.0, 0.46);
uniform mat4 al_fiume = mat4(1.0);
/** I fari sommersi più vicini (posizione nel mondo, forza): la loro luce nell'acqua torbida. */
uniform vec4 fari[6];
uniform vec3 faro_colore : source_color = vec3(0.84, 0.93, 0.80);
uniform float faro_alone = 0.035;

varying vec3 v_mondo;
varying vec2 v_lungo;

float gobba(vec2 p, out vec2 pend, out float bianca) {
	float h = 0.0;
	pend = vec2(0.0);
	bianca = 0.0;
	for (int i = 0; i < 4; i++) {
		if (corpi[i].z > 0.0) {
		vec2 q = p - corpi[i].xy;
		vec2 v = versi[i].xy;
		float lungo = dot(q, v);
		vec2 lat = q - v * lungo;
		// la gobba: più lunga che larga, col fronte ripido
		float r = corpi[i].z;
		vec2 sc = vec2(lungo / (r * (lungo > 0.0 ? 0.75 : 1.7)), length(lat) / r);
		float g = corpi[i].w * exp(-dot(sc, sc));
		h += g;
		vec2 dl = v * (-2.0 * lungo / pow(r * (lungo > 0.0 ? 0.75 : 1.7), 2.0)) - 2.0 * lat / (r * r);
		pend += g * dl;
		// la scia: due creste a V dietro
		float dietro = -lungo;
		float forza = versi[i].z;
		if (forza > 0.0 && dietro > 0.0 && dietro < 9.0) {
			float l = length(lat);
			float dove = r * 0.35 + dietro * 0.3;
			float d = (l - dove) / (0.1 + dietro * 0.035);
			float a = forza * exp(-d * d) * exp(-dietro * 0.32) * smoothstep(0.0, 0.5, dietro);
			vec2 fuori = l > 0.001 ? lat / l : vec2(0.0);
			h += a * 0.03;
			pend += fuori * (-d) * a * 0.5;
			bianca = max(bianca, versi[i].w * a);
		}
		}
	}
	return h;
}

// La luce di un faro diffusa lungo la strada nell'acqua (come water_glow_inscatter): un alone, non un punto.
vec3 aloni(vec3 o, vec3 d, float len) {
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (fari[i].w > 0.001) {
		vec3 ol = fari[i].xyz - o;
		float t0 = dot(ol, d);
		float h = max(length(ol - d * t0), 0.09);
		float ang = atan((len - t0) / h) + atan(t0 / h);
		float tc = clamp(t0, 0.0, len);
		float dc = length(o + d * tc - fari[i].xyz);
		acc += exp(-assorbe * (tc * 0.8 + dc)) * (ang / h) * fari[i].w * (1.0 - smoothstep(1.6, 3.2, dc));
		}
	}
	return acc * faro_colore * faro_alone;
}

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_lungo = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xz + vec2(1e-6));
	vec2 pend;
	float b;
	float h = gobba(v_mondo.xz, pend, b);
	h += 0.008 * sin(v_mondo.x * 1.1 + water_time * 0.9) * sin(v_mondo.z * 0.9 - water_time * 0.7) * (1.0 - calma);
	VERTEX.y += h;
	v_mondo.y += h;
}

vec2 pend_nm(sampler2D tex, vec2 uv) {
	vec2 n = texture(tex, uv).rg * 2.0 - 1.0;
	return n / sqrt(max(1.0 - dot(n, n), 0.04));
}

void fragment() {
	vec2 uvm = lastra ? UV * 5.0 : vec2(UV.x * 5.0, UV.y * largo);
	float traverso = lastra ? 0.0 : abs(UV.y * 2.0 - 1.0);
	float m = metri * scorre;
	float mosso = 1.0 - calma;
	// tre onde: lunghe, medie, increspature; sul bordo la corrente rallenta e si increspa
	vec2 s = pend_nm(normal_a, vec2(uvm.x - m, uvm.y) * vec2(0.23, 0.36)) * onda;
	s += pend_nm(normal_b, vec2(uvm.x - m * 1.15, uvm.y + 0.37) * vec2(0.62, 1.0)) * onda * (0.45 + traverso * 0.5);
	s += pend_nm(normal_b, vec2(uvm.x - m * 0.85 + 0.5, uvm.y * 1.3) * 1.9 + water_time * 0.02) * onda * 0.3;
	float lontano = length(v_mondo - CAMERA_POSITION_WORLD);
	s *= mix(1.0, 0.012, calma) * mix(1.0, 0.4, smoothstep(3.0, 16.0, lontano));
	vec2 trav = vec2(-v_lungo.y, v_lungo.x);
	vec2 pm = v_lungo * s.x + trav * s.y;
	vec2 pg;
	float bianca;
	gobba(v_mondo.xz, pg, bianca);
	pm -= pg;
	// gli anelli delle gocce, che nello specchio si vedono bene
	vec3 gocce = water_drop_rings(v_mondo.xz);
	pm += gocce.xy;
	vec3 n = normalize(vec3(-pm.x, 1.0, -pm.y));
	vec3 vista = normalize(CAMERA_POSITION_WORLD - v_mondo);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float nv = clamp(dot(n, vista), 0.02, 1.0);

	// la schiuma prende luce come il resto: al buio non c'è
	vec2 fuv = vec2(uvm.x * 0.35 - m * 0.35, uvm.y * 1.4);
	float f1 = texture(foam_tex, fuv).r;
	float f2 = texture(foam_tex, fuv * vec2(0.6, 1.3) + vec2(0.31 - m * 0.12, 0.17)).r;
	float trama = max(f1, f2 * 0.9);
	float schiuma = smoothstep(0.35, 0.85, smoothstep(0.8, 1.0, traverso) * (0.35 + trama) * bordo_schiuma * 2.0) * mosso;
	schiuma = max(schiuma, smoothstep(0.35, 0.8, bianca * (0.35 + trama)));

	// quello che sta sotto, per quanta acqua c'è in mezzo
	vec2 ruv = clamp(SCREEN_UV + s * 0.02, vec2(0.001), vec2(0.999));
	float d1 = textureLod(depth_tex, ruv, 0.0).r;
	vec3 sotto = rif_vista_da_profondita(ruv, d1, INV_PROJECTION_MATRIX);
	if (sotto.z > VERTEX.z) {
		ruv = SCREEN_UV;
		sotto = rif_vista_da_profondita(ruv, textureLod(depth_tex, ruv, 0.0).r, INV_PROJECTION_MATRIX);
	}
	float strada = clamp(length(sotto - VERTEX), 0.0, 6.0) * 0.8;
	vec3 passa = exp(-assorbe * strada);
	float fres = water_env_fresnel(ruvida, nv);
	vec3 col = textureLod(screen_tex, ruv, 0.0).rgb * passa + torbida * (1.0 - passa);
	vec3 giu = refract(-vista, normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.6)), 1.0 / WATER_IOR);
	col += aloni(v_mondo, giu, strada + 0.1);
	if (rosa > 0.0 && water_glow_count > 0) {
		col += water_glow_inscatter(v_mondo, giu, strada + 0.2, assorbe * 0.6, 0.35) * rosa;
	}

	// i riflessi: la marcia sullo schermo, le stelle per calcolo, un fondo scuro
	vec3 rw = reflect(-vista, n);
	rw.y = max(rw.y, 0.02);
	rw = normalize(rw);
	vec3 rif = riserva;
	if (stelle_forza > 0.0) {
		// (il punto del soffitto dove va il raggio, nel sistema del fiume: la stessa lettura di volta_stelle.gdshader)
		vec3 o = (al_fiume * vec4(v_mondo, 1.0)).xyz;
		vec3 dl = (al_fiume * vec4(rw, 0.0)).xyz;
		vec3 q = o + dl * ((stelle_quota - o.y) / max(dl.y, 0.02));
		if (q.x > stelle_zona.x && q.z > stelle_zona.y && q.x < stelle_zona.z && q.z < stelle_zona.w) {
			vec2 sc = vec2(stelle_piano.z, stelle_piano.w);
			float lod = mosso * 3.5 + length(q - o) * 0.05;
			vec3 m = textureLod(stelle_tex, (q.xz - stelle_piano.xy) * sc, lod).rgb;
			m.r *= 1.0 + 0.9 * lod;
			float da = stelle_onda - q.z - m.g * 1.6;
			rif += stelle_colore * m.r * stelle_forza * smoothstep(0.0, 0.7, da) * 1.6;
		}
	}
	int passi = water_quality <= 0 ? 0 : (water_quality == 1 ? passi_riflesso / 2 : passi_riflesso);
	float sf = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec4 r = rif_marcia(VERTEX, normalize((VIEW_MATRIX * vec4(rw, 0.0)).xyz), PROJECTION_MATRIX, INV_PROJECTION_MATRIX,
			INV_VIEW_MATRIX, v_mondo.y - 0.02, passi, lontano_riflesso, mosso * 2.4, 0.5 + (sf - 0.5) * 0.2);
	rif = mix(rif, r.rgb, r.a);

	ALBEDO = mix(vec3(0.004), foam_color, schiuma);
	EMISSION = col * (1.0 - fres) * (1.0 - schiuma) + rif * fres * (1.0 - schiuma);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	ROUGHNESS = mix(mix(ruvida, 0.02, calma), 0.75, schiuma);
	SPECULAR = 0.354;
	METALLIC = 0.0;
	ALPHA = lastra ? 1.0 : smoothstep(0.0, 0.05, 1.0 - traverso);
}
