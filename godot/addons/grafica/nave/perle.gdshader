// Il mare trattiene il fiato: le gocce che riempiono la sala, ferme a mezz'aria, tonde, ognuna col suo riflesso. Cadono con
// l'orologio della nave: quando si ferma si fermano, quando riparte ricadono tutte insieme. Dove il giocatore è passato
// si sono rotte: resta la sua strada, vuota, dentro la pioggia.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, vertex_lighting, specular_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 scatola = vec3(26.0, 7.0, 26.0);      // dal pavimento in su, attorno al nodo
uniform vec4 strada[24];                           // i piedi del giocatore, xyz; w 1 se il punto vale
uniform vec3 sguardo = vec3(0.0, 0.0, 1.0);        // dove guarda lei
uniform vec3 tinta : source_color = vec3(0.72, 0.8, 0.9);
uniform vec3 rosa : source_color = vec3(1.0, 0.3, 0.62);
varying float v_a;
varying float v_rosa;
varying float v_fermo;
varying vec2 v_uv;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	v_fermo = nave_acqua.w;
	vec3 giu = normalize(nave_giu.xyz);
	float k = fract(s.y + nave_moto.w * 9.0 * (0.85 + 0.3 * s.w) / scatola.y);
	vec3 p = NODE_POSITION_WORLD + vec3((s.x - 0.5) * scatola.x, (1.0 - k) * scatola.y, (s.z - 0.5) * scatola.z);
	vec3 a_cam = CAMERA_POSITION_WORLD - p;
	float dist = length(a_cam);
	float px = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float vera = 0.0075 * (0.6 + 0.9 * s.w);
	float w = max(vera, px * 1.5);
	vec3 lato = normalize(cross(giu, a_cam));
	vec3 su = normalize(cross(a_cam / dist, lato));
	float lunga = mix(0.5, w * 1.12, v_fermo);
	p += lato * VERTEX.x * 2.0 * w + mix(giu, su, v_fermo) * VERTEX.y * 2.0 * lunga;
	// rotte addosso a chi è passato
	float intera = 1.0;
	for (int i = 0; i < 24; i++) {
		if (strada[i].w > 0.5) {
			vec3 d = p - strada[i].xyz;
			float r = length(vec3(d.x, max(max(d.y - 1.85, -d.y), 0.0) * 2.0, d.z));
			intera *= smoothstep(0.36, 0.42, r + 0.06 * s.w);
		}
	}
	vec3 dl = p - nave_richiamo.xyz;
	float q = length(dl);
	float davanti = smoothstep(0.35, 0.95, dot(dl / max(q, 0.01), sguardo));
	v_rosa = nave_richiamo.w * (0.6 + 5.0 * davanti) / (1.0 + 0.09 * q * q);
	v_a = v_fermo * intera * (vera * vera) / (w * w) * smoothstep(0.12, 0.3, dist);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(a_cam, 0.0)).xyz);
	v_uv = UV * 2.0 - 1.0;
}
void fragment() {
	float r2 = dot(v_uv, v_uv);
	float orlo = smoothstep(0.3, 0.95, r2) * smoothstep(1.0, 0.85, r2);
	float luccica = smoothstep(0.16, 0.0, length(v_uv - vec2(-0.35, -0.4))) + 0.5 * smoothstep(0.3, 0.0, length(v_uv - vec2(0.3, 0.45)));
	float a = smoothstep(1.0, 0.8, r2) * 0.1 + orlo * 0.5 + luccica * 1.6;
	ALBEDO = tinta;
	BACKLIGHT = vec3(0.8);
	EMISSION = (tinta * (0.10 + 1.3 * nave_lampo) + rosa * v_rosa) * (0.5 + luccica);
	ALPHA = clamp(a * v_a, 0.0, 1.0);
}
