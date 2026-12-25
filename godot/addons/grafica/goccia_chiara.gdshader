// Goccia chiara per gli schizzi d'impatto (copia di addons/acqua water_droplet.gdshader): la goccia
// rifratta dell'addon contro un muro scuro quasi non si vede; questa ha un bianco-azzurro lucido.
// Quad rivolto alla camera che ruota solo attorno al proprio asse Y: con la particella allineata
// alla velocita' (ParticleProcessMaterial.particle_flag_align_y) la goccia si allunga nel verso del
// moto. La normale e' quella di un ellissoide, cosi' le luci (anche le rosse d'emergenza) fanno il
// riflesso; il centro rifrange lo sfondo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_occlusion_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.75, 0.82, 0.85);
/** Opacita' complessiva (le gocce piccole e lontane vanno tenute leggere). */
uniform float opacity : hint_range(0.0, 1.0) = 0.75;
uniform float bagliore = 0.0;
/** Luce minima al buio: conta solo dove intorno è quasi nero (l'arma deve dire dove cade), in una stanza illuminata è zero. */
uniform float minimo = 0.0;
uniform float refraction = 0.012;
uniform float rim_light = 0.25;
/** Distanza dalla camera (m) sotto cui la goccia sparisce: si rimpicciolisce da 2 volte questa
 *  distanza fino a zero, cosi' non copre lo schermo e non costa pixel. 0: spento (schizzi
 *  d'impatto da vicino, riscontro sulla v0.3.7). */
uniform float vicino_camera = 0.0;
/** Il verso del moto è l'asse Z della particella (water_jet_particles) e non Y. */
uniform bool moto_z = false;

varying vec3 v_axis_x;
varying vec3 v_axis_y;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 yaxis = moto_z ? MODEL_MATRIX[2].xyz : MODEL_MATRIX[1].xyz;
	float ylen = length(yaxis);
	vec3 y = ylen > 1e-5 ? yaxis / ylen : vec3(0.0, 1.0, 0.0);
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - center);
	vec3 x = cross(y, to_cam);
	if (length(x) < 1e-4) {
		x = INV_VIEW_MATRIX[0].xyz;
	}
	x = normalize(x);
	float sx = length(MODEL_MATRIX[0].xyz);
	if (vicino_camera > 0.0) {
		float f = smoothstep(vicino_camera, vicino_camera * 2.0, distance(CAMERA_POSITION_WORLD, center));
		sx *= f;
		ylen *= f;
	}
	vec3 wp = center + x * VERTEX.x * sx + y * VERTEX.y * ylen;
	v_axis_x = x;
	v_axis_y = y;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(to_cam, 0.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Una goccia in corsa: la testa tonda e piena davanti (y in alto e' il verso del moto), la coda che si sfila.
	float lungo = clamp(p.y * -1.0, -1.0, 1.0);
	float coda = 0.5 - 0.5 * lungo;                       // 0 in testa, 1 in fondo alla coda
	float largo = mix(0.95, 0.18, pow(max(coda, 0.0), 0.7)) * sqrt(max(1.0 - lungo * lungo, 0.0));
	float x = largo > 0.001 ? p.x / largo : 2.0;
	float inside = 1.0 - smoothstep(0.6, 1.0, abs(x));
	float z = sqrt(max(1.0 - min(x * x, 1.0), 0.0));
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 n_world = normalize(v_axis_x * x + v_axis_y * (-p.y) * 0.4 + to_cam * z);
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	vec3 bg = textureLod(screen_tex, SCREEN_UV - vec2(x, p.y) * refraction, 1.0).rgb;
	float fres = pow(1.0 - z, 3.0);
	float corpo = inside * mix(1.0, 0.12, coda);
	// Acqua, non carta: prende il colore di quello che ha dietro e delle luci, quasi niente di suo.
	ALBEDO = tint * 0.5;
	// (la luce che c'e' intorno: lo schermo sfocato, cosi' davanti a un muro nero la goccia si accende lo stesso)
	vec3 intorno = textureLod(screen_tex, SCREEN_UV, 5.5).rgb;
	EMISSION = (bg * 0.7 + intorno * (0.8 + 2.2 * fres * rim_light + 1.2 * (1.0 - coda))) * tint;
	EMISSION += tint * bagliore * (0.6 + 0.4 * fres);
	EMISSION += tint * minimo * (1.0 - smoothstep(0.0, 0.08, dot(intorno, vec3(0.33)))) * (0.4 + 0.6 * fres);
	ROUGHNESS = 0.06;
	SPECULAR = 1.0;
	METALLIC = 0.0;
	BACKLIGHT = tint * 0.35;
	ALPHA = corpo * opacity * COLOR.a * (0.5 + 0.5 * fres);
}
