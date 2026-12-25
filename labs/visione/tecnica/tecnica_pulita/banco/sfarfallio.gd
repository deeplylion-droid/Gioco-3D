extends Node3D
## Un neon che sfarfalla con visible, dentro una sonda UPDATE_ONCE: la sonda si rifa'?
var vp: RID
func _box(p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; add_child(mi); mi.position = p
func _misura(nome: String, luce: Light3D, modo: String) -> void:
	for i in 14: await get_tree().process_frame
	var t := []; var d := []
	for i in 24:
		if modo == "visible": luce.visible = i % 2 == 0
		elif modo == "energia": luce.light_energy = 6.0 if i % 2 == 0 else 0.01
		await RenderingServer.frame_post_draw
		t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); d.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	luce.visible = true; luce.light_energy = 6.0
	t.sort(); d.sort()
	print("SFARF %s: ms mediana %.1f, draw mediana %d (min %d max %d)" % [nome, t[12], d[12], d[0], d[-1]])
func _ready() -> void:
	vp = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 4)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; add_child(we)
	var m := StandardMaterial3D.new(); m.roughness = 0.2
	_box(Vector3(0, -0.1, 0), Vector3(10, 0.2, 10), m); _box(Vector3(0, 4.1, 0), Vector3(10, 0.2, 10), m)
	_box(Vector3(-5, 2, 0), Vector3(0.2, 4, 10), m); _box(Vector3(5, 2, 0), Vector3(0.2, 4, 10), m); _box(Vector3(0, 2, -5), Vector3(10, 4, 0.2), m)
	for i in 150: _box(Vector3(randf_range(-4, 4), randf_range(0, 3), randf_range(-4, 4)), Vector3.ONE * 0.15, m)
	var luce := OmniLight3D.new(); luce.position = Vector3(0, 3, -1); luce.omni_range = 12; luce.light_energy = 6; add_child(luce)
	_run.call_deferred(luce)
func _run(luce: Light3D) -> void:
	await _misura("senza sonda, luce ferma", luce, "")
	await _misura("senza sonda, visible", luce, "visible")
	var s := ReflectionProbe.new(); s.size = Vector3(10, 4.2, 10); s.position = Vector3(0, 2, 0); s.interior = true; add_child(s)
	await _misura("con sonda, luce ferma", luce, "")
	await _misura("con sonda, visible", luce, "visible")
	await _misura("con sonda, energia", luce, "energia")
	get_tree().quit()
