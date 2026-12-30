// La polvere dentro la luce di una lampada: granelli lenti nel cono (o nella palla) della lampada, illuminati solo dalle luci vere.
// Dove la lampada non arriva non si vedono: il nero resta nero. Li mette PolvereLuce, una chiamata di disegno a lampada.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, diffuse_lambert_wrap, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform mat4 lampada;                 // dove sta e dove guarda (-Z)
uniform float lungo = 4.0;            // fin dove si vede la polvere (m)
uniform float apre = 0.6;             // tangente dell'apertura del cono; 0: una lampada tonda
uniform float quanta : hint_range(0.0, 1.0) = 0.0;
uniform float chiara = 7.0;
uniform vec3 tinta : source_color = vec3(0.92, 0.88, 0.80);
varying float v_a;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float t = nave_moto.w;
	vec3 q;
	if (apre > 0.0) {
		float h = lungo * mix(0.10, 1.0, pow(s.x, 0.85));      // più fitta vicino alla lampada
		float r = apre * h * sqrt(s.y);
		q = vec3(cos(s.z * TAU) * r, sin(s.z * TAU) * r, -h);
	} else {
		float c = s.y * 2.0 - 1.0;
		q = lungo * mix(0.10, 1.0, pow(s.x, 0.85)) * vec3(sqrt(1.0 - c * c) * vec2(cos(s.z * TAU), sin(s.z * TAU)), c);
	}
	vec3 p = (lampada * vec4(q, 1.0)).xyz;
	// scende piano e gira su se' stessa; arrivata in fondo ricomincia, sfumando
	float giro = fract(s.w * 7.3 + t * (0.018 + 0.016 * s.y));
	p.y += (0.5 - giro) * 0.55;
	p += 0.13 * vec3(sin(t * 0.29 + s.x * 40.0), 0.4 * sin(t * 0.21 + s.y * 40.0), sin(t * 0.25 + s.z * 40.0));
	float d = distance(p, CAMERA_POSITION_WORLD);
	float misura = 0.0042 * (0.5 + 1.1 * s.w * s.w);
	float w = max(misura, 1.2 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy * w * 2.0, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_a = quanta * smoothstep(0.35, 0.9, d) * smoothstep(0.0, 0.15, giro) * smoothstep(1.0, 0.85, giro) * mix(1.0, (misura * misura) / (w * w), 0.75);
	v_a *= 0.5 + 0.5 * sin(t * (0.5 + s.x) + s.y * 30.0);
}
void fragment() {
	ALBEDO = tinta * chiara;
	BACKLIGHT = vec3(0.9);
	ALPHA = smoothstep(1.0, 0.2, length(UV * 2.0 - 1.0)) * v_a;
}
