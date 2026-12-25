extends SceneTree
## Sei modelli con luci ferme e niente a caso, per confrontare due importazioni pixel per pixel: -- <cartella> <nome>

const M := ["ambiente/torre/torre_struttura.glb", "ambiente/torre/torre_scivoli.glb", "ambiente/inseguimento/inseguimento_tubi.glb",
		"ambiente/inseguimento/inseguimento_struttura.glb", "enigma_acquari/cilindro_base.glb", "ambienti_tecnici/arredo_risalita/arredo_risalita.gltf"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	for c in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.22, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = e
	root.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-50, 35, 0)
	root.add_child(sole)
	var cam := Camera3D.new()
	cam.far = 400.0
	root.add_child(cam)
	cam.make_current()
	for f in M:
		var s: Node3D = load("res://assets/" + f).instantiate()
		root.add_child(s)
		var b := AABB()
		for l in s.find_children("*", "Light3D", true, false):
			(l as Light3D).visible = false
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			var q := mi.global_transform * mi.get_aabb()
			b = q if b.size == Vector3.ZERO else b.merge(q)
		cam.look_at_from_position(b.get_center() + Vector3(0.45, 0.35, 0.6) * b.size.length() * 0.62, b.get_center())
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join("%s_%s.png" % [a[1], f.get_file().get_basename()]))
		s.free()
	quit()
