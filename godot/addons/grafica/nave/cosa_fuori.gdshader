// La cosa fuori dalla cupola: si vede solo la sua ombra. I nastri serpeggiano per conto loro, sempre di più verso la punta, e si
// tirano avanti a strattoni come chi striscia. UV.x: lungo il nastro (0 al corpo, 1 in punta); UV.y: quale nastro;
// NORMAL: di lato sul vetro.
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float t = 0.0;            // secondi dall'inizio
uniform float tira = 0.0;         // 0 disteso, 1 raccolto: lo strattone in corso
void vertex() {
	float u = UV.x;
	float k = UV.y * 9.0;
	float onda = sin(u * 7.5 - t * 3.4 + k * 1.9) * 0.95 + sin(u * 15.0 - t * 5.1 + k * 0.7) * 0.32;
	VERTEX += NORMAL * onda * u * (0.55 + 0.75 * tira);
	// chi striscia si raccoglie e si allunga: le punte tornano verso il corpo
	vec3 polo = vec3(0.0, length(VERTEX), 0.0);
	VERTEX = normalize(mix(VERTEX, polo, 0.24 * tira * u)) * length(VERTEX);
}
void fragment() {
	ALBEDO = vec3(0.0);
}
