// Vetro della cupola: scuro, lucido, con i rivoli di pioggia che scendono.
// "lampo" lo muove il nodo Tempesta: il vetro bagnato si accende un poco col lampo.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.05, 0.065, 0.08);
uniform float opacita = 0.14;
uniform float pioggia = 1.0;
uniform float lampo = 0.0;
uniform vec3 colore_lampo : source_color = vec3(0.72, 0.8, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }

// Gocce che scendono in colonne (coordinate: x = intorno alla cupola, y = in alto).
float rivoli(vec2 uv, float t) {
	vec2 cella = vec2(floor(uv.x), 0.0);
	float h = hash(cella);
	float y = uv.y + t * (0.4 + h * 0.8) + h * 10.0;
	vec2 f = vec2(fract(uv.x) - 0.5, fract(y) - 0.5);
	float goccia = smoothstep(0.12, 0.0, length(f * vec2(1.0, 2.2)));
	float scia = smoothstep(0.05, 0.0, abs(f.x)) * smoothstep(-0.5, 0.4, f.y) * 0.35;
	return (goccia + scia) * step(0.35, hash(cella + floor(y)));
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = vec2(atan(wp.x, wp.z) * 40.0, wp.y * 6.0);
	// l'orologio della nave: i rivoli si fermano quando il mare trattiene il fiato
	float t = nave_moto.w;
	float r = (rivoli(uv, t) + rivoli(uv * 1.7 + 3.1, t * 1.3) * 0.6) * pioggia;
	// Prova della v0.3.2 ("nella cupola aperta si vedono dei puntini bianchi che appaiono e spariscono"):
	// da terra le gocce sono più piccole di un pixel e i loro riflessi (vetro quasi a specchio, normale
	// piegata dalla goccia) accendevano e spegnevano pixel isolati. Dove una goccia è più piccola di
	// circa due pixel i rivoli sfumano, e le gocce non piegano più la normale né lucidano il vetro.
	float cella_px = 1.0 / max(fwidth(uv.y), 1e-4);
	r *= smoothstep(1.5, 4.0, cella_px);
	ALBEDO = colore;
	ALPHA = clamp(opacita + r * 0.25, 0.0, 1.0);
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	EMISSION = colore_lampo * lampo * (0.02 + r * 0.3);
	// La grande onda passa sopra la cupola: una fascia di mare verde che la attraversa in un secondo, e se ne va.
	if (nave_onda.w > 0.5 && nave_onda.y > 0.0 && nave_onda.y < 1.0) {
		vec2 p = wp.xz * 0.22 + vec2(nave_onda.z * nave_onda.y * 3.0, t * 0.2);
		float schiuma = smoothstep(0.45, 0.85, nave_fbm3(p * vec2(1.0, 2.2)) + 0.25 * nave_fbm3(p * 5.0) - 0.12);
		// entra dalla parte dell'onda ed esce dall'altra: davanti un orlo netto di schiuma, dietro si sfilaccia
		float dista = -nave_onda.z * wp.x / 14.0 - mix(-1.8, 1.8, nave_onda.y) + 0.3 * (nave_fbm3(wp.xz * 0.5 + t) - 0.5);
		float fronte = smoothstep(0.75, 0.62, dista) * smoothstep(-0.8, -0.35, dista + 0.3 * (schiuma - 0.5));
		float orlo = fronte * (1.0 - fronte) * 4.0;
		vec3 mare = vec3(0.002, 0.024, 0.022) * (0.35 + 1.5 * nave_fbm3(wp.xz * 0.11 + t * 0.12))
				+ vec3(0.03, 0.075, 0.07) * schiuma * (0.4 + 1.2 * nave_fbm3(p * 9.0 + t * 0.6)) + vec3(0.12, 0.17, 0.17) * orlo;
		// grappoli di bolle che scappano verso l'orlo
		mare += vec3(0.018, 0.034, 0.034) * smoothstep(0.72, 0.95, nave_rumore(wp.xz * vec2(7.0, 13.0) + vec2(-nave_onda.z * t * 8.0, 0.0))) * smoothstep(0.45, 0.7, nave_fbm3(wp.xz * 0.6 - t));
		ALBEDO = mix(ALBEDO, vec3(0.0), fronte);
		ALPHA = mix(ALPHA, 0.96, fronte);
		EMISSION = mix(EMISSION, mare * (1.0 + 2.5 * lampo), fronte);
	}
}
