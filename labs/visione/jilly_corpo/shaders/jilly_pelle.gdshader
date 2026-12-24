shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/jilly_vivo.gdshaderinc"
uniform bool con_texture = true;
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_ditate : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.70, 0.76, 0.96);
uniform float crepe : hint_range(0.0, 1.0) = 0.35;
uniform float bagnato : hint_range(0.0, 1.0) = 0.8;
uniform float luce_interna : hint_range(0.0, 2.0) = 0.6;
uniform float capillari : hint_range(0.0, 1.0) = 0.35;
uniform float denti_sotto : hint_range(0.0, 1.0) = 0.0;
uniform float polvere : hint_range(0.0, 1.0) = 0.0;
uniform float ditate : hint_range(0.0, 1.0) = 0.6;
uniform float sporco : hint_range(0.0, 1.0) = 0.8;
varying vec3 r;
varying vec4 dati;

void vertex() {
	r = vec3(CUSTOM0.x, CUSTOM0.y, CUSTOM0.w);
	dati = CUSTOM1;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float liscio = 1.0 - clamp(dati.z, 0.0, 1.0);
	vec4 t1 = texture(trama, r * 2.1 + 0.13);
	vec4 t2 = texture(trama, r * 5.7 + 0.41);
	vec3 col = con_texture ? texture(tex_colore, UV).rgb * tinta : COLOR.rgb * tinta;
	// --- il vinile: ingiallito a chiazze, consumato, con la cucitura dello stampo e le ditate dei bambini
	col *= mix(vec3(1.0), vec3(0.90, 0.84, 0.70), smoothstep(0.50, 0.85, t1.b) * 0.45);
	float macchia = smoothstep(0.42, 0.80, texture(trama, vec3(r.x * 1.9, r.y * 0.55, r.z * 1.9) + 0.27).b);
	col *= mix(1.0, 0.52, macchia * sporco);
	float graffi = smoothstep(0.80, 1.0, texture(trama, vec3(r.x * 1.3, r.y * 17.0, r.z * 1.7)).g) * smoothstep(0.45, 0.7, t2.b);
	float cucitura = exp(-pow((r.z - 0.012 - 0.004 * sin(r.y * 23.0)) / 0.0017, 2.0)) * smoothstep(2.72, 2.80, r.y);
	float mano = texture(tex_ditate, r.xy * 1.6 + vec2(0.31, 0.0)).r * ditate * smoothstep(0.0, 0.15, r.z);
	float ruvido = mix(0.34, 0.26, bagnato) + 0.16 * (t2.b - 0.5) + 0.12 * macchia * sporco + 0.22 * graffi + 0.20 * mano;
	// --- dove cede: intorno all'occhio, poi il collo
	float d_occhio = length((r - vec3(0.0, 3.925, 0.30)) * vec3(1.0, 1.0, 0.55));
	float sforzo = max(1.0 - smoothstep(0.17, 0.20 + 0.26 * crepe, d_occhio), 0.75 * (1.0 - smoothstep(0.0, 0.16, abs(r.y - 3.42))));
	float st = clamp(crepe * (1.7 * sforzo + 0.9 * (t1.b - 0.45)), 0.0, 1.0) * liscio;
	float larga = 0.030 + 0.13 * st * st;
	float crepa = (1.0 - smoothstep(larga * 0.55, larga, t1.r)) * smoothstep(0.03, 0.16, st);
	float labbro = exp(-pow((t1.r - larga * 1.25) / (0.02 + larga * 0.3), 2.0)) * smoothstep(0.03, 0.16, st);
	// --- acqua: gocce (celle 3D tagliate dalla superficie) e rivoli che scendono
	float rg = mix(0.10, 0.40, smoothstep(0.30, 0.75, t1.b)) * bagnato;
	float a_g = texture(trama, r * 6.5 + 0.77).a;
	float goccia = rg > 0.03 ? sqrt(max(1.0 - (a_g * a_g) / (rg * rg), 0.0)) : 0.0;
	float rivolo = smoothstep(0.55, 0.95, texture(trama, vec3(r.x * 3.1, r.y * 0.33 + tempo * 0.035, r.z * 3.1)).g) * bagnato;
	// --- i denti che premono da dentro
	float yb = 3.700 + 1.05 * r.x * r.x;
	float arco = exp(-pow((r.y - yb) / 0.020, 2.0)) * (1.0 - smoothstep(0.10, 0.145, abs(r.x))) * smoothstep(0.12, 0.2, r.z);
	float dente = pow(abs(cos(r.x * PI / 0.026 + 0.6 * sin(r.x * 31.0))), 0.7);
	float preme = denti_sotto * arco;
	float h = 0.0011 * goccia + 0.0007 * rivolo - 0.0045 * crepa + 0.0013 * labbro * st + 0.0006 * cucitura + 0.0100 * preme * dente - 0.0003 * graffi;
	NORMAL = rilievo(n, VERTEX, h);
	if (con_texture) { NORMAL_MAP = texture(tex_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.0; }
	// --- la luce di dentro
	float cuore = length(r - vec3(0.0, 2.30, 0.0));
	float b = battito(cuore);
	float respiro = 0.30 + 0.70 * b;
	float vene = pow(t2.g, 1.6);
	float vicino = 1.0 - smoothstep(0.185, 0.42, d_occhio);
	float cap = vene * vicino * capillari * liscio;
	col = mix(col, col * vec3(0.55, 0.14, 0.32), clamp(cap * 1.4, 0.0, 0.9));
	col = mix(col, vec3(0.80, 0.80, 0.90), clamp(0.75 * preme * dente + 0.14 * labbro * st, 0.0, 0.9));   // il vinile teso sbianca
	float dal_basso = exp(-max(r.y - 2.66, 0.0) / 0.22);
	vec3 cupo = rosa * rosa * vec3(1.0, 0.6, 0.85);                                           // piu' in fondo, piu' saturo
	vec3 luce = cupo * luce_interna * respiro * (dati.x * (0.025 + 0.20 * vene * liscio + 0.10 * b) + 0.85 * dal_basso + 0.10 * exp(-max(d_occhio - 0.17, 0.0) / 0.05) + 0.16 * cap + 1.3 * preme * (1.0 - dente));
	luce += rosa * luce_interna * respiro * 0.07 * st * exp(-t1.r / (larga * 1.8 + 0.02));                    // la luce che scappa dai bordi della crepa
	if (crepa > 0.004) {
		// dentro la crepa: tre strati di carne accesa, più in fondo di 9 mm l'uno (parallasse vera)
		vec3 nr = normalize(cross(dFdy(r), dFdx(r)));
		if (dot(cross(dFdy(VERTEX), dFdx(VERTEX)), n) < 0.0) { nr = -nr; }
		vec3 tv = (v - n * dot(n, v)) / max(dot(n, v), 0.25);
		vec3 vr = sposta(tv, VERTEX, r);
		vec3 carne = vec3(0.0);
		for (int i = 1; i <= 3; i++) {
			float z = 0.009 * float(i);
			float f = texture(trama, (r - nr * z - vr * z) * 8.0 + vec3(0.0, -tempo * 0.02, 0.0)).g;
			carne += mix(rosa, vec3(1.0, 0.55, 0.66), 0.5 * f * f) * (0.03 + 0.62 * f * f) * exp(-0.65 * float(i - 1));
		}
		luce = mix(luce, carne * (0.30 + 0.9 * b) * (0.25 + 0.75 * luce_interna), crepa);
		col = mix(col, vec3(0.05, 0.004, 0.014), crepa);
	}
	// --- polvere e sale (la statua vera)
	float su = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	float polv = polvere * clamp(smoothstep(0.05, 0.75, su) * 0.8 + 0.35 * t2.b, 0.0, 1.0) * (1.0 - 0.8 * mano);
	col = mix(col, vec3(0.30, 0.29, 0.27), polv * 0.7);
	ruvido = mix(ruvido, 0.92, polv);
	float buio = 1.0 - scurisci;
	ALBEDO = col * buio;
	ROUGHNESS = clamp(mix(ruvido, 0.10, max(goccia > 0.02 ? 0.9 : 0.0, 0.8 * rivolo)), 0.06, 1.0);
	SPECULAR = 0.5 * buio;
	CLEARCOAT = 0.55 * bagnato * (1.0 - polv) * (1.0 - crepa) * buio;
	CLEARCOAT_ROUGHNESS = 0.12 + 0.30 * mano + 0.25 * t1.b;
	EMISSION = luce * buio;
	SSS_STRENGTH = 0.30 + 0.35 * dati.x;
	SSS_TRANSMITTANCE_COLOR = vec4(rosa, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.09;
	SSS_TRANSMITTANCE_BOOST = 0.25;
	BACKLIGHT = rosa * 0.35 * dati.x * buio;
}
