extends SceneTree
## Il campionario: i 20 strati su scatole di 1,2 m, luce radente, uno accanto all'altro; e lo stesso muro con memoria e marea.
##   flock /home/user/tools/render.lock xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver vulkan \
##     --resolution 1600x900 --script res://tests/superfici/scatto_campionario.gd -- /cartella

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fuori: String = OS.get_cmdline_user_args()[0]
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.025, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.65)
	e.ambient_light_energy = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	root.add_child(we)
	for i in Superfici.STRATI.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Superfici.scatola(Vector3(1.2, 1.2, 0.3))
		mi.position = Vector3((i % 5) * 1.35, 3.9 - (i / 5) * 1.35, 0)
		mi.material_override = Superfici.materiale(Superfici.STRATI[i])
		Superfici.piani(mi, [-5.0])
		root.add_child(mi)
	# il muro a pannelli con memoria finta, marea vera, e il pavimento di mattonelle
	var fette: Array[Image] = []
	for d in 8:
		var im := Image.create_empty(48, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			for x in 48:
				var m := Vector2(x / 10.0, y / 10.0)
				var acqua := exp(-pow((m.x - 1.6) / 0.22, 2.0)) * smoothstep(2.6, 2.3, m.y) * 0.95 + exp(-pow((m.x - 1.7) / 0.7, 2.0)) * smoothstep(0.25, 0.0, m.y)
				var ferro := exp(-pow((m.x - 1.6) / 0.16, 2.0)) * smoothstep(1.6, 2.4, m.y) * smoothstep(2.7, 2.5, m.y)
				var mani := exp(-pow((m.y - 0.85) / 0.085, 2.0))
				im.set_pixel(x, y, Color(clampf(acqua, 0, 1), ferro, mani, clampf((4.8 - m.x) / 5.0, 0.02, 1)))
		fette.append(im)
	var vol := ImageTexture3D.new()
	vol.create(Image.FORMAT_RGBA8, 48, 28, 8, false, fette)
	Superfici.memoria("prova", vol, AABB(Vector3(-1, 0, 9.6), Vector3(4.8, 2.8, 0.8)))
	for q in [["lamiera_crema", Vector3(4.8, 1.75, 0.1), Vector3(1.4, 1.925, 10)], ["lamiera_petrolio", Vector3(4.8, 1.05, 0.1), Vector3(1.4, 0.525, 10)],
			["battiscopa", Vector3(4.8, 0.08, 0.14), Vector3(1.4, 1.05, 10)], ["piastrelle_pavimento", Vector3(4.8, 0.1, 2.4), Vector3(1.4, -0.05, 11.2)],
			["porta_lamiera", Vector3(0.9, 2.0, 0.16), Vector3(3.0, 1.0, 10)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Superfici.scatola(q[1])
		mi.position = q[2]
		mi.material_override = Superfici.materiale(q[0], "prova")
		root.add_child(mi)
	for l in [[Vector3(-1.2, 5.4, 2.0), 5.0], [Vector3(6.6, 1.0, 1.6), 1.6], [Vector3(0.2, 2.4, 11.0), 2.6], [Vector3(3.4, 1.7, 10.7), 1.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_energy = l[1]
		o.omni_range = 9.0
		o.shadow_enabled = false
		root.add_child(o)
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.current = true
	var solo := OS.get_cmdline_user_args().slice(1)
	for v in [["campionario", Vector3(2.7, 1.9, 4.9), Vector3(2.7, 1.88, 0)], ["muro", Vector3(1.5, 1.5, 12.6), Vector3(1.35, 1.25, 10)],
			["vicino", Vector3(0.9, 1.45, 11.0), Vector3(0.75, 1.40, 10)], ["marea", Vector3(1.5, 1.5, 12.6), Vector3(1.35, 1.25, 10)], ["lei", Vector3(1.5, 1.5, 12.6), Vector3(1.35, 1.25, 10)], ["lei_vicino", Vector3(2.3, 1.5, 11.0), Vector3(2.15, 1.45, 10)], ["lei_accesa", Vector3(1.5, 1.5, 12.6), Vector3(1.35, 1.25, 10)]]:
		if not solo.is_empty() and not v[0] in solo:
			continue
		if v[0] == "marea":
			Superfici.marea("prova", [0.95, 0.82, 0.55, 0.30])
		if v[0] == "lei_accesa":
			root.get_node(^"LuceDiLei").process_mode = Node.PROCESS_MODE_DISABLED
			RenderingServer.global_shader_parameter_set(&"lei_dove", Vector4(4.5, 0.5, 11.0, 1.0))
		if v[0].begins_with("lei"):
			Superfici.marea("prova", [])
			Superfici.presenza("prova", 0.6)
		cam.look_at_from_position(v[1], v[2])
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(fuori.path_join("camp_%s.jpg" % v[0]), 0.92)
	quit()
