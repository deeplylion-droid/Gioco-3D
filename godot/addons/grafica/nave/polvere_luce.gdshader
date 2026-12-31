// La polvere dentro la luce di una lampada: granelli lenti nel cono (o nella palla) della lampada, più fitti vicino a lei. Si vedono
// quanto li prende la lampada, e molto di più in controluce, come la polvere vera. Li mette PolvereLuce, una chiamata di disegno a
// lampada; il colore e la forza sono quelli della lampada, calcolati qui sul vertice: nessuna luce della scena passa di qui.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, unshaded, shadows_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform mat4 lampada;                 // dove sta e dove guarda (-Z)
uniform vec3 luce = vec3(1.0);        // il suo colore (lineare) per la sua energia
uniform float lungo = 4.0;            // fin dove si vede la polvere (m)
uniform float apre = 0.6;             // tangente dell'apertura del cono; 0: una lampada tonda
uniform float quanta : hint_range(0.0, 1.0) = 0.0;
uniform float chiara = 0.6;
const float AVANTI = 0.45;            // quanto rimanda la luce in avanti, verso chi guarda la lampada
const float GRANDE = 0.009;           // raggio (in mezze altezze di schermo) oltre cui un granello vicino è fuori fuoco: più è grande, meno è chiaro
varying vec3 v_c;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float t = nave_moto.w;
	vec3 q;
	if (apre > 0.0) {
		float h = lungo * mix(0.06, 1.0, pow(s.x, 0.9));
		float r = apre * h * sqrt(s.y) * 0.92;
		q = vec3(cos(s.z * TAU) * r, sin(s.z * TAU) * r, -h);
	} else {
		float c = s.y * 2.0 - 1.0;
		q = lungo * mix(0.10, 1.0, pow(s.x, 0.8)) * vec3(sqrt(1.0 - c * c) * vec2(cos(s.z * TAU), sin(s.z * TAU)), c);
	}
	vec3 da = lampada[3].xyz;
	vec3 p = (lampada * vec4(q, 1.0)).xyz;
	// scende piano e gira su se' stessa; arrivata in fondo ricomincia, sfumando
	float giro = fract(s.w * 7.3 + t * (0.018 + 0.016 * s.y));
	p.y += (0.5 - giro) * 0.4;
	p += 0.09 * vec3(sin(t * 0.29 + s.x * 40.0), 0.4 * sin(t * 0.21 + s.y * 40.0), sin(t * 0.25 + s.z * 40.0));
	vec3 occhi = CAMERA_POSITION_WORLD - p;
	float d = length(occhi);
	float misura = 0.0052 * (0.5 + 1.1 * s.w * s.w);
	float w = max(misura, 1.2 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy * w * 2.0, 0.0);
	vec3 raggio = p - da;
	float dl = length(raggio);
	float cosa = dot(raggio / max(dl, 0.001), occhi / max(d, 0.001));
	float fase = (1.0 - AVANTI * AVANTI) / pow(1.0 + AVANTI * AVANTI - 2.0 * AVANTI * cosa, 1.5);
	float a = quanta * smoothstep(0.35, 0.9, d) * smoothstep(0.0, 0.15, giro) * smoothstep(1.0, 0.85, giro);
	a *= mix(1.0, (misura * misura) / (w * w), 0.7) * (0.55 + 0.45 * sin(t * (0.5 + s.x) + s.y * 30.0));
	a *= smoothstep(1.0, 0.7, dl / (lungo * 1.05));
	a *= min(1.0, pow(GRANDE * d / (w * abs(PROJECTION_MATRIX[1][1])), 1.6));
	v_c = min(luce * chiara * fase / (0.25 + dl * dl), vec3(3.0)) * a;
}
void fragment() {
	ALBEDO = v_c;
	ALPHA = smoothstep(1.0, 0.25, length(UV * 2.0 - 1.0));
}
