// Le lampadine del filo del fiume (FiloLampadine): INSTANCE_CUSTOM.x = metri lungo il filo, y = 1 se è bruciata. Se ne accende una
// alla volta, dove passa la testa, con una coda che si raffredda. Spente sono vetro scuro con un filo di riflesso.
shader_type spatial;
render_mode shadows_disabled, specular_schlick_ggx;
uniform vec3 calda : source_color = vec3(1.0, 0.66, 0.30);
uniform vec3 brace : source_color = vec3(0.9, 0.16, 0.03);
uniform float energia = 9.0;
uniform vec3 vetro : source_color = vec3(0.05, 0.045, 0.04);
/** Dove sta la testa (m lungo il filo), verso (+1/-1), quanto è lunga la coda (m), forza (0-1). */
instance uniform vec4 corsa = vec4(-1000.0, 1.0, 1.2, 0.0);
/** Quanto resta acceso tutto il filo (feste, approdo). */
instance uniform float fisso = 0.0;
varying float v_s;
varying float v_viva;
void vertex() { v_s = INSTANCE_CUSTOM.x; v_viva = 1.0 - INSTANCE_CUSTOM.y; }
void fragment() {
	float d = (corsa.x - v_s) * corsa.y;   // > 0: già passata
	float a = d < 0.0 ? smoothstep(-0.32, -0.02, d) : exp(-d / max(corsa.z, 0.01) * 1.6);
	a = max(a * corsa.w, fisso) * v_viva;
	ALBEDO = vetro;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = mix(brace * 0.5, calda, smoothstep(0.02, 0.45, a)) * a * energia;
}
