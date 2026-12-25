shader_type spatial;
// Il vetro del tunnel: spesso, vecchio, bagnato. Prende i riflessi delle lampade (e' illuminato), non la nebbia.
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, specular_schlick_ggx, ambient_light_disabled;
#include "mare_comune.gdshaderinc"
uniform float piede = -29.2;
/** il vetro rotto: centro nel mondo e raggio (0: intero) */
uniform vec4 buco = vec4(0.0);
/** 1: il mare fuori e' spento (chi guarda e' lontano dalle vetrate, MareFuori._process): il vetro si riempie da solo dello stesso mare */
uniform float mare_pieno = 0.0;     // (non «fondo»: e' una variabile di mare_dentro, e il compilatore prende l'uniform)
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	if (buco.w > 0.0) {
		vec3 q = wp - buco.xyz;
		float an = atan(q.y, q.z);
		float r = buco.w * (0.80 + 0.28 * nave_hash(vec2(floor(an * 3.2), 2.0)) - 0.10 * abs(fract(an * 3.2) - 0.5));
		if (length(q) < r) discard;
	}
	vec3 v = CAMERA_POSITION_WORLD - wp;
	float dist = length(v);
	float cs = clamp(abs(dot(normalize(wn), v / dist)), 0.0, 1.0);
	float f = 0.03 + 0.97 * pow(1.0 - cs, 5.0);
	float h = wp.y - piede;
	float lungo = wp.x + wp.z;
	// il calcare e le alghe salgono dal basso, a lingue; le colature del condensato
	float lingue = nave_fbm3(vec2(lungo * 0.9, wp.y * 0.55));
	float alghe = smoothstep(0.75, -0.15, h + (lingue - 0.5) * 1.5);
	float righe = nave_rumore(vec2(lungo * 7.0, wp.y * 0.35)) * nave_rumore(vec2(lungo * 1.7, wp.y * 0.8 + 3.0));
	float velo = smoothstep(0.22, 0.62, righe) * (0.035 + 0.05 * smoothstep(3.0, 0.0, h));
	// le gocce: solo da vicino, solo nel riflesso
	float vicino = smoothstep(5.0, 1.5, dist);
	vec2 g = vec2(lungo, wp.y) * 34.0;
	vec2 ig = floor(g);
	vec2 fg = fract(g) - 0.5 - (vec2(nave_hash(ig), nave_hash(ig + 7.0)) - 0.5) * 0.5;
	float raggio = 0.10 + 0.22 * nave_hash(ig + 21.0);
	float goccia = step(0.62, nave_hash(ig + 3.0)) * smoothstep(raggio, raggio * 0.6, length(fg)) * vicino * smoothstep(3.2, 0.4, h);
	// poche colature lunghe: una goccia che scende e la sua scia
	float col = floor(lungo * 3.2);
	float sorte = nave_hash(vec2(col, 5.0));
	float giu = fract(sorte * 7.0 + nave_moto.w * (0.015 + 0.03 * sorte) + wp.y * 0.21);
	float dl = (fract(lungo * 3.2) - 0.5 + 0.10 * sin(wp.y * 5.0 + col)) / 3.2;
	float riga = step(0.80, sorte) * smoothstep(0.011, 0.004, abs(dl)) * smoothstep(0.0, 0.05, giu) * smoothstep(0.75, 0.1, giu) * smoothstep(9.0, 3.0, dist);
	goccia = max(goccia, riga * 0.8);
	vec3 n = normalize(wn + goccia * 1.6 * vec3(fg.x, fg.y, fg.x) + 0.012 * (nave_rumore(vec2(lungo, wp.y) * 1.4) - 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? n : -n, 0.0)).xyz) ;
	vec3 sporco = mix(vec3(0.030, 0.052, 0.050), vec3(0.016, 0.030, 0.012), alghe);
	float a = clamp(velo + alghe * 0.72 + f * 0.25, 0.0, 0.92);
	ALBEDO = sporco * a;
	ROUGHNESS = mix(0.06, 0.55, alghe);
	SPECULAR = 0.5;
	// il mare accende appena lo sporco, in trasparenza
	vec3 e = mare_arriva(wp) * (velo * 0.10 + alghe * 0.016 + goccia * 0.05);
	// il caldo di dentro, appena, dove si guarda il vetro di taglio
	e += vec3(0.020, 0.011, 0.005) * f * step(0.0, dot(wn, v)) * (0.6 + 0.8 * nave_rumore(vec2(lungo * 0.35, wp.y * 0.5)));
	// da fuori: tutto quello che sta dietro (l'altro ramo illuminato) annega nel mare
	if (dot(wn, v) < 0.0) {
		float t = dot(mare_resta(dist), vec3(0.2, 0.4, 0.4));
		a = 1.0 - (1.0 - a) * t;
		e = e * t + mare_dentro(CAMERA_POSITION_WORLD, -v / dist, dist, 4, FRAGCOORD.xy);
	}
	if (mare_pieno > 0.5) {
		e += mare_dentro(CAMERA_POSITION_WORLD, -v / dist, 72.0, 10, FRAGCOORD.xy) * (1.0 - a);
		a = 1.0;
	}
	EMISSION = e;
	ALPHA = a;
}
