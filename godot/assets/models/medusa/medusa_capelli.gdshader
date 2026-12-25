// I capelli di lei. Fradici: scuri alla radice, pesanti, riflesso allungato lungo la fibra; in acqua si aprono e galleggiano.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "medusa_vivo.gdshaderinc"
uniform bool ciocche = true;
uniform sampler2D tex_colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
// Al bordo della sagoma lo specchio radente (Fresnel) faceva un filo bianco largo un pixel, a scatti: nessun antialiasing lo
// salva. Lì la normale si gira verso chi guarda e il lucido si spegne. 0: com'era (post-camera, 0.8.0).
uniform float bordo_morbido : hint_range(0.0, 1.0) = 1.0;
varying vec3 r;
varying float lungo;
varying float occ;
void vertex() {
	r = CUSTOM0.xyz;
	occ = CUSTOM1.y;
	float alto = smoothstep(4.02, 3.45, r.y);                       // lo stesso per le ciocche e per il volume sotto: si muovono insieme
	lungo = ciocche ? CUSTOM1.x : alto;
	float h = alto * alto;
	vec3 fuori = normalize(vec3(r.x, 0.0, r.z) + vec3(1e-4, 0.0, 0.0));
	vec3 q = r * 3.0 + vec3(0.0, -TIME * 0.10, TIME * 0.06);
	vec3 onda = vec3(sin(q.y * 4.1 + q.z * 2.0 + TIME * 0.8), 0.6 * sin(q.x * 3.0 + TIME * 0.55), cos(q.y * 3.6 + q.x * 2.3 + TIME * 0.7));
	VERTEX += (trascina + onda * mix(0.0012, 0.045, galleggia) + (fuori * 0.13 + vec3(0.0, 0.24, 0.0)) * galleggia) * h;
	VERTEX -= (fuori * 0.026 * bagnato * (1.0 - galleggia)) * h;    // fradici: cadono e si stringono al viso
}
void fragment() {
	vec4 t = texture(trama, r * 3.0);
	vec3 col = texture(tex_colore, UV).rgb * (ciocche ? COLOR.rgb : vec3(0.80, 0.80, 0.82));
	float mazzi = texture(trama, vec3(r.x * 6.0, r.y * 0.6, r.z * 6.0)).b;                      // ciocche che si incollano a mazzi
	float fondo = smoothstep(0.0, 0.42, occ);                                                  // fra una ciocca e l'altra: ombra, non buco
	float ombra = mix(0.26, 1.0, fondo) * mix(0.70, 1.12, mazzi);
	col *= tinta * mix(1.0, 0.58, bagnato) * ombra;
	float ag = texture(trama, r * 10.0).a;
	float goccia = smoothstep(0.22, 0.10, ag) * bagnato * smoothstep(0.5, 0.7, t.b);
	NORMAL_MAP = texture(tex_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.6;
	NORMAL = rilievo(normalize(NORMAL), VERTEX, 0.0010 * goccia + 0.0022 * mazzi);
	float buio = 1.0 - scurisci;
	ALBEDO = col * buio;
	ROUGHNESS = clamp(mix(0.58, 0.46, bagnato) + 0.12 * (t.b - 0.5) - 0.10 * goccia, 0.1, 1.0);
	SPECULAR = 0.28 * buio * mix(0.35, 1.0, fondo);
	float verso = dot(NORMAL, VIEW);
	float bordo = (1.0 - smoothstep(0.05, 0.42, verso)) * bordo_morbido;
	NORMAL = normalize(NORMAL + VIEW * max(0.12 - verso, 0.0) * bordo_morbido);
	ROUGHNESS = mix(ROUGHNESS, 0.95, bordo);
	SPECULAR *= 1.0 - 0.9 * bordo;
	AO = mix(0.35, 1.0, fondo);
	AO_LIGHT_AFFECT = 0.4;
	ANISOTROPY = 0.5 * (1.0 - bordo); ANISOTROPY_FLOW = vec2(0.0, 1.0);
	float b = battito(1.55);
	float sotto = smoothstep(3.95, 3.45, r.y);
	EMISSION = lei_rosa * luce * sotto * lungo * 0.045 * (0.3 + 1.4 * b) * buio;             // le punte prendono la luce della gola
	SSS_STRENGTH = 0.25;
	SSS_TRANSMITTANCE_COLOR = vec4(1.0, 0.55, 0.78, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.05; SSS_TRANSMITTANCE_BOOST = 0.3;
	BACKLIGHT = lei_rosa * 0.25 * lungo * buio;
}
