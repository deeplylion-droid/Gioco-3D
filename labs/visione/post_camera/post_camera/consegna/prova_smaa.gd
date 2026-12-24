extends SceneTree
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var w := Node3D.new(); root.add_child(w)
	var cam := Camera3D.new(); w.add_child(cam); cam.position = Vector3(0, 0, 4)
	var we := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.0010, 0.0012, 0.0016)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; we.environment = env; w.add_child(we)
	root.use_debanding = false
	# barre storte: chiara, scura, scurissima (valori sRGB circa 160, 14, 9 su fondo 3-5)
	var i := 0
	for v in [0.36, 0.0044, 0.0028]:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.35, 8, 0.1); b.mesh = bm
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(v, v, v).linear_to_srgb(); b.material_override = m
		b.position = Vector3(-1.9 + i * 1.9, 0, 0); b.rotation.z = 0.12; w.add_child(b); i += 1
	for modo in [0, 2]:
		root.screen_space_aa = modo
		for k in 5: await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("res://smaa_%d.png" % modo)
		# per ogni barra: quanti pixel intermedi sul bordo (ne' fondo ne' barra)
		var riga := ""
		for b in 3:
			var x0 := int(1280 * (0.5 + (-1.9 + b * 1.9) / 4.0 / (2.0 * tan(deg_to_rad(37.5)) * 16.0 / 9.0))) 
			var fondo := img.get_pixel(maxi(x0 - 108, 0), 360); var barra := img.get_pixel(x0, 360); var misti := 0
			for y in range(200, 520):
				for x in range(maxi(x0 - 110, 0), x0 + 110):
					var p := img.get_pixel(x, y).g
					if absf(p - fondo.g) > 0.003 and absf(p - barra.g) > 0.003: misti += 1
			riga += "  barra %d (%d su %d): %d pixel sfumati" % [b, roundi(barra.g * 255), roundi(fondo.g * 255), misti]
		print("AA=", modo, riga)
	print("soglia ", ProjectSettings.get_setting("rendering/anti_aliasing/quality/smaa_edge_detection_threshold")); quit()
