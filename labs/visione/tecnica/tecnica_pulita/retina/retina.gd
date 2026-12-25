extends Node3D
var tex: DrawableTexture2D
var rect: ColorRect
func _mat(c: Color, r := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; return m
func _mesh(me: Mesh, p: Vector3, m: Material, padre: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; padre.add_child(mi); mi.position = p; return mi
func _scatola(p: Vector3, s: Vector3, m: Material) -> void:
	var b := BoxMesh.new(); b.size = s; _mesh(b, p, m)
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 5); cam.name = "Cam"
	var we := WorldEnvironment.new(); we.environment = Environment.new(); var e := we.environment
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.004, 0.006, 0.01); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.02, 0.03, 0.04); e.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(we)
	var muro := _mat(Color(0.5, 0.55, 0.55))
	_scatola(Vector3(0, -0.1, 0), Vector3(14, 0.2, 14), _mat(Color(0.2, 0.22, 0.24), 0.25))
	for i in 5: _scatola(Vector3(-6 + i * 3, 2.5, -6), Vector3(0.35, 5, 0.35), muro)
	_scatola(Vector3(0, 4.6, -6), Vector3(14, 0.4, 0.4), muro)
	var rossa := OmniLight3D.new(); rossa.light_color = Color(1, 0.05, 0.03); rossa.position = Vector3(-5, 2.6, 0); rossa.omni_range = 5; rossa.light_energy = 1.2; add_child(rossa)
	# la figura: campana, corpo e nastri (un segnaposto, solo la sagoma)
	var lei := Node3D.new(); add_child(lei); lei.position = Vector3(0.9, 0, -3.5); var n := _mat(Color(0.05, 0.05, 0.08))
	var camp := SphereMesh.new(); camp.radius = 0.75; camp.height = 1.0; _mesh(camp, Vector3(0, 2.6, 0), n, lei)
	var cor := CapsuleMesh.new(); cor.radius = 0.28; cor.height = 2.0; _mesh(cor, Vector3(0, 1.4, 0), n, lei)
	for i in 8:
		var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.02; c.height = 2.2
		_mesh(c, Vector3(cos(i * 0.785) * 0.55, 1.1, sin(i * 0.785) * 0.3), n, lei).rotation.z = cos(i * 0.785) * 0.25
	lei.visible = false
	var fondo := _scatola_ret(Vector3(0, 2.5, -9), Vector3(20, 8, 0.1))
	var lampo := DirectionalLight3D.new(); lampo.rotation_degrees = Vector3(-25, 200, 0); lampo.light_energy = 0.0; lampo.light_color = Color(0.75, 0.83, 1.0); add_child(lampo)
	tex = DrawableTexture2D.new(); tex.setup(480, 270, DrawableTexture2D.DRAWABLE_FORMAT_RGBA8, Color.BLACK, false)
	var cl := CanvasLayer.new(); add_child(cl); rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(rect)
	var m := ShaderMaterial.new(); m.shader = load("res://retina.gdshader"); m.set_shader_parameter("impronta", tex); rect.material = m; rect.visible = false
	_run.call_deferred(cam, lampo, lei, fondo)
func _scatola_ret(p: Vector3, s: Vector3) -> StandardMaterial3D:
	var m := _mat(Color(0.02, 0.03, 0.05)); m.emission_enabled = true; m.emission = Color(0.6, 0.72, 1.0); m.emission_energy_multiplier = 0.0
	var b := BoxMesh.new(); b.size = s; _mesh(b, p, m); return m
func _salva(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://" + nome + ".png")
func _run(cam: Camera3D, lampo: DirectionalLight3D, lei: Node3D, fondo: StandardMaterial3D) -> void:
	for i in 8: await get_tree().process_frame
	await _salva("0_prima")
	lampo.light_energy = 2.0; fondo.emission_energy_multiplier = 0.9; lei.visible = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	tex.blit_rect(Rect2i(0, 0, 480, 270), get_viewport().get_texture())
	print("RETINA blit: %.2f ms (CPU)" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _salva("1_lampo")
	lampo.light_energy = 0.0; fondo.emission_energy_multiplier = 0.0; lei.visible = false; rect.visible = true
	for passo in [[0.35, 0.0, "2_dopo_035"], [0.9, -40.0, "3_dopo_09_girato"], [1.6, -75.0, "4_dopo_16_girato"]]:
		(rect.material as ShaderMaterial).set_shader_parameter("t", passo[0]); cam.rotation_degrees.y = passo[1]
		for i in 3: await get_tree().process_frame
		await _salva(passo[2])
	print("RETINA finito"); get_tree().quit()
