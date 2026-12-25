extends Node3D
## Le orme al buio, prima e dopo: a sinistra senza il rilievo dell'acqua, a destra con. Una lampada sola in fondo, come nei corridoi.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_orme.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var fuori := OS.get_cmdline_user_args()[1]
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color.BLACK
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.35, 0.45, 0.6)
	amb.environment.ambient_light_energy = 0.10
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(amb)
	var x := -4.5
	for ricetta: String in ["cemento", "ferro", "cemento_bagnato"]:
		var m := MeshInstance3D.new()
		m.mesh = Superfici.scatola(Vector3(3, 0.2, 9))
		m.position = Vector3(x + 1.5, -0.1, 0)
		m.material_override = Superfici.materiale(ricetta, "racconto")
		add_child(m)
		for k in 2:
			var qui := x + 0.55 + k * 1.35
			var o := Contrassegni.orme(self, Vector3(qui, 0, 2.6), Vector3(qui, 0, -3.0))
			o.append_array(Contrassegni.orme(self, Vector3(qui + 0.5, 0, 2.6), Vector3(qui + 0.5, 0, -3.0), true))
			if k == 0:
				for d in o:
					d.texture_normal = null
					d.albedo_mix = 0.55
		var l := OmniLight3D.new()
		l.position = Vector3(x + 1.5, 2.2, -3.6)
		l.light_energy = 1.0
		l.omni_range = 7.0
		l.light_color = Color(1.0, 0.84, 0.62)
		add_child(l)
		x += 3.0
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	for i in 3:
		var c := -3.0 + i * 3.0
		cam.look_at_from_position(Vector3(c, 1.62, 3.3), Vector3(c, 0, 0.6))
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/orme_%d.jpg" % [fuori, i], 0.9)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
