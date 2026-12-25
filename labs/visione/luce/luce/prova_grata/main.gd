extends Node3D
# lei passa sotto il grigliato: la sua luce rosa, oggi senza ombre, e con le ombre
var USCITA := OS.get_environment("USCITA")
func rum(scala: float, seme: int) -> NoiseTexture2D:
	var f := FastNoiseLite.new(); f.seed = seme; f.frequency = scala
	var n := NoiseTexture2D.new(); n.width = 512; n.height = 512; n.seamless = true; n.noise = f
	return n
func mat(c: Color, r: float, met := 0.0, seme := 1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = met
	m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.4
	m.roughness_texture = rum(0.02, seme); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	return m
func box(p: Vector3, s: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = s
	var i := MeshInstance3D.new(); i.mesh = b; i.material_override = m; i.position = p; add_child(i); return i
func _ready() -> void:
	var muro := mat(Color(0.45, 0.44, 0.40), 0.7, 0.0, 2); var ferro := mat(Color(0.30, 0.29, 0.28), 0.5, 0.7, 5); var fondo := mat(Color(0.12, 0.14, 0.15), 0.4, 0.0, 3)
	box(Vector3(0, 3.05, 0), Vector3(7, 0.1, 9), muro); box(Vector3(0, -1.6, 0), Vector3(7, 0.1, 9), fondo)
	box(Vector3(-3.55, 0.7, 0), Vector3(0.1, 4.8, 9), muro); box(Vector3(3.55, 0.7, 0), Vector3(0.1, 4.8, 9), muro); box(Vector3(0, 0.7, -4.55), Vector3(7, 4.8, 0.1), muro); box(Vector3(0, 0.7, 4.55), Vector3(7, 4.8, 0.1), muro)
	# il grigliato: maglia di 12 x 25 cm
	for i in 58: box(Vector3(-3.42 + i * 0.12, 0, 0), Vector3(0.014, 0.035, 9), ferro)
	for i in 36: box(Vector3(0, -0.005, -4.4 + i * 0.25), Vector3(7, 0.025, 0.014), ferro)
	for x in [-1.1, 1.1]:
		for k in 3: box(Vector3(x, 0.35 + k * 0.35, 0), Vector3(0.04, 0.04, 8.8), ferro)
		for k in 5: box(Vector3(x, 0.55, -4 + k * 2.0), Vector3(0.05, 1.1, 0.05), ferro)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_agx_contrast = 1.0; env.tonemap_exposure = 1.4
	var sm := ShaderMaterial.new(); sm.shader = load("res://ambiente_direzionale.gdshader"); sm.set_shader_parameter("alto", Color(0.10, 0.16, 0.20)); sm.set_shader_parameter("basso", Color(0.04, 0.02, 0.04))
	var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_32; env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.7
	env.ssao_enabled = true; env.ssr_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var cam := Camera3D.new(); cam.fov = 68; cam.position = Vector3(0.2, 1.6, 3.6); cam.rotation_degrees = Vector3(2, 0, 0); add_child(cam)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.45, 0.75); l.light_energy = 2.6; l.omni_range = 4.5; l.position = Vector3(-0.6, -0.6, -1.2); add_child(l)
	_run(l)
func scatta(nome: String) -> void:
	for i in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(USCITA.path_join(nome + ".png")); print("scatto ", nome)
func _run(l: OmniLight3D) -> void:
	await scatta("1_oggi_senza_ombre")
	l.shadow_enabled = true; l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE; l.shadow_bias = 0.02; l.shadow_normal_bias = 0.3; l.shadow_blur = 0.6; l.omni_range = 7.0; l.light_energy = 5.0; l.omni_attenuation = 0.8
	get_viewport().positional_shadow_atlas_size = 4096
	await scatta("2_con_ombre")
	l.position = Vector3(0.9, -0.45, 0.4)
	await scatta("3_si_avvicina")
	get_tree().quit()
