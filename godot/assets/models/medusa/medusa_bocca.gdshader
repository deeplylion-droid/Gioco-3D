// La bocca: la gola e' la lampada, i denti sono sagome nere davanti alla sua luce.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "medusa_vivo.gdshaderinc"
uniform int parte = 0;                    // 0 gola, 1 denti, 2 labbro strappato
uniform vec3 pelle : source_color = vec3(0.70, 0.76, 0.96);
uniform float luce_gola = 1.1;
varying vec3 r;
varying vec4 dati;
void vertex() { r = CUSTOM0.xyz; dati = vec4(0.0, CUSTOM1.x, 0.0, 0.0); }
void fragment() {
	vec3 nn = normalize(NORMAL);
	float b = battito(1.55);
	float buio = 1.0 - scurisci;
	SPECULAR = 0.5 * buio;
	if (parte == 0) {
		vec3 q = vec3(UV * vec2(1.6, 2.2), 0.3);
		vec4 t = texture(trama, q);
		float fondo = smoothstep(0.15, 0.95, 1.0 - UV.y);                        // V = 1 sul labbro, 0 in fondo alla gola
		float peristalsi = 0.70 + 0.30 * sin(UV.y * 34.0 + TIME * 5.0);
		NORMAL = rilievo(nn, VERTEX, 0.0040 * t.g + 0.0030 * t.b);
		ALBEDO = mix(vec3(0.22, 0.03, 0.07), vec3(0.05, 0.004, 0.015), fondo) * buio;
		ROUGHNESS = 0.14;
		CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.06;
		EMISSION = lei_rosa * mix(lei_rosa, vec3(1.0), 0.45 * fondo) * luce_gola * pow(fondo, 1.5) * peristalsi * (0.35 + 1.1 * b) * (0.45 + 0.9 * t.g) * buio;
	} else if (parte == 1) {
		float alto = clamp(dati.y, 0.0, 1.0);
		float t = texture(trama, r * 9.0).b;
		vec3 avorio = mix(vec3(0.50, 0.40, 0.24), vec3(0.66, 0.60, 0.48), smoothstep(0.1, 0.5, alto + 0.3 * (t - 0.5)));
		ALBEDO = mix(vec3(0.13, 0.015, 0.04), avorio * 0.62, smoothstep(0.03, 0.24, alto)) * mix(0.45, 1.0, t) * buio;
		NORMAL = rilievo(nn, VERTEX, 0.0003 * t);
		ROUGHNESS = mix(0.34, 0.16, alto);
		CLEARCOAT = 0.8; CLEARCOAT_ROUGHNESS = 0.08;
		EMISSION = lei_rosa * 0.05 * luce_gola * smoothstep(0.75, 1.0, alto) * b * buio;
		BACKLIGHT = lei_rosa * 0.10 * alto * buio;
		SSS_STRENGTH = 0.3;
	} else {
		vec4 t = texture(trama, r * 14.0);
		vec3 c = COLOR.rgb * mix(vec3(1.0), pelle, step(0.5, COLOR.b));
		float carne = smoothstep(0.15, 0.45, COLOR.r - COLOR.b);
		NORMAL = rilievo(nn, VERTEX, 0.0022 * t.b + 0.0015 * t.g);
		ALBEDO = mix(c * mix(0.55, 0.9, t.b), vec3(0.24, 0.03, 0.08), carne) * buio;   // il bordo teso e' sbiancato
		ROUGHNESS = mix(0.35, 0.12, carne);
		CLEARCOAT = carne; CLEARCOAT_ROUGHNESS = 0.06;
		EMISSION = lei_rosa * carne * (0.10 + 0.35 * b) * buio;
		SSS_STRENGTH = 0.5;
	}
}
