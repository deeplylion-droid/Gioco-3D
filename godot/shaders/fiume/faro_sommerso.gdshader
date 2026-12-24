// Il vetro di un faro sommerso: bianco latte sporco, si spegne per istanza (FiumeAcqua.eclissi).
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 colore : source_color = vec3(0.86, 0.93, 0.84);
uniform float energia = 1.3;
instance uniform float forza : hint_range(0.0, 1.0) = 1.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = length(p.xz) / 0.1;
	float sporco = 0.75 + 0.25 * sin(p.x * 70.0 + sin(p.z * 43.0) * 2.0);
	ALBEDO = colore * energia * mix(1.0, 0.45, r * r) * sporco * forza + vec3(0.004);
}
