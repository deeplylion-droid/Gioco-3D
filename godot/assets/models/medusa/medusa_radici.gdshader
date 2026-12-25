// Le radici dei tentacoli e il manubrio, sotto la campana di lei (tools/blender/medusa_radici.py). In basso la stessa carne dei
// tentacoli, in alto la gelatina della campana: le vene luminose le percorrono, e il battito ci scende dentro. Il manubrio pulsa piano.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "medusa_vivo.gdshaderinc"
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_luce : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 r;
varying vec4 dati;                                       // quanto è già campana, occlusione, manubrio (0/1), giro
varying float giu;                                       // manubrio: 0 al soffitto, 1 all'orlo

void vertex() {
	r = CUSTOM0.xyz;
	dati = CUSTOM1;
	giu = CUSTOM0.w;
	// il manubrio respira con la campana: si gonfia col colpo del cuore, e i volant ondeggiano in ritardo
	float m = dati.z * giu * step(0.001, cuore);
	float colpo = battito(0.35 + 0.5 * giu);
	VERTEX += NORMAL * m * (0.016 * colpo + 0.012 * sin(TIME * 1.3 - giu * 3.5 + dati.w * TAU * 2.0) + 0.006 * sin(TIME * 2.1 + dati.w * TAU * 5.0));
}

void fragment() {
	float gela = smoothstep(0.0, 1.0, dati.x);
	float manubrio = dati.z;
	vec3 n = normalize(NORMAL);                          // (cull_disabled: Godot la gira già verso chi guarda)
	vec3 v = normalize(VIEW);
	float vicino = 1.0 - smoothstep(5.0, 9.0, length(VERTEX));
	vec3 t1 = texture(trama, r * 4.0).rgb;
	vec3 t2 = texture(trama, r * 9.0 + 0.37).rgb;
	float b = battito(0.75 + 0.45 * giu * manubrio + 0.25 * (1.0 - dati.x));
	// la carne, come i tentacoli
	vec3 col = texture(tex_colore, UV).rgb;
	vec3 vena = texture(tex_luce, UV).rgb;
	col = mix(col, col * vec3(0.62, 0.20, 0.30), 0.85 * manubrio);
	// pieghe lungo la radice, che si aprono a raggiera nel soffitto
	float raggi = mix(9.0, 28.0, manubrio);
	float onda = cos(dati.w * TAU * raggi + 2.2 * (t1.b - 0.5));
	float nervo = pow(0.5 + 0.5 * onda, 10.0);
	// in cima la radice si perde nella gelatina a dita lunghe, una per nervo: niente orlo tagliato
	float dita = 0.5 + 0.5 * onda + 0.35 * (t2.b - 0.5);
	ALPHA = manubrio > 0.5 ? 1.0 : 1.0 - smoothstep(0.76, 1.0, dati.x) + 0.62 * dita - 0.12;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float h = (0.0016 * onda * mix(0.25 + 0.75 * gela, 0.8, manubrio) + 0.0012 * t1.b) * vicino;
	n = normalize(mix(n, rilievo(n, VERTEX, h), 0.8));
	NORMAL = n;
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float taglio = pow(1.0 - nv, 2.5);
	float occ = smoothstep(0.0, 0.65, dati.y);
	float orlo = manubrio * smoothstep(0.80, 1.0, giu);
	// la gelatina: quasi senza colore suo, accesa da dentro, come la campana intorno
	col = mix(col, vec3(0.20, 0.05, 0.12), 0.85 * gela);
	col = mix(col, vec3(0.42, 0.10, 0.18), 0.55 * orlo);
	col *= mix(1.0, 0.45, manubrio * (1.0 - smoothstep(0.0, 0.7, 0.5 + 0.5 * onda)));          // il fondo delle pieghe
	col *= mix(0.50, 1.0, occ);
	float buio = 1.0 - scurisci;
	float lume = 0.35 + 1.5 * b;
	vec3 gelatina = lei_rosa * vec3(0.85, 0.9, 1.25) * luce * (0.07 + 0.14 * b) * (0.7 + 0.6 * t1.b) + lei_rosa * 0.10 * taglio;
	vec3 nervi = mix(lei_rosa, vec3(1.0, 0.74, 0.82), 0.25) * nervo * luce * lume * mix(0.30 * gela + 0.05, 0.06, manubrio);
	vec3 dentro = lei_rosa * vec3(1.0, 0.35, 0.55) * luce * manubrio * (FRONT_FACING ? 0.010 : 0.030) * (0.4 + 1.6 * b) * (0.5 + t2.g);
	ALBEDO = col * mix(1.0, 0.60, bagnato * 0.8) * buio;
	ROUGHNESS = clamp(mix(0.26, 0.16, max(gela, manubrio * 0.6)) + 0.14 * (t1.b - 0.5), 0.10, 1.0);
	SPECULAR = 0.5 * buio;
	RIM = 0.35; RIM_TINT = 0.7;
	CLEARCOAT = 0.7 * bagnato * buio; CLEARCOAT_ROUGHNESS = 0.12;
	EMISSION = (vena * (1.0 - gela) * (0.45 + 1.9 * b) + gelatina * gela * (1.0 - 0.8 * manubrio) + nervi + dentro + lei_rosa * luce * orlo * (0.015 + 0.09 * b)) * buio;
	SSS_STRENGTH = 0.6;
	BACKLIGHT = vec3(0.6, 0.12, 0.3) * (0.5 + 0.6 * max(gela, orlo)) * mix(1.0, 0.35, manubrio) * buio;
}
