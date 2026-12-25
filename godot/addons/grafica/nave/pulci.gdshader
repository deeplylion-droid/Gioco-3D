// Le pulci di mare: bestioline grigie di un centimetro. Le muove pulci_di_mare.gd (posto e verso di ognuna); qui le zampe.
// INSTANCE_CUSTOM: x quanto corre (0..1), y un numero suo.
shader_type spatial;
render_mode diffuse_lambert_wrap;
varying float v_t;
void vertex() {
	// UV2.x: 1 sulla punta delle zampe; UV2.y: la fase della zampa
	float passo = sin(INSTANCE_CUSTOM.z * 60.0 + UV2.y * 6.28 + INSTANCE_CUSTOM.y * 9.0);
	VERTEX += vec3(0.0, max(passo, 0.0) * 0.0015, passo * 0.0022) * UV2.x * INSTANCE_CUSTOM.x;
	v_t = VERTEX.z * 260.0;
}
void fragment() {
	float anelli = 0.75 + 0.25 * smoothstep(0.1, 0.5, abs(fract(v_t) - 0.5));
	ALBEDO = vec3(0.30, 0.29, 0.27) * anelli * (1.0 - 0.5 * UV2.x);
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
}
