extends "res://tests/serpentone/scatti_bacino.gd"
## Il baracchino con la foto uscita, dagli occhi del giocatore nel bacino.


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	for i in 200:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	var p := GameState.player
	var sala: SalaInseguimento = get_tree().current_scene.get_node("SalaInseguimento")
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = false
	env.volumetric_fog_enabled = false
	(get_tree().current_scene.get_node("Ambiente") as WorldEnvironment).environment = env
	var c := Vector3(43.5, -32, -5)
	for m: GeometryInstance3D in sala.find_children("*", "GeometryInstance3D", true, false):
		if not (m.global_transform * m.get_aabb()).abs().intersects(AABB(c - Vector3(4, 3, 4), Vector3(8, 6, 8))):
			m.visible = false
	for l: Light3D in sala.find_children("*", "Light3D", true, false):
		if l.global_position.distance_to(c) > 7.0:
			l.visible = false
	p.input_enabled = false
	p.water_pack.set_equipped(false, false)
	var bar := sala.baracchino
	var f := FotoRicordo.new()
	add_child(f)
	f.texture = ImageTexture.create_from_image(Image.load_from_file(a[2]))
	bar.foto = f
	bar.stampa()
	var tv := sala.get_node("Televisore")
	for m in tv.find_children("*", "MeshInstance3D", true, false):
		print("scatto tv ", (m.global_transform * m.get_aabb()).abs(), " bar ", bar.global_position)
	for k in 90:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	for v in [Vector3(45.6, -33.98, -4.2), Vector3(43.7, -33.98, -4.95)]:
		p.teleport(v)
		p.look_at_point(bar.global_position + Vector3.UP * (1.0 if v.x > 45 else 0.85))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/b_%.1f.png" % [a[1], v.x])
		print("scatto %d ms" % Time.get_ticks_msec())
	get_tree().quit()
