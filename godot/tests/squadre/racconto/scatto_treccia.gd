extends Node3D
## La treccia rossa dalla torre, con i muri veri (il modello), i ferri veri della lanterna e il temporale dietro il vetro; e il metro delle altezze
## accanto a un muro. La torre intera con llvmpipe non sta in memoria. Uso: ... tests/run.gd -- .../scatto_treccia.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var fuori := OS.get_cmdline_user_args()[1]
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.030, 0.042, 0.066)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.62)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = e
	add_child(amb)
	for r: String in ResourceLoader.get_dependencies("res://scenes/sala/torre/sala_torre.tscn"):
		var p := r.get_slice("::", 2) if r.contains("::") else r
		if not p.ends_with(".glb"):
			continue
		var n := (load(p) as PackedScene).instantiate() as Node3D
		var tiene := false
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			if String(g.name).begins_with("torre_A"):
				tiene = true
			else:
				g.visible = false
		print(p, " ", tiene)
		if tiene:
			add_child(n)
			for l in n.find_children("*", "Light3D", true, false):
				(l as Light3D).visible = false
			# (il soffitto di prima non si disegna, come fa TempestaTorre)
			var t := TempestaTorre.new()
			t.torre = n
			add_child(t)
			t.set_process(false)
			t.call(&"_togli_soffitto")
			t.call(&"_ferri")
		else:
			n.free()
	var tr := (load("res://innesti/torre/33_racconto_treccia.tscn") as PackedScene).instantiate() as TrecciaRossa
	add_child(tr)
	tr.set_physics_process(false)
	# il lampo da dietro il vetro, e una lampada d'emergenza lontana
	var lampo := DirectionalLight3D.new()
	lampo.light_color = Color(0.66, 0.78, 1.0)
	lampo.rotation_degrees = Vector3(-58, 215, 0)
	lampo.shadow_enabled = true
	add_child(lampo)
	var rossa := OmniLight3D.new()
	rossa.position = Vector3(27.0, 3.5, -13.0)
	rossa.light_color = Color(1.0, 0.78, 0.55)
	rossa.light_energy = 1.6
	rossa.omni_range = 15.0
	add_child(rossa)
	var cam := Camera3D.new()
	cam.fov = 66
	add_child(cam)
	cam.make_current()
	var mira := Vector3(TrecciaRossa.DOVE.x, TrecciaRossa.FONDO + 1.0, TrecciaRossa.DOVE.y)
	var metro := Contrassegni.metro()
	metro.position = Vector3(0, 101.15, 0.004)
	add_child(metro)
	for q: Array in [[Vector3(6, 4, 0.2), Vector3(0, 102, -0.1), "vernice"], [Vector3(6, 0.2, 5), Vector3(0, 99.9, 2.5), "cemento_bagnato"]]:
		var m := MeshInstance3D.new()
		m.mesh = Superfici.scatola(q[0])
		m.position = q[1]
		m.material_override = Superfici.materiale(q[2], "racconto")
		add_child(m)
	var l := SpotLight3D.new()
	l.position = Vector3(1.4, 103.2, 1.8)
	l.light_color = Color(1.0, 0.84, 0.62)
	l.light_energy = 5.0
	l.spot_range = 6
	l.spot_angle = 45
	add_child(l)
	l.look_at(Vector3(0, 101.1, 0))
	for v: Array in [["treccia_portone", Vector3(21.7, 1.6, -13.5), mira, 66.0, 0.35], ["treccia_lampo", Vector3(35.7, -1.4, -18.5), mira, 45.0, 1.5], ["treccia_vicino", mira + Vector3(1.2, -0.6, -1.6), mira + Vector3(0, -0.2, 0), 50.0, 1.0], ["metro", Vector3(0.55, 101.6, 1.7), Vector3(0.1, 101.15, 0), 62.0, 0.1]]:
		cam.look_at_from_position(v[1], v[2])
		cam.fov = v[3]
		lampo.light_energy = v[4]
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [fuori, v[0]], 0.92)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
