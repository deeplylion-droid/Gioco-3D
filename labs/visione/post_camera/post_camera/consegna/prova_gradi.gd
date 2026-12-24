extends SceneTree
# Passa ogni grado per il motore vero e scrive cosa esce per grigio, rosso d'emergenza e rosa di lei.
var rd: RenderingDevice; var tex: RID; var pipe: RID; var sh: RID; var uset: RID; var buf: RID
func _init() -> void: _run.call_deferred()
func _gpu(misto: float, dati: PackedFloat32Array) -> void:
	if rd == null:
		rd = RenderingServer.get_rendering_device()
		var f := RDShaderSource.new(); f.source_compute = FileAccess.get_file_as_string("res://lut_viva.glsl").replace("#[compute]\n", "")
		var sp := rd.shader_compile_spirv_from_source(f); sh = rd.shader_create_from_spirv(sp); pipe = rd.compute_pipeline_create(sh)
		var tf := RDTextureFormat.new(); tf.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; tf.texture_type = RenderingDevice.TEXTURE_TYPE_3D; tf.width = 64; tf.height = 64; tf.depth = 64
		tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		tex = rd.texture_create(tf, RDTextureView.new(), []); buf = rd.storage_buffer_create(dati.size() * 4, dati.to_byte_array())
		var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.binding = 0; u.add_id(tex)
		var u2 := RDUniform.new(); u2.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; u2.binding = 1; u2.add_id(buf); uset = rd.uniform_set_create([u, u2], sh, 0)
	rd.buffer_update(buf, 0, dati.size() * 4, dati.to_byte_array())
	var cl := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(cl, pipe); rd.compute_list_bind_uniform_set(cl, uset, 0)
	rd.compute_list_set_push_constant(cl, PackedFloat32Array([1.0 - misto, misto, 0.0, 0.0, 1.0, 64.0, 1.0, 1.0]).to_byte_array(), 32); rd.compute_list_dispatch(cl, 8, 8, 8); rd.compute_list_end()
func _dati(g: Array) -> PackedFloat32Array:
	var p: Array = g[0]; var o: Array = g[2]; var l: Array = g[4]
	return PackedFloat32Array([p[0] / 255.0, p[1] / 255.0, p[2] / 255.0, 0.0, 1, 1, 1, g[1], 1, 1, 1, 0.42, o[0], o[1], o[2], g[3], l[0], l[1], l[2], g[5]])
func _run() -> void:
	var G: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gradi.json"))
	var shs := Shader.new(); shs.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled;\nvoid vertex(){ POSITION = vec4(VERTEX.xy, 0.5, 1.0);} \nvoid fragment(){ float ev = mix(-12.0, 3.0, SCREEN_UV.x); vec3 t = SCREEN_UV.y < 0.33 ? vec3(1.0) : (SCREEN_UV.y < 0.66 ? vec3(1.0, 0.05, 0.03) : vec3(1.0, 0.35, 0.6)); ALBEDO = t * 0.18 * pow(2.0, ev); }"
	var w := Node3D.new(); root.add_child(w); var cam := Camera3D.new(); w.add_child(cam)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm; var m := ShaderMaterial.new(); m.shader = shs; q.material_override = m; q.extra_cull_margin = 16384; w.add_child(q)
	var we := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; we.environment = env; w.add_child(we)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.adjustment_enabled = true
	RenderingServer.call_on_render_thread(_gpu.bind(0.0, _dati(G["interni"]) + _dati(G["lei_vicina"]))); await process_frame
	var t3 := Texture3DRD.new(); t3.texture_rd_rid = tex; env.adjustment_color_correction = t3
	var out := {}
	for k in G:
		var g: Array = G[k]; var lei: bool = k == "lei_vicina"
		var base: Array = G["sala_buio"] if lei else g
		env.tonemap_agx_contrast = base[6]; env.tonemap_exposure = pow(2.0, base[7])
		RenderingServer.call_on_render_thread(_gpu.bind(1.0 if lei else 0.0, _dati(base) + _dati(G["lei_vicina"])))
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image(); var r := {}
		for riga in [["grigio", 0.16], ["rosso", 0.5], ["rosa", 0.84]]:
			var v := []
			for ek in 61:
				var ev := -12.0 + ek * 0.25; var p := img.get_pixel(clampi(int((ev + 12.0) / 15.0 * 1280), 0, 1279), int(riga[1] * 720)); v.append([ev, roundi(p.r * 255), roundi(p.g * 255), roundi(p.b * 255)])
			r[riga[0]] = v
		out[k] = r
	var fo := FileAccess.open("res://gradi_out.json", FileAccess.WRITE); fo.store_string(JSON.stringify(out)); fo.close(); print("FATTO"); quit()
