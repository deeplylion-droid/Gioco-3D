// Quello che ti copre gli occhi nella «Visita»: il liquido della pozza che sale sulla lente, e il pollice di lei davanti
// all'occhio sinistro (sfocato, a due centimetri dalla cornea: un'ombra calda sul bordo, dove la luce lo attraversa).
shader_type canvas_item;
uniform vec3 liquido : source_color = vec3(0.9, 0.4, 0.6);
/** 0 sotto lo schermo, 1 tutto coperto. */
uniform float sale = 0.0;
/** Il liquido che si dirada una volta sotto (1 pieno, 0 via). */
uniform float denso = 1.0;
/** 0 via, 1 davanti all'occhio. */
uniform float pollice = 0.0;
uniform float tempo = 0.0;
uniform vec3 pelle : source_color = vec3(0.20, 0.22, 0.33);

float onda(float x, float t) {
	return 0.045 * sin(x * 7.0 + t * 9.0) + 0.028 * sin(x * 17.0 - t * 13.0) + 0.015 * sin(x * 31.0 + t * 21.0);
}

void fragment() {
	vec4 c = vec4(0.0);
	if (sale > 0.0 && denso > 0.0) {
		float y = 1.0 - UV.y;
		float h = sale * 1.25 - 0.08 + onda(UV.x, tempo) * (1.0 - sale * 0.5);
		float m = smoothstep(h + 0.012, h - 0.012, y);
		float schiuma = smoothstep(0.05, 0.0, abs(y - h)) * (1.0 - smoothstep(0.7, 1.0, sale));
		float v = 0.72 + 0.28 * sin(UV.x * 5.0 + sin(UV.y * 7.0 + tempo * 3.0) * 1.4 + tempo * 2.0);
		vec3 l = liquido * v * mix(1.0, 0.45, smoothstep(0.0, 1.0, length(UV - 0.5)));
		c = vec4(mix(l, vec3(1.0), schiuma * 0.35), m * denso);
	}
	if (pollice > 0.0) {
		// il polpastrello: una capsula grande che entra da sinistra e dal basso
		vec2 p = (UV - vec2(0.5)) * vec2(1.7778, 1.0);
		vec2 a = vec2(-1.55 + 0.0, 0.62);
		vec2 b = mix(vec2(-1.75, 0.55), vec2(-0.43, -0.10), pollice);
		vec2 ba = b - a;
		float h = clamp(dot(p - a, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
		float d = length(p - a - ba * h) - 0.44;
		float m = smoothstep(0.075, -0.075, d);
		float orlo = smoothstep(-0.16, 0.02, d) * m;
		float luna = smoothstep(-0.44, 0.0, d);
		vec3 pc = pelle * (0.035 + 0.13 * luna) + vec3(0.75, 0.07, 0.20) * orlo * 0.55;
		c = vec4(mix(c.rgb, pc, m), max(c.a, m));
	}
	COLOR = c;
}
