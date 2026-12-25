// La palma di plastica: pende con la nave, tutta insieme, e trema appena quando il mare spinge.
// Colore dei vertici: r = quanto pende, b = vaso, g = il tronco ad anelli (o il terriccio, se è anche vaso).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform sampler2D tinta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 modello_p;
varying vec3 modello_n;
void vertex() {
	modello_p = VERTEX;
	modello_n = NORMAL;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 radice = MODEL_MATRIX[3].xyz;
	float k = COLOR.r;
	float fase = dot(radice.xz, vec2(0.37, 0.61));
	vec2 g = nave_giu.xz * k * 2.6;
	w.xz += g + 0.018 * k * k * sin(vec2(nave_moto.w * 2.3 + fase + w.y * 2.0, nave_moto.w * 1.9 + fase * 1.7 + w.x));
	w.y -= dot(g, g) * 0.5;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	bool vaso = COLOR.b > 0.5;
	bool parte = COLOR.g > 0.5;
	vec3 t = texture(tinta, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	float sporco = 0.0;
	if (vaso) {
		// (dallo spazio del vaso, nei tre piani: attorno al giro non c'è cucitura)
		vec3 q = abs(modello_n);
		q /= q.x + q.y + q.z;
		sporco = nave_fbm3(modello_p.zy * 6.5) * q.x + nave_fbm3(modello_p.xz * 6.5 + 3.1) * q.y + nave_fbm3(modello_p.xy * 6.5 + 7.7) * q.z;
	}
	// plastica sbiadita, polvere bagnata; il vaso è cemento dipinto, scrostato
	ALBEDO = vaso ? mix(vec3(0.10, 0.17, 0.18), vec3(0.20, 0.19, 0.17), smoothstep(0.45, 0.6, sporco)) * (0.6 + 0.5 * sporco) : t * vec3(0.62, 0.66, 0.60);
	ROUGHNESS = vaso ? 0.7 : clamp(o.g * 0.8, 0.25, 1.0);
	METALLIC = 0.0;
	if (parte && vaso) {
		// il terriccio: zolle scure, umide
		float zolle = nave_fbm3(modello_p.xz * 17.0);
		ALBEDO = mix(vec3(0.012, 0.009, 0.007), vec3(0.070, 0.048, 0.032), smoothstep(0.3, 0.75, zolle));
		ROUGHNESS = 0.92;
	} else if (parte) {
		// il tronco: anelli infilati uno nell'altro; il labbro è consumato e chiaro, sotto si ferma l'umido
		float s = fract(UV.y);
		float graffi = nave_fbm3(vec2(UV.x * 7.0, UV.y * 1.7));
		vec3 c = mix(vec3(0.085, 0.052, 0.030), vec3(0.215, 0.140, 0.082), smoothstep(0.10, 0.85, s));
		c = mix(c, vec3(0.31, 0.25, 0.18), smoothstep(0.86, 0.97, s) * (0.35 + 0.65 * graffi));
		ALBEDO = c * (0.62 + 0.62 * graffi) * mix(0.45, 1.0, smoothstep(0.0, 0.22, s));
		ROUGHNESS = mix(0.72, 0.42, smoothstep(0.35, 0.7, graffi));
	} else if (!vaso) {
		NORMAL_MAP = texture(rilievo, UV).rgb;
		BACKLIGHT = t * 0.35;
	}
}
