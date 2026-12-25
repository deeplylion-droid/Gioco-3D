extends Node3D
func _t() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
func _aspetta(n := 8) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position.z = 4
	var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); add_child(mi)
	_run.call_deferred()
func _run() -> void:
	await _aspetta()
	for lato in [1024, 2048]:
		var tieni := []; var nodi := []
		var im := Image.create_empty(lato, lato, true, Image.FORMAT_RGBA8); im.fill(Color(0.3, 0.5, 0.2, 0.5)); im.compress(Image.COMPRESS_BPTC)
		var b := _t()
		for i in 12: tieni.append(ImageTexture.create_from_image(im))
		await _aspetta(4)
		var solo := _t()
		for i in 12:
			var d := Decal.new(); d.texture_albedo = tieni[i]; add_child(d); nodi.append(d)
		await _aspetta()
		print("MEM 12 texture %d BC7: %.0f MB; usate da 12 Decal: +%.0f MB di atlante" % [lato, solo - b, _t() - solo])
		for n in nodi: n.free()
		tieni.clear(); await _aspetta(4)
	var gb := _t()
	var gi := VoxelGI.new(); gi.size = Vector3(41, 21, 45); gi.subdiv = VoxelGI.SUBDIV_256
	var pav := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(40, 0.2, 44); pav.mesh = bm; pav.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(pav)
	add_child(gi); gi.bake(self); await _aspetta()
	print("MEM VoxelGI della sala (41x21x45, 256): +%.0f MB texture, buffer totali %.0f" % [_t() - gb, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0]); gb = _t()
	var sv := SubViewport.new(); sv.size = Vector2i(320, 180); sv.positional_shadow_atlas_size = 4096; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var c2 := Camera3D.new(); sv.add_child(c2); add_child(sv); sv.world_3d = get_world_3d(); c2.current = true
	var l := OmniLight3D.new(); l.shadow_enabled = true; add_child(l)
	await _aspetta()
	print("MEM un SubViewport 3D 320x180 con atlante ombre 4096: +%.0f MB" % (_t() - gb))
	get_tree().quit()
