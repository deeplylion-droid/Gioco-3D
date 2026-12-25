// Muri, soffitto, passerella e vasche della stanza delle pozze: lo stesso aspetto dei materiali di prima (texture
// triplanari nel mondo) più la luce delle pozze, che è nel passaggio opaco: così i riflessi dell'acqua la vedono.
// Le superfici sono scatole allineate agli assi: basta un piano solo per punto (3 letture invece di 9).
shader_type spatial;
#include "res://shaders/pozze/pozze_luce.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruvido_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform float scala = 1.0;
uniform float ruvido = 1.0;
uniform float metallo = 0.0;
/** Il canale della ruvidità (1 = verde) e se il blu porta il metallo. */
uniform bool ruvido_verde = false;
/** Quanto la superficie rende della luce delle pozze (le grate scure, di più). */
uniform float resa = 1.0;

/** Quanto è bagnata: il riflesso della vetrata. */
uniform float lucido = 0.0;

varying vec3 v_mondo;
varying vec3 v_norm;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_norm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(v_norm);
	vec3 a = abs(n);
	vec3 q = v_mondo * scala;
	vec2 uv;
	vec3 tg;
	vec3 su;
	if (a.y > a.x && a.y > a.z) {
		uv = q.xz;
		tg = vec3(1.0, 0.0, 0.0);
		su = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		uv = vec2(q.z, -q.y);
		tg = vec3(0.0, 0.0, 1.0);
		su = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(q.x, -q.y);
		tg = vec3(1.0, 0.0, 0.0);
		su = vec3(0.0, 1.0, 0.0);
	}
	vec3 col = texture(albedo_tex, uv).rgb * tinta;
	vec2 nm = texture(normal_tex, uv).rg * 2.0 - 1.0;
	vec3 r = texture(ruvido_tex, uv).rgb;
	vec3 nw = normalize(tg * nm.x + su * nm.y + n * sqrt(max(1.0 - dot(nm, nm), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = min(col, vec3(1.0));
	ROUGHNESS = ruvido * (ruvido_verde ? r.g : r.r);
	METALLIC = metallo * (ruvido_verde ? r.b : 1.0);
	vec3 p = (mondo_a_griglia * vec4(v_mondo, 1.0)).xyz;
	// (la normale della texture piega appena la luce: le fughe delle piastrelle si leggono anche al buio)
	float rilievo = clamp(0.72 + 0.28 * dot(nw, n) + dot(nw - n, vec3(0.0, -1.0, 0.0)) * 0.5, 0.2, 1.5);
	EMISSION = min(col, vec3(1.0)) * resa * pozze_luce(p, n) * rilievo;
	if (lucido > 0.0 && p.y > -0.012) {
		vec3 v = normalize(v_mondo - CAMERA_POSITION_WORLD);
		vec3 nr = normalize(mix(n, nw, 0.35));
		float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(nr, -v), 0.0, 1.0), 4.0);
		vec3 d = (mondo_a_griglia * vec4(reflect(v, nr), 0.0)).xyz;
		EMISSION += pozze_riflesso(p, d) * f * lucido * (1.0 - 0.6 * ROUGHNESS);
	}
}
