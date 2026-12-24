extends Node3D
## Lampade con ombra ferme o che oscillano (la nave che rolla): quanto costa rifare le mappe d'ombra.
var vp: RID
func _box(p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; add_child(mi); mi.position = p
func _misura(nome: String, luci: Array, muovi: int) -> void:
	for i in 8: await get_tree().process_frame
	var g := []; var c := []; var dr := []
	for i in 15:
		for k in luci.size():
			if k < muovi: (luci[k] as Node3D).position.x += 0.02 if i % 2 == 0 else -0.02
		await RenderingServer.frame_post_draw
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		dr.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	g.sort(); c.sort(); dr.sort()
	print("OMBRE %s: gpu %.1f ms, cpu %.1f ms, draw delle ombre %d" % [nome, g[7], c[7], dr[7]])
func _ready() -> void:
	vp = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 6)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; add_child(we)
	var m := StandardMaterial3D.new(); m.roughness = 0.5
	_box(Vector3(0, -0.1, 0), Vector3(14, 0.2, 14), m); _box(Vector3(0, 4.1, 0), Vector3(14, 0.2, 14), m); _box(Vector3(0, 2, -7), Vector3(14, 4, 0.2), m)
	for i in 500: _box(Vector3(randf_range(-6, 6), randf_range(0, 2.4), randf_range(-6, 4)), Vector3.ONE * 0.2, m)
	_run.call_deferred()
func _run() -> void:
	for tipo in ["omni", "spot"]:
		var luci := []
		for i in 6:
			var l: Light3D
			if tipo == "omni": l = OmniLight3D.new(); (l as OmniLight3D).omni_range = 7.0
			else: l = SpotLight3D.new(); (l as SpotLight3D).spot_range = 7.0; (l as SpotLight3D).spot_angle = 60.0; l.rotation_degrees.x = -90
			l.shadow_enabled = true; l.position = Vector3(-4 + (i % 3) * 4, 3.4, -4 + (i / 3) * 5); add_child(l); luci.append(l)
		await _misura("6 %s ferme" % tipo, luci, 0)
		await _misura("6 %s, 2 oscillano" % tipo, luci, 2)
		await _misura("6 %s, tutte oscillano" % tipo, luci, 6)
		for l in luci: l.free()
	get_tree().quit()
