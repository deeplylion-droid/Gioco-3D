extends Node
## Il saluto alla grata visto dal bacino, nella sala delle condotte vera: uno scatto per tempo.
## Uso: ... --script res://tests/run.gd -- res://tests/serpentone/scatti_bacino.gd <cartella> [tempo]...


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/test/inseguimento_prova.tscn")
	_vai.call_deferred()


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	for i in 200:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	print("scatto pronti %d ms" % Time.get_ticks_msec())
	var p := GameState.player
	var sala: SalaInseguimento = get_tree().current_scene.get_node("SalaInseguimento")
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = false
	env.volumetric_fog_enabled = false
	(get_tree().current_scene.get_node("Ambiente") as WorldEnvironment).environment = env
	# (solo quello che si vede dal bacino)
	var c := Vector3(48.5, -32, -7)
	for m: GeometryInstance3D in sala.find_children("*", "GeometryInstance3D", true, false):
		if not sala.serp.is_ancestor_of(m) and (m.global_transform * m.get_aabb()).abs().intersects(AABB(c - Vector3(7, 3, 7), Vector3(14, 6, 14))) == false:
			m.visible = false
	for l: Light3D in sala.find_children("*", "Light3D", true, false):
		if not sala.serp.is_ancestor_of(l) and l.global_position.distance_to(c) > 9.0:
			l.visible = false
	p.teleport(SalaInseguimento.b([46.6, 6.9, -33.95]))
	p.input_enabled = false
	sala.serp.set_process(false)
	sala.cala_grata()
	sala._lei_alla_grata()
	sala.saluto.set_process(false)
	sala.grata.global_position += Vector3.DOWN * 0.0
	for k in 40:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	for x in a.slice(2):
		while sala.saluto.t < float(x):
			sala.saluto.aggiorna(0.05)
		p.look_at_point(sala.saluto._sbarre + Vector3.UP * 0.2)
		for i in 3:
			sala.saluto.aggiorna(0.0001)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/t_%05.2f.png" % [a[1], float(x)])
		print("scatto %d ms %s" % [Time.get_ticks_msec(), x])
	get_tree().quit()
