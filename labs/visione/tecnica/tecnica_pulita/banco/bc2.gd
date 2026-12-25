extends Node3D
func _mb() -> String:
	return "texture %.0f MB, buffer %.0f, video %.0f" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam)
	_run.call_deferred()
func _run() -> void:
	for i in 6: await get_tree().process_frame
	print("BC2 vuoto: ", _mb())
	var tieni := []
	var im := Image.create_empty(1024, 1024, true, Image.FORMAT_RGBA8); im.fill(Color(0.3, 0.5, 0.2)); im.compress(Image.COMPRESS_BPTC)
	for i in 40: tieni.append(ImageTexture.create_from_image(im))
	for i in 6: await get_tree().process_frame
	print("BC2 40 texture 1024 BC7 con mipmap (attesi %.0f MB): " % (40 * im.get_data_size() / 1048576.0), _mb())
	for p in [2048, 4096, 8192]:
		get_viewport().positional_shadow_atlas_size = p
		RenderingServer.directional_shadow_atlas_set_size(p, true)
		var l := OmniLight3D.new(); l.shadow_enabled = true; add_child(l); var d := DirectionalLight3D.new(); d.shadow_enabled = true; add_child(d)
		var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); add_child(mi); mi.position.z = -3
		for i in 6: await get_tree().process_frame
		print("BC2 atlanti ombre %d: " % p, _mb())
		l.free(); d.free(); mi.free()
	get_tree().quit()
