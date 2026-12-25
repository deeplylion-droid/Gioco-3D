shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Il mazzo di mattonelle (pavimenti, docce, vasche). Non si crea a mano: Superfici.materiale(nome, zona).
#include "res://addons/superfici/superficie.gdshaderinc"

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

varying vec3 v_p;
varying vec3 v_n;
varying vec3 v_q;
varying vec3 v_m;
varying vec4 v_bordi;
varying vec3 v_col;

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
	sup_mazzo(s, per_lato, scacchi ? tinta_due : tinta, fuga, fuga_meta, inclina, rotte, mancanti, rimesse, tinta_rimesse, origine);
	if (usa_vertici) {
		s.alb *= v_col;
	}
	sup_mani(s);
	sup_mare(s);
	sup_pozza(s);
	sup_marea(s);
	sup_polvere(s);
	sup_bagna(s);
	sup_lei_cresce(s);
	ALBEDO = s.alb;
	ROUGHNESS = clamp(s.rgh, 0.08, 1.0);
	METALLIC = s.met;
	SPECULAR = 0.5;
	AO = s.cav;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = s.emi;
	NORMAL = sup_normale(s, T, B, VIEW_MATRIX);
}
