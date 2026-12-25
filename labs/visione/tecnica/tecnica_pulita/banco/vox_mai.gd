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
	var pav := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(40, 0.2, 40); pav.mesh = bm; pav.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(pav)
	var cotto := VoxelGI.new(); cotto.size = Vector3(41, 21, 45); cotto.subdiv = VoxelGI.SUBDIV_128; add_child(cotto); cotto.bake(self); var dati := cotto.data; cotto.free(); await _aspetta(8)
	var b := _t()
	var gi := VoxelGI.new(); gi.size = Vector3(41, 21, 45); gi.subdiv = VoxelGI.SUBDIV_128; gi.data = dati; gi.visible = false; add_child(gi); await _aspetta(10)
	print("MEM VoxelGI con dati, mai visibile: +%.0f MB" % (_t() - b))
	gi.visible = true; await _aspetta(8); print("MEM VoxelGI visibile: +%.0f MB" % (_t() - b))
	gi.visible = false; await _aspetta(8); print("MEM VoxelGI rinascosta: +%.0f MB" % (_t() - b))
	gi.data = null; await _aspetta(8); print("MEM VoxelGI senza dati: +%.0f MB" % (_t() - b))
	gi.free(); await _aspetta(8); print("MEM VoxelGI liberata: +%.0f MB" % (_t() - b))
	get_tree().quit()
