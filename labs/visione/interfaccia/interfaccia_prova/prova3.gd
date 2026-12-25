extends "res://main.gd"
## Il tubicino come lo vede il giocatore (posto vero di lancia_c1.tscn), con lei nelle otto direzioni.

func _run() -> void:
	var strisce: Array[Image] = []
	for fase in 2:
		var riga := Image.create_empty(8 * 160, 260, false, Image.FORMAT_RGB8)
		for i in 8:
			_pulisci()
			var w := Node3D.new()
			add_child(w)
			var we := WorldEnvironment.new()
			var env := Environment.new()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.012, 0.008, 0.010)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.5, 0.3, 0.3)
			env.ambient_light_energy = 0.2
			env.tonemap_mode = Environment.TONE_MAPPER_AGX
			we.environment = env
			w.add_child(we)
			var cam := Camera3D.new()
			cam.fov = 62
			w.add_child(cam)
			var om := OmniLight3D.new()
			om.position = Vector3(0.7, 0.9, -0.2)
			om.light_color = Color(1.0, 0.35, 0.25)
			om.light_energy = 0.9
			w.add_child(om)
			var dove := Vector3(0.115, -0.21, -0.65)
			var a := TAU * i / 8.0        # 0 = davanti, in senso orario (90 = destra)
			var verso := Vector3(sin(a), 0.0, -cos(a))
			var ang := deg_to_rad(38.0) if fase == 0 else 0.0
			var n := (Vector3.UP * cos(ang) - verso * sin(ang)).normalized()
			_tubo(w, dove, n, 0.58, Color(1.0, 0.30, 0.64, 0.9), 0.9 if fase == 0 else 0.0, 1.1)
			for k in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var c := Vector2i(get_viewport().get_camera_3d().unproject_position(dove))
			riga.blit_rect(im, Rect2i(c - Vector2i(80, 130), Vector2i(160, 260)), Vector2i(i * 160, 0))
		strisce.append(riga)
	var tot := Image.create_empty(1280, 520, false, Image.FORMAT_RGB8)
	for k in 2:
		tot.blit_rect(strisce[k], Rect2i(0, 0, 1280, 260), Vector2i(0, 260 * k))
	tot.save_jpg("res://out/tubicino_otto_direzioni.jpg", 0.92)
	print("SCATTO tubicino_otto_direzioni")
	get_tree().quit()

func _tubo(w: Node3D, dove: Vector3, n: Vector3, livello: float, colore: Color, bolle: float, luce: float) -> void:
	var R := 0.0285
	var H := 0.18
	var vetro := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = R
	cm.bottom_radius = R
	cm.height = H
	vetro.mesh = cm
	var mv := StandardMaterial3D.new()
	mv.albedo_color = Color(0.75, 0.95, 1.0, 0.14)
	mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.roughness = 0.08
	mv.rim_enabled = true
	mv.rim = 0.6
	vetro.material_override = mv
	vetro.position = dove
	w.add_child(vetro)
	for y in [-0.5, 0.5]:
		var tp := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = R * 1.18
		tc.bottom_radius = R * 1.18
		tc.height = 0.012
		tp.mesh = tc
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.98, 0.55, 0.12)
		tp.material_override = mt
		tp.position = dove + Vector3(0, y * H, 0)
		w.add_child(tp)
	var liq := MeshInstance3D.new()
	var cl := CylinderMesh.new()
	cl.top_radius = R * 0.82
	cl.bottom_radius = R * 0.82
	cl.height = H * 0.94
	cl.rings = 24
	liq.mesh = cl
	liq.position = dove
	var ml := ShaderMaterial.new()
	ml.shader = load("res://shaders/liquido.gdshader")
	ml.set_shader_parameter("color", colore)
	ml.set_shader_parameter("normale", n)
	ml.set_shader_parameter("centro", dove + Vector3(0, -H * 0.47 + H * 0.94 * livello, 0))
	ml.set_shader_parameter("bolle", bolle)
	ml.set_shader_parameter("emission_energy", luce)
	ml.set_shader_parameter("tempo", 2.0)
	liq.material_override = ml
	w.add_child(liq)
