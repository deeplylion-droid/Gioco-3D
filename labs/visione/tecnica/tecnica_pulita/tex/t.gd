extends Node
func _t() -> float: return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
func _ready() -> void: _run.call_deferred()
func _run() -> void:
	for i in 5: await get_tree().process_frame
	var tieni := []
	for n in ["a", "b", "basis"]:
		var p := _t(); var t0 := Time.get_ticks_usec(); tieni.append(load("res://%s.png" % n)); var ms := (Time.get_ticks_usec() - t0) / 1000.0
		for i in 3: await get_tree().process_frame
		print("TEX %s.png: +%.1f MB in memoria video, caricata in %.0f ms" % [n, _t() - p, ms])
	get_tree().quit()
