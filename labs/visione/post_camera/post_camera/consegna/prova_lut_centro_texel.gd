extends SceneTree
func _init() -> void: _run.call_deferred()
func _lut(n: int, modo: int) -> Texture3D:
	var fette: Array[Image] = []
	for b in n:
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBF)
		for g in n:
			for r in n:
				var c := Color(r, g, b) / float(n - 1) if modo == 0 else Color((r + 0.5) / n, (g + 0.5) / n, (b + 0.5) / n)
				img.set_pixel(r, g, c)
		fette.append(img)
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBF, n, n, n, false, fette); return t
func _run() -> void:
	var shs := Shader.new(); shs.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled;\nvoid vertex(){ POSITION = vec4(VERTEX.xy, 0.5, 1.0);} \nvoid fragment(){ float s = SCREEN_UV.x * 64.0 / 255.0; ALBEDO = vec3(pow((s + 0.055) / 1.055, 2.4)) * step(0.04045, s) + vec3(s / 12.92) * (1.0 - step(0.04045, s)); }"
	var w := Node3D.new(); root.add_child(w); var cam := Camera3D.new(); w.add_child(cam)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm; var m := ShaderMaterial.new(); m.shader = shs; q.material_override = m; q.extra_cull_margin = 16384; w.add_child(q)
	var we := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; we.environment = env; w.add_child(we); env.adjustment_enabled = true
	root.use_debanding = false
	for c in [["nessuna", null], ["neutra come oggi, q/31", _lut(32, 0)], ["neutra (q+0,5)/32", _lut(32, 1)], ["neutra (q+0,5)/64", _lut(64, 1)]]:
		env.adjustment_color_correction = c[1]
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image(); var s := ""
		for v in [2, 4, 6, 8, 12, 16, 24, 32, 48]:
			s += "  %d>%d" % [v, roundi(img.get_pixel(int(v / 64.0 * 1280), 300).r * 255)]
		print("%-26s" % c[0], s)
	quit()
