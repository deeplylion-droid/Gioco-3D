shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// La rete della cabina su una lastra sola: i fili sono larghi almeno un pixel, e da lontano sfumano invece di spezzarsi.
uniform vec2 misura = vec2(3.3, 2.83);         // m
uniform vec2 passo = vec2(0.0733, 0.083);      // m fra un filo e l'altro
uniform float filo = 0.0025;                   // raggio (m)
uniform vec3 colore : source_color = vec3(0.10, 0.095, 0.09);

float fili(float x, float p) {
	float px = max(fwidth(x), 1e-5);
	float d = abs(fract(x / p + 0.5) - 0.5) * p;
	float mezzo = max(filo, px * 0.55);
	return clamp((mezzo + px * 0.5 - d) / px, 0.0, 1.0) * min(1.0, filo / mezzo + 0.12);
}

void fragment() {
	vec2 q = UV * misura;
	float a = max(fili(q.x, passo.x), fili(q.y, passo.y));
	ALBEDO = colore;
	ROUGHNESS = 0.55;
	METALLIC = 0.4;
	ALPHA = a;
}
