extends Node3D
func _t() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
func _aspetta(n := 7) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position.z = 4
	_run.call_deferred()
func _run() -> void:
	await _aspetta()
	for c in [[Vector3(41, 21, 45), VoxelGI.SUBDIV_256, "sala 256 (oggi)"], [Vector3(41, 21, 45), VoxelGI.SUBDIV_128, "sala 128"], [Vector3(41, 21, 45), VoxelGI.SUBDIV_64, "sala 64"], [Vector3(24, 4, 5), VoxelGI.SUBDIV_128, "corridoio 24x4x5 128"], [Vector3(8, 4, 7), VoxelGI.SUBDIV_128, "stanza 8x4x7 128"], [Vector3(8, 4, 7), VoxelGI.SUBDIV_64, "stanza 8x4x7 64"]]:
		var b := _t(); var bb := Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0
		var pav := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(c[0].x - 1, 0.2, c[0].z - 1); pav.mesh = bm; pav.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(pav)
		var gi := VoxelGI.new(); gi.size = c[0]; gi.subdiv = c[1]; add_child(gi); gi.bake(self); await _aspetta()
		print("MEM VoxelGI %s: +%.0f MB texture, +%.0f buffer" % [c[2], _t() - b, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0 - bb])
		gi.visible = false; await _aspetta(4)
		print("MEM   nascosta: %.0f MB rispetto a prima" % (_t() - b))
		gi.free(); pav.free(); await _aspetta(5)
	get_tree().quit()
