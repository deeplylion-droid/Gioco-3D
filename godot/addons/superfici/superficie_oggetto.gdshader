shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Gli oggetti smettono di essere ospiti: le loro texture, e sopra quello che la nave ha fatto alla stanza dove stanno: la stessa
// riga del mare, le colature, l'umido che sale dal pavimento, la polvere sui piani, e da vicino la grana che alle texture manca.
// Lo mette Superfici.converti(radice, zona).
#include "res://addons/superfici/superficie.gdshaderinc"

group_uniforms oggetto;
uniform sampler2D col_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
/** r occlusione, g ruvidita', b metallo (come nei glTF) */
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colore : source_color = vec3(1.0);
uniform float ruvido = 1.0;
uniform float ferroso = 0.0;
uniform float rilievo = 1.0;
uniform bool con_occlusione = false;
/** la grana fine da vicino: strato della biblioteca e quanto */
uniform int grana_strato = 9;
uniform float grana : hint_range(0.0, 1.0) = 0.5;
/** quanta polvere sui piani */
uniform float polvere : hint_range(0.0, 1.0) = 0.45;

varying vec3 v_p;
varying vec3 v_n;
varying vec4 v_col;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_col = COLOR;
}

void fragment() {
	vec3 ng = normalize(v_n);
	vec3 T;
	vec3 B;
	sup_assi(ng, T, B);
	Sup s = sup_spoglia(v_p, ng, vec2(dot(v_p, T), -dot(v_p, B)), VERTEX);
	vec3 orm = texture(orm_tex, UV).rgb;
	s.alb = texture(col_tex, UV).rgb * colore;
	if (usa_vertici) {
		s.alb *= v_col.rgb;
	}
	s.rgh = clamp(orm.g * ruvido, 0.05, 1.0);
	s.met = orm.b * ferroso;
	s.cav = con_occlusione ? orm.r : 1.0;
	vec2 nt = (texture(nrm_tex, UV).rg * 2.0 - 1.0) * rilievo;
	float vicino = 1.0 - smoothstep(0.6, 2.2, s.dist);
	if (sup_qualita > 0 && vicino * grana > 0.0) {
		vec4 g = textureGrad(bib_b, vec3(UV * 7.0, float(grana_strato)), dFdx(UV) * 7.0, dFdy(UV) * 7.0);
		nt += (g.rg * 2.0 - 1.0) * grana * vicino;
		s.rgh = clamp(s.rgh + (g.b - 0.46) * 0.5 * grana * vicino, 0.05, 1.0);
	}
	// la polvere sta dove nessuno tocca: sui piani, e un po' nei punti bassi del rilievo
	vec3 n0 = normalize((INV_VIEW_MATRIX * vec4(normalize(TANGENT * nt.x + BINORMAL * nt.y + NORMAL), 0.0)).xyz);
	float piano = smoothstep(0.55, 0.95, n0.y) * polvere;
	float ruggine = clamp(s.mem.g * forza_ferro, 0.0, 1.0);
	// (i rumori si leggono solo sui piani, dove c'e' ruggine e vicino alla riga del mare)
	if (piano > 0.0 || ruggine > 0.0 || marea.x - (s.p.y - dot(s.p.xz, marea_pende)) >= -0.3) {
		sup_rumori(s);
	}
	float su = piano * smoothstep(0.30, 0.62, s.n1 * 0.6 + s.n2 * 0.4);
	su *= 1.0 - clamp(s.mem.r * 2.0, 0.0, 1.0);
	s.alb = mix(s.alb, vec3(0.20, 0.19, 0.17), su * 0.7);
	s.rgh = mix(s.rgh, 0.95, su);
	s.met *= 1.0 - su;
	// l'umido sale dal pavimento bagnato e l'acqua cola addosso a chi sta sotto una perdita
	float a = s.mem.r * forza_acqua;
	s.bagnato = max(s.bagnato, smoothstep(0.25, 0.9, a) * 0.75);
	s.alb = mix(s.alb, s.alb * vec3(0.70, 0.52, 0.36), ruggine * 0.6 * smoothstep(0.3, 0.6, s.n2));
	s.n = vec2(0.0);
	sup_marea(s);
	float piega = bagna(s.alb, s.rgh, s.bagnato, poroso);
	ALBEDO = s.alb;
	ROUGHNESS = clamp(s.rgh, 0.08, 1.0);
	METALLIC = s.met;
	SPECULAR = 0.5;
	AO = s.cav;
	AO_LIGHT_AFFECT = 0.3;
	NORMAL = normalize(TANGENT * nt.x * piega + BINORMAL * nt.y * piega + NORMAL);
}
