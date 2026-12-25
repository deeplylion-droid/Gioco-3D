// La copia di lei che si vede solo nello specchio (DoppioAcqua): i suoi colori, tagliata al pelo dell'acqua. Quello che
// sta sotto non c'è: nel riflesso esiste soltanto la parte che è già uscita.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D colore_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 colore : source_color = vec3(1.0);
uniform sampler2D luce_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float luce = 0.0;
uniform float ruvida = 0.35;
uniform float quota = 0.0;
varying float v_y;

void vertex() {
	v_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (v_y < quota) {
		discard;
	}
	ALBEDO = texture(colore_tex, UV).rgb * colore;
	EMISSION = texture(luce_tex, UV).rgb * luce;
	// (poco lucida: i riflessi piccoli su braccia e capelli, a questa risoluzione, erano una fila di puntini bianchi)
	ROUGHNESS = max(ruvida, 0.55);
	SPECULAR = 0.25;
	// il bordo contro il buio: anche in uno specchio scuro si legge la sagoma
	RIM = 0.35;
	RIM_TINT = 0.4;
}
