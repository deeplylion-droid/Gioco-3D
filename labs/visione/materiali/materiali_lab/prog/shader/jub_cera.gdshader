shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, shadows_disabled;
// PROVA: il pastello bianco. La cera respinge l'acqua: a muro asciutto resta solo un'ombra di lucido in controluce, a muro
// bagnato il disegno compare chiaro e opaco sul bagnato scuro. Il bagnato qui e' una maschera di prova (nel gioco: la
// memoria viva, il volume che il getto scrive).
uniform sampler2D disegno : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bagnato : filter_linear, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float quanto = 1.0;
uniform vec4 rett;
varying vec3 v_p;
void vertex() { v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 d = texture(disegno, UV);
	float cera = d.a;
	float n = texture(rumore, v_p.xy * 6.0).r;
	float w = smoothstep(0.35, 0.75, texture(bagnato, (vec2(v_p.x, -v_p.y) - rett.xy) / rett.zw).r + (n - 0.5) * 0.35) * quanto;
	ALBEDO = vec3(0.78, 0.76, 0.70) * mix(0.8, 1.05, n);
	ROUGHNESS = mix(0.28, 0.75, w);
	SPECULAR = 0.5;
	ALPHA = cera * mix(0.035, 0.92, w);
}
