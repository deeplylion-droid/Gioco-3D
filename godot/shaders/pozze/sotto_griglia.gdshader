// La vetrata vista da sotto, nel mare («La visita», squadra infermeria): le venticinque pozze sono finestre accese in un
// soffitto nero; quelle spente sono buchi. Un piano solo, grande, con gli stessi 25 colori della stanza.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
global uniform float water_time;
global uniform sampler2D water_noise_tex;
global uniform sampler3D water_caustics_tex;

uniform vec4 pozze[25];
uniform float energia = 1.0;
/** Metri d'acqua fra gli occhi e il soffitto: i bordi si sfocano e il colore si spegne verso il nero-verde. */
uniform float torbido = 0.13;
varying vec3 v_loc;

void vertex() {
	v_loc = VERTEX;
}

void fragment() {
	vec2 p = v_loc.xz;
	float t = water_time;
	float dist = length(VERTEX);
	vec2 onda = vec2(texture(water_noise_tex, p * 0.31 + vec2(t * 0.04, 0.0)).r, texture(water_noise_tex, p * 0.31 + vec2(0.4, t * 0.035)).r) - 0.5;
	vec2 onda2 = vec2(texture(water_noise_tex, p * 1.3 + vec2(t * 0.09, 0.0)).r, texture(water_noise_tex, p * 1.3 + vec2(0.7, t * 0.08)).r) - 0.5;
	vec2 q = p + onda * 0.16 + onda2 * 0.07;
	vec2 k = floor(q / 1.1 + 2.5);
	vec3 c = vec3(0.0);
	float sf = 0.025 + 0.030 * dist;
	if (k.x >= 0.0 && k.y >= 0.0 && k.x <= 4.0 && k.y <= 4.0) {
		vec2 d = abs(q - (k - 2.0) * 1.1);
		float m = (1.0 - smoothstep(0.5 - sf, 0.5 + sf * 0.4, d.x)) * (1.0 - smoothstep(0.5 - sf, 0.5 + sf * 0.4, d.y));
		float ca = textureLod(water_caustics_tex, vec3(p * 0.55 + onda * 0.3, t * 0.2), 0.0).r;
		vec4 z = pozze[int(k.y) * 5 + int(k.x)];
		c = z.rgb * m * (0.55 + 2.6 * ca * ca + 0.9 * (1.0 - smoothstep(0.0, 0.6, length(d))));
		// una pozza spenta: il bordo del buco, appena
		c += vec3(0.004, 0.007, 0.008) * m * (1.0 - step(0.02, dot(z.rgb, vec3(1.0))));
	}
	vec3 acqua = exp(-vec3(1.5, 0.75, 0.70) * torbido * dist);
	ALBEDO = c * energia * acqua + vec3(0.0010, 0.0024, 0.0032);
}
