extends SceneTree
## Due verifiche: (1) Texture2DArray BC7 fatto da script, salvato e riletto; (2) VoxelGI con uno ShaderMaterial.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ims: Array[Image] = []
	var t0 := Time.get_ticks_msec()
	for i in 2:
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://tex/A_%02d.png" % i))
		im.generate_mipmaps()
		var e := im.compress(Image.COMPRESS_BPTC)
		print("compressione BPTC strato ", i, " esito ", e, " formato ", im.get_format(), " (", Image.FORMAT_BPTC_RGBA, ") byte ", im.get_data_size())
		ims.append(im)
	print("tempo ", Time.get_ticks_msec() - t0, " ms")
	var arr := Texture2DArray.new()
	print("crea ", arr.create_from_images(ims), " strati ", arr.get_layers())
	print("salva ", ResourceSaver.save(arr, "user://prova_array.res", ResourceSaver.FLAG_COMPRESS))
	var r: Texture2DArray = load("user://prova_array.res")
	print("riletto ", r, " ", r.get_width() if r else 0, " strati ", r.get_layers() if r else 0, " peso ", FileAccess.open("user://prova_array.res", FileAccess.READ).get_length())
	# VoxelGI
	for tipo in ["StandardMaterial3D", "ShaderMaterial"]:
		var radice := Node3D.new()
		root.add_child(radice)
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(3, 0.5, 3)
		mi.mesh = b
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if tipo == "StandardMaterial3D":
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.5, 0.0, 0.0)
			mi.material_override = m
		else:
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.21, 0.0, 0.0); }\n"
			var m := ShaderMaterial.new()
			m.shader = sh
			mi.material_override = m
		radice.add_child(mi)
		var gi := VoxelGI.new()
		gi.size = Vector3(4, 4, 4)
		gi.subdiv = VoxelGI.SUBDIV_64
		radice.add_child(gi)
		await process_frame
		gi.bake(radice)
		var d := gi.data.get_data_cells()
		# ogni cella: 4 interi (posizione, albedo RGBA8, emissione, normale)
		var v := d.to_int32_array()
		if v.size() >= 8:
			var a := v[v.size() - 3]
			print("VoxelGI ", tipo, ": celle ", v.size() / 4, ", albedo dell'ultima cella = (", a & 255, ", ", (a >> 8) & 255, ", ", (a >> 16) & 255, ")")
		else:
			print("VoxelGI ", tipo, ": niente dati ", v.size())
		radice.queue_free()
	quit()
