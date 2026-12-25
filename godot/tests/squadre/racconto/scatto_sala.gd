extends Node3D
## Flotta, torta di sale e muro delle notti da vicino, su un pavimento e un muro della biblioteca, con le luci basse della sala.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_sala.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var fuori := OS.get_cmdline_user_args()[1]
	RenderingServer.render_loop_enabled = false
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.004, 0.006, 0.010)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.45, 0.58, 0.80)
	amb.environment.ambient_light_energy = 0.10
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment.ssr_enabled = true
	add_child(amb)
	for s: Array in [[Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), "piastrelle_pavimento"], [Vector3(18, 3, 0.2), Vector3(0, 101.5, -0.1), "lamiere_rivettate"], [Vector3(18, 0.2, 6), Vector3(0, 99.9, 3), "cemento_bagnato"]]:
		var m := MeshInstance3D.new()
		m.mesh = Superfici.scatola(s[0])
		m.position = s[1]
		m.material_override = Superfici.materiale(s[2], "racconto")
		add_child(m)
	# un pezzo di sala vero: i posti dei fogli
	var sala := Node3D.new()
	add_child(sala)
	sala.add_child(DettagliSala.new())
	sala.add_child((load("res://innesti/sala/30_racconto_flotta.tscn") as PackedScene).instantiate())
	var fl: Node3D = sala.get_child(1)
	var o: Vector3 = fl.arancione.position
	var lampo := DirectionalLight3D.new()
	lampo.rotation_degrees = Vector3(-24, 152, 0)
	lampo.light_color = Color(0.62, 0.76, 1.0)
	lampo.light_energy = 0.9
	lampo.shadow_enabled = true
	add_child(lampo)
	var muro := MuroNotti.nuovo()
	muro.position = Vector3(0, 100, 0)
	add_child(muro)
	var taglio := SpotLight3D.new()
	taglio.position = Vector3(-8.7, 101.55, 1.05)
	taglio.rotation = Vector3(-0.055, -PI / 2.0 + 0.115, 0.0)
	taglio.spot_range = 17
	taglio.spot_angle = 26
	taglio.light_energy = 10
	taglio.spot_attenuation = 0.35
	taglio.light_color = Color(1.0, 0.86, 0.66)
	add_child(taglio)
	var tavolo := (load("res://innesti/sala/31_racconto_torta.tscn") as PackedScene).instantiate() as Node3D
	add_child(tavolo)
	tavolo.global_position = Vector3(0, 50, 0)
	var sotto := MeshInstance3D.new()
	sotto.mesh = Superfici.scatola(Vector3(8, 0.2, 8))
	sotto.position = Vector3(0, 49.9, 0)
	sotto.material_override = Superfici.materiale("piastrelle_pavimento", "racconto")
	add_child(sotto)
	var torta: TortaDiSale = tavolo.get(&"torta")
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	for v: Array in [["d_flotta", o + Vector3(1.2, 1.6, 1.9), o + Vector3(-1.4, 0, -1.6), 0], ["d_muro_lontano", Vector3(5.5, 101.6, 2.9), Vector3(-2.5, 100.7, 0), 0],
			["d_muro_vicino", Vector3(-3.0, 101.05, 0.75), Vector3(-3.6, 100.72, 0), 0], ["d_torta", Vector3(0.9, 51.6, 1.5), Vector3(0.0, 50.42, 0), 1], ["d_torta_vicino", Vector3(0.45, 51.05, 0.45), Vector3(0.12, 50.52, 0.0), 2]]:
		cam.look_at_from_position(v[1], v[2])
		if OS.get_cmdline_user_args().has("torta") and v[3] == 0:
			continue
		lampo.visible = v[3] == 0
		if v[3] == 1:
			torta.accendi(true, true)
		if v[3] == 2:
			torta.spegni_una()
			await get_tree().create_timer(0.7).timeout
		for i in 3:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [fuori, v[0]], 0.9)
		RenderingServer.render_loop_enabled = false
	print("scatti fatti")
	get_tree().quit()
