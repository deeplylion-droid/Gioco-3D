extends Node3D
var cam: Camera3D
var vp: RID
func _ready() -> void:
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 6)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.05, 0.05, 0.06)
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(we)
	_stanza()
	_run.call_deferred()
func _box(p: Vector3, s: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	mi.position = p
	return mi
func _stanza() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.62, 0.6)
	m.roughness = 0.35
	_box(Vector3(0, -0.1, 0), Vector3(12, 0.2, 14), m)
	_box(Vector3(0, 4.1, 0), Vector3(12, 0.2, 14), m)
	_box(Vector3(-6, 2, 0), Vector3(0.2, 4, 14), m)
	_box(Vector3(6, 2, 0), Vector3(0.2, 4, 14), m)
	_box(Vector3(0, 2, -7), Vector3(12, 4, 0.2), m)
	for i in 12:
		_box(Vector3(randf_range(-4, 4), 0.5, randf_range(-5, 2)), Vector3.ONE, m)
func _mediana(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]
func _tempo(n := 9) -> float:
	for i in 5:
		await get_tree().process_frame
	var t := []
	for i in n:
		await RenderingServer.frame_post_draw
		t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	return _mediana(t)
func _luci(tipo: String, n: int, ombra: bool) -> Array:
	var out := []
	for i in n:
		var l: Light3D
		if tipo == "omni":
			l = OmniLight3D.new(); (l as OmniLight3D).omni_range = 14.0
		elif tipo == "spot":
			l = SpotLight3D.new(); (l as SpotLight3D).spot_range = 14.0; (l as SpotLight3D).spot_angle = 65.0; l.rotation_degrees.x = -90
		else:
			l = AreaLight3D.new(); l.set("area_range", 14.0); l.set("area_size", Vector2(1.2, 0.1)); l.rotation_degrees.x = -90
		l.light_energy = 0.5
		l.shadow_enabled = ombra
		l.position = Vector3(-4 + (i % 4) * 2.6, 3.7, -4 + (i / 4) * 4)
		add_child(l)
		out.append(l)
	return out
func _run() -> void:
	var base := await _tempo()
	print("BANCO base senza luci: %.2f ms" % base)
	for giro in 2:
		for c in [["omni", false], ["area", false], ["spot", true], ["omni", true], ["area", true]]:
			var l := _luci(c[0], 8, c[1])
			var t := await _tempo()
			print("BANCO giro %d: 8 luci %s%s: %.2f ms (+%.2f per luce)" % [giro, c[0], " con ombra" if c[1] else "", t, (t - base) / 8.0])
			for x in l: x.free()
	# occlusione: 1200 cubi dietro la parete di fondo
	var mats := []
	for i in 40:
		var m := StandardMaterial3D.new(); m.albedo_color = Color(randf(), randf(), randf()); mats.append(m)
	var radice := Node3D.new(); add_child(radice)
	for i in 1200:
		var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new() if i % 2 else BoxMesh.new(); mi.material_override = mats[i % 40]
		radice.add_child(mi); mi.position = Vector3(randf_range(-5, 5), randf_range(0.5, 3.5), randf_range(-40, -9))
	for i in 6: await get_tree().process_frame
	print("OCCLUSIONE senza occlusori: oggetti %d, draw %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var oc := OccluderInstance3D.new(); var bo := BoxOccluder3D.new(); bo.size = Vector3(12, 4, 0.2); oc.occluder = bo; add_child(oc); oc.position = Vector3(0, 2, -7)
	for i in 12: await get_tree().process_frame
	print("OCCLUSIONE con una scatola sulla parete: oggetti %d, draw %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	oc.free()
	# spegnere una zona intera: 7200 nodi
	for i in 6000:
		var n := MeshInstance3D.new(); n.mesh = null; radice.get_child(i % 1200).add_child(n)
	await get_tree().process_frame
	for g in 3:
		var t0 := Time.get_ticks_usec(); radice.visible = false; var t1 := Time.get_ticks_usec()
		await get_tree().process_frame
		var t2 := Time.get_ticks_usec(); radice.visible = true; var t3 := Time.get_ticks_usec()
		await get_tree().process_frame
		print("ZONA di 7200 nodi: spenta in %.1f ms, accesa in %.1f ms" % [(t1 - t0) / 1000.0, (t3 - t2) / 1000.0])
	radice.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	print("ZONA spenta: oggetti %d, draw %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
