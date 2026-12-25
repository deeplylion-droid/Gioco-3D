// Solo nel lampo e sotto la grande onda, quando i buchi versano davvero (in calma non c'è: la pioggia si vede davanti alle luci). La colonna di pioggia vista da lontano: un nastro per buco, girato verso chi guarda e lungo la verticale vera, con le
// strisce che corrono in giù. Tiene insieme le gocce (pioggia_buco), che da sole a quindici metri sono puntini.
// La base dell'istanza: x e z le misure del buco, y quanto è alta la caduta.
// (senza nebbia: su un quadrato che si somma la nebbia disegnava una tenda lattiginosa)
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 tinta : source_color = vec3(0.62, 0.74, 0.9);
uniform vec3 rosa : source_color = vec3(1.0, 0.3, 0.62);
varying vec2 v_m;       // metri: di lato, dall'alto
varying float v_largo;
varying float v_seme;
varying float v_rosa;
varying float v_alto;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 giu = normalize(nave_giu.xyz);
	float lungo = MODEL_MATRIX[1].y / max(-giu.y, 0.2);
	float k = UV.y;
	vec3 p = o + giu * k * lungo;
	vec3 lato = normalize(cross(giu, CAMERA_POSITION_WORLD - p));
	v_largo = 0.5 * mix(MODEL_MATRIX[2].z, MODEL_MATRIX[0].x, abs(lato.x)) * (1.0 + 0.25 * k);
	v_m = vec2((UV.x * 2.0 - 1.0) * v_largo, k * lungo);
	p += lato * v_m.x;
	v_seme = o.x * 3.7 + o.z;
	v_alto = k;
	vec3 dl = nave_richiamo.xyz - p;
	v_rosa = nave_richiamo.w * 5.0 / (2.0 + dot(dl, dl));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
float strisce(float fitte, float t, float seme) {
	float x = v_m.x * fitte;
	float c = floor(x);
	float h = nave_hash(vec2(c, seme));
	float y = v_m.y * (0.5 + 0.5 * h) - t * (6.0 + 4.0 * h) + h * 31.0;
	float s = smoothstep(0.35, 0.95, nave_rumore(vec2(y, c * 7.3 + seme)));
	float netta = s * smoothstep(0.5, 0.1, abs(fract(x) - 0.5));
	// più fitte dei pixel: resta la media, niente sfarfallio
	return mix(0.22, netta, smoothstep(0.6, 0.2, fwidth(x)));
}
void fragment() {
	float t = nave_moto.w;
	float a = strisce(26.0, t, v_seme) * 0.6 + strisce(61.0, t, v_seme + 5.0) * 0.5;
	// raffiche: la colonna non è mai uguale
	a *= 0.55 + 0.9 * nave_rumore(vec2(v_m.y * 0.35 - t * 2.6, v_seme));
	float bordo = abs(v_m.x) / v_largo;
	a *= smoothstep(1.0, 0.25, bordo + 0.25 * nave_rumore(vec2(v_m.x * 3.0 + v_seme, v_m.y * 0.8 - t * 3.0)));
	a *= smoothstep(0.0, 0.03, v_alto) * smoothstep(1.8, 5.0, -VERTEX.z);
	a *= nave_acqua.x * (1.0 - nave_acqua.w);
	ALBEDO = (tinta * 0.85 * nave_lampo + vec3(0.09, 0.2, 0.19) * nave_onda.x + rosa * v_rosa * 0.12) * a;
}
