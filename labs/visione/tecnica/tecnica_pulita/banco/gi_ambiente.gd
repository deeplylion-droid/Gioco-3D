extends "res://gi_qualita.gd"
## La luce d'ambiente uniforme arriva dentro un VoxelGI?
func _media() -> String:
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var d := im.get_data(); var s := 0.0; var n := 0; var k := 0
	for i in range(0, d.size(), 3 * 7):
		var m := maxi(d[i], maxi(d[i + 1], d[i + 2])); s += m; k += 1
		if m < 13: n += 1
	return "canale massimo medio %.1f, nero %.0f%%" % [s / k, 100.0 * n / k]
func _run() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.fov = 75
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.6, 0.7); e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.4; add_child(we)
	_stanza(); var r := get_child(get_child_count() - 1) as Node3D
	cam.look_at_from_position(Vector3(-0.2, 1.65, 3.1), Vector3(-0.8, 1.1, -2))
	for a in [0.05, 0.4]:
		e.ambient_light_energy = a; print("AMB senza GI, ambiente %.2f: %s" % [a, await _media()])
	var gi := VoxelGI.new(); gi.size = Vector3(8.6, 3.8, 7.6); gi.subdiv = VoxelGI.SUBDIV_64; add_child(gi); gi.position = Vector3(0, 1.5, 0); gi.bake(r)
	for dentro in [false, true]:
		gi.data.interior = dentro
		for a in [0.05, 0.4]:
			e.ambient_light_energy = a; print("AMB GI interior=%s, ambiente %.2f: %s" % [dentro, a, await _media()])
	get_tree().quit()
