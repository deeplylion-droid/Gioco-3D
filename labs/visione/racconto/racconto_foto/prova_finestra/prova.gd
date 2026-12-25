extends SceneTree
# La stanza finta e' un telo a 4 m con la stessa immagine: se la finestra e' giusta, dentro la foto si vede
# esattamente quello che si vedrebbe senza la foto, comunque si giri la testa e si sposti la mano.
func _initialize() -> void:
	var img := Image.load_from_file("res://foto.png"); var tex := ImageTexture.create_from_image(img)
	var k := 0.4112
	var mondo := Node3D.new(); root.add_child(mondo)
	var cam := Camera3D.new(); cam.fov = 62.0; cam.near = 0.05; mondo.add_child(cam); cam.position = Vector3(0, 1.6, 0)
	var telo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 2.0 * k * 4.0; telo.mesh = q
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = tex; telo.material_override = mt
	telo.position = Vector3(0, 1.6, -4.0); mondo.add_child(telo)
	var foto := MeshInstance3D.new(); var f := QuadMesh.new(); f.size = Vector2.ONE * 0.0788; foto.mesh = f
	var m := ShaderMaterial.new(); m.shader = load("res://foto_finestra.gdshader"); m.set_shader_parameter("allora", tex)
	m.set_shader_parameter("base_x", Vector3.RIGHT); m.set_shader_parameter("base_y", Vector3.UP); m.set_shader_parameter("base_z", Vector3.FORWARD)
	m.set_shader_parameter("finestra", 1.0); foto.material_override = m; cam.add_child(foto)
	for i in 6: await process_frame
	var righe := []
	for caso in [[0.0, 0.0, Vector3(0, 0, -0.18), 0.0], [9.0, -4.0, Vector3(0.03, -0.02, -0.18), 7.0], [-11.0, 5.0, Vector3(-0.045, 0.012, -0.16), -9.0], [4.0, 2.0, Vector3(0.02, 0.03, -0.20), 14.0]]:
		cam.rotation_degrees = Vector3(caso[1], caso[0], 0); foto.position = caso[2]; foto.rotation_degrees = Vector3(0, 0, caso[3])
		foto.visible = true; await process_frame; await process_frame; await RenderingServer.frame_post_draw
		var con := root.get_texture().get_image()
		foto.visible = false; await process_frame; await process_frame; await RenderingServer.frame_post_draw
		var senza := root.get_texture().get_image()
		# solo i punti dentro la foto
		var somma := 0.0; var n := 0; var peggio := 0.0
		for a in range(-18, 19): for b in range(-18, 19):
			var w: Vector3 = foto.global_transform * Vector3(a / 18.0 * 0.036, b / 18.0 * 0.036, 0)
			var s := cam.unproject_position(w); var x := int(s.x); var y := int(s.y)
			if x < 0 or y < 0 or x >= con.get_width() or y >= con.get_height(): continue
			var c1 := con.get_pixel(x, y); var c2 := senza.get_pixel(x, y)
			var e := maxf(absf(c1.r - c2.r), maxf(absf(c1.g - c2.g), absf(c1.b - c2.b))) * 255.0
			somma += e; n += 1; peggio = maxf(peggio, e)
		righe.append("testa %+.0f %+.0f, foto girata %+.0f: scarto medio %.2f su 255, massimo %.1f (%d punti)" % [caso[0], caso[1], caso[3], somma / n, peggio, n])
	for r in righe: print("FINESTRA ", r)
	quit()
