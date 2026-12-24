extends Node3D
# prova del reparto luce: lo stesso corridoio con la luce di oggi e con la regia nuova
var env: Environment
var we: WorldEnvironment
var cam: Camera3D
var viola: ColorRect
var nuove := []
var USCITA := OS.get_environment("USCITA")
func rum(scala: float, seme: int) -> NoiseTexture2D:
	var f := FastNoiseLite.new(); f.seed = seme; f.frequency = scala
	var n := NoiseTexture2D.new(); n.width = 512; n.height = 512; n.seamless = true; n.noise = f
	return n
func mat(c: Color, r: float, met := 0.0, seme := 1, umido := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = r; m.metallic = met
	m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.35
	var n := rum(0.02, seme)
	m.roughness_texture = n; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if umido: m.metallic_specular = 0.8
	var nn := rum(0.05, seme + 9); nn.as_normal_map = true; nn.bump_strength = 3.0
	m.normal_enabled = true; m.normal_texture = nn; m.normal_scale = 0.35
	return m
func box(p: Vector3, s: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = s
	var i := MeshInstance3D.new(); i.mesh = b; i.material_override = m; i.position = p; i.rotation_degrees = rot
	add_child(i); return i
func _ready() -> void:
	seed(3)
	var muro := mat(Color(0.42, 0.40, 0.36), 0.75, 0.0, 2)
	var zocc := mat(Color(0.07, 0.13, 0.17), 0.5, 0.0, 3)
	var pav := mat(Color(0.20, 0.21, 0.22), 0.55, 0.0, 4, true)
	var ferro := mat(Color(0.32, 0.27, 0.24), 0.45, 0.8, 5)
	var L := 18.0
	box(Vector3(0, -0.05, -L/2), Vector3(3.4, 0.1, L), pav)
	box(Vector3(0, 2.75, -L/2), Vector3(3.4, 0.1, L), muro)
	for s in [-1.0, 1.0]:
		# muro con un oblo' (buco) a -7 sul lato sinistro
		if s < 0:
			box(Vector3(-1.75, 1.35, -3.2), Vector3(0.1, 2.7, 6.4), muro)
			box(Vector3(-1.75, 1.35, -12.8), Vector3(0.1, 2.7, 10.4), muro)
			box(Vector3(-1.75, 0.5, -7.0), Vector3(0.1, 1.0, 1.2), muro)
			box(Vector3(-1.75, 2.45, -7.0), Vector3(0.1, 0.5, 1.2), muro)
		else:
			box(Vector3(1.75, 1.35, -L/2), Vector3(0.1, 2.7, L), muro)
		box(Vector3(s * 1.69, 0.45, -L/2), Vector3(0.03, 0.9, L), zocc)
		for k in 6:
			box(Vector3(s * 1.66, 1.35, -1.5 - k * 3.0), Vector3(0.09, 2.7, 0.12), ferro)
	for y in [2.35, 2.5]:
		var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.06; c.height = L
		var t := MeshInstance3D.new(); t.mesh = c; t.material_override = ferro
		t.position = Vector3(1.45, y, -L/2); t.rotation_degrees.x = 90; add_child(t)
	box(Vector3(0, 1.35, -L), Vector3(3.4, 2.7, 0.1), muro)
	box(Vector3(0, 1.05, -L + 0.08), Vector3(1.0, 2.1, 0.08), ferro)
	box(Vector3(1.1, 0.4, -5.2), Vector3(0.7, 0.8, 0.7), ferro, Vector3(0, 14, 0))
	box(Vector3(1.2, 0.25, -6.3), Vector3(0.5, 0.5, 0.5), mat(Color(0.5,0.32,0.08), 0.7), Vector3(0, -20, 0))
	box(Vector3(-1.2, 0.45, -11.0), Vector3(0.8, 0.9, 0.8), ferro, Vector3(0, 30, 0))
	# la figura ferma in fondo
	for q in [[Vector3(-0.45, 0.75, -14.5), 0.2, 1.5], [Vector3(-0.45, 1.62, -14.5), 0.17, 0.34]]:
		var cap := CapsuleMesh.new(); cap.radius = q[1]; cap.height = q[2]
		var f := MeshInstance3D.new(); f.mesh = cap; f.material_override = mat(Color(0.35,0.36,0.5), 0.3); f.position = q[0]; add_child(f)
	# la lampada di oggi: calda, al 20% per 40% (tunnel e fiume)
	var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.76, 0.5); o.light_energy = 4.0 * 0.2 * 0.4
	o.omni_range = 12.0; o.omni_attenuation = 1.3; o.position = Vector3(1.3, 2.2, -9.0); add_child(o)
	var g := SphereMesh.new(); g.radius = 0.09; g.height = 0.18
	var gi := MeshInstance3D.new(); gi.mesh = g; gi.position = Vector3(1.62, 2.2, -9.0); gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := StandardMaterial3D.new(); gm.emission_enabled = true; gm.emission = Color(1.0, 0.7, 0.35); gm.emission_energy_multiplier = 3.0 * 0.2 * 0.4
	gi.material_override = gm; add_child(gi)
	cam = Camera3D.new(); cam.fov = 62; cam.position = Vector3(0.1, 1.6, 0.6); cam.rotation_degrees = Vector3(-6, 0, 0); add_child(cam)
	env = Environment.new(); we = WorldEnvironment.new(); we.environment = env; add_child(we)
	var strato := CanvasLayer.new(); add_child(strato)
	viola = ColorRect.new(); viola.set_anchors_preset(Control.PRESET_FULL_RECT)
	var vm := ShaderMaterial.new(); vm.shader = load("res://colore_viola.gdshader"); viola.material = vm; strato.add_child(viola)
	_run()
func base() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.4; env.ssao_power = 1.7
	env.ssr_enabled = true; env.ssil_enabled = true
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
func oggi() -> void:
	base()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.06, 0.1, 0.11); env.ambient_light_energy = 0.7
	env.tonemap_agx_contrast = 1.15; viola.visible = true
func nuovo(parte: int) -> void:
	for n in nuove: n.queue_free()
	nuove.clear()
	base(); viola.visible = false
	env.tonemap_agx_contrast = 1.0
	# riempimento con una direzione
	var sm := ShaderMaterial.new(); sm.shader = load("res://ambiente_direzionale.gdshader")
	sm.set_shader_parameter("alto", Color(0.16, 0.25, 0.32)); sm.set_shader_parameter("basso", Color(0.05, 0.03, 0.045))
	var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_32; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = 1.0; env.tonemap_exposure = 1.5
	env.ssao_intensity = 1.8
	if parte < 2: return
	# la chiave: la tempesta dall'oblo', con le sbarre (texture di proiezione)
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256: for x in 256:
		var d := Vector2(x - 128, y - 128).length() / 128.0
		var v := smoothstep(0.92, 0.80, d) * (0.0 if absi(x - 128) < 8 or absi(y - 128) < 8 else 1.0)
		img.set_pixel(x, y, Color(v, v, v))
	var k := SpotLight3D.new(); k.light_color = Color(0.55, 0.72, 1.0); k.light_energy = 34.0; k.spot_range = 10.0; k.spot_angle = 30.0; k.spot_attenuation = 0.4
	k.shadow_enabled = true; k.light_projector = ImageTexture.create_from_image(img); k.position = Vector3(-3.4, 2.9, -7.6); add_child(k); k.look_at(Vector3(1.1, 0.1, -6.2))
	nuove.append(k)
	# il controluce in fondo: la porta socchiusa
	var c := SpotLight3D.new(); c.light_color = Color(1.0, 0.16, 0.07); c.light_energy = 11.0; c.spot_range = 9.0; c.spot_angle = 40.0; c.shadow_enabled = true
	c.position = Vector3(-0.9, 2.3, -17.5); add_child(c); c.look_at(Vector3(-0.3, 0.6, -13.0)); nuove.append(c)
	if parte < 3: return
	# l'accento: l'acqua sua nella canaletta
	var a := OmniLight3D.new(); a.light_color = Color(1.0, 0.32, 0.66); a.light_energy = 1.8; a.omni_range = 4.0; a.position = Vector3(-1.35, 0.12, -10.0); add_child(a); nuove.append(a)
func scatta(nome: String) -> void:
	for i in 24: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(USCITA.path_join(nome + ".png")); print("scatto ", nome)

var pezzi := []
func figura(p: Vector3, strato: int, ombra: int, nero: bool) -> Node3D:
	var r := Node3D.new(); r.position = p; add_child(r)
	var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK if nero else Color(0.5, 0.45, 0.6); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if nero else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	var dati := []
	var testa := SphereMesh.new(); testa.radius = 0.17; testa.height = 0.34; dati.append([testa, Vector3(0, 1.98, 0), Vector3.ZERO])
	for lato in [-1.0, 1.0]:
		var ric := SphereMesh.new(); ric.radius = 0.13; ric.height = 0.4; dati.append([ric, Vector3(lato * 0.17, 1.86, 0), Vector3(0, 0, lato * 18)])
	var busto := CapsuleMesh.new(); busto.radius = 0.1; busto.height = 0.62; dati.append([busto, Vector3(0, 1.55, 0), Vector3.ZERO])
	var camp := SphereMesh.new(); camp.radius = 0.42; camp.height = 0.5; camp.is_hemisphere = true; dati.append([camp, Vector3(0, 0.95, 0), Vector3.ZERO])
	for i in 9:
		var t := CapsuleMesh.new(); t.radius = 0.03; t.height = 1.1
		dati.append([t, Vector3(-0.4 + i * 0.1, 0.5, 0.05 * sin(i)), Vector3(0, 0, (i - 4) * -5.0)])
	for lato in [-1.0, 1.0]:
		var b := CapsuleMesh.new(); b.radius = 0.035; b.height = 0.62; dati.append([b, Vector3(lato * 0.26, 1.42, 0), Vector3(0, 0, lato * 28)])
	for d in dati:
		var mi := MeshInstance3D.new(); mi.mesh = d[0]; mi.position = d[1]; mi.rotation_degrees = d[2]; mi.material_override = m
		mi.layers = strato; mi.cast_shadow = ombra; r.add_child(mi)
	return r
func _run() -> void:
	nuovo(3)
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.012; env.volumetric_fog_length = 20.0; env.volumetric_fog_ambient_inject = 0.0
	for n in nuove: (n as Light3D).light_volumetric_fog_energy = 5.0 if n == nuove[0] else 0.4
	await scatta("f_regia_piena")
	# l'ombra senza il corpo, nella chiave dell'oblo'
	var o := figura(Vector3(-0.55, 0.0, -6.95), 1, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, false)
	await scatta("g_ombra_senza_corpo")
	o.queue_free()
	# il lampo e la retina: lei sta solo nello strato 18, che la camera del gioco non disegna
	cam.cull_mask = 0xFFFFF & ~(1 << 17)
	var lei := figura(Vector3(0.15, 0.0, -5.2), 1 << 17, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, true)
	var lampo := OmniLight3D.new(); lampo.light_color = Color(0.74, 0.82, 1.0); lampo.light_energy = 30.0; lampo.omni_range = 26.0; lampo.omni_attenuation = 0.6; lampo.position = Vector3(0, 2.3, -9.5); lampo.shadow_enabled = true
	add_child(lampo)
	var sv := SubViewport.new(); sv.size = Vector2i(480, 270); sv.world_3d = get_viewport().find_world_3d(); sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(sv)
	var c2 := Camera3D.new(); c2.fov = cam.fov; c2.cull_mask = 0xFFFFF; sv.add_child(c2); c2.global_transform = cam.global_transform; c2.current = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await scatta("h_lampo_come_lo_vedi")
	sv.get_texture().get_image().save_png(USCITA.path_join("i_retina_catturata.png"))
	lampo.queue_free(); lei.queue_free()
	var strato := CanvasLayer.new(); strato.layer = 5; add_child(strato)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = load("res://retina.gdshader"); m.set_shader_parameter("retina", sv.get_texture()); r.material = m; strato.add_child(r)
	m.set_shader_parameter("forza", 1.0); await scatta("l_nell_occhio_0_3_s")
	# la testa si gira di 9 gradi: l'immagine resta ferma sullo schermo
	cam.rotation_degrees.y = 9.0; m.set_shader_parameter("forza", 0.65); m.set_shader_parameter("sfoca", 1.6)
	await scatta("m_giri_la_testa_1_s")
	get_tree().quit()
