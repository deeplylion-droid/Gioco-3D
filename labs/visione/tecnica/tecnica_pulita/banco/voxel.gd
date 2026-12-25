extends Node3D
## VoxelGI: quanto costa una luce che pulsa, se la luce entra nel GI oppure no (light_bake_mode).
var vp: RID
func _box(p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(mi); mi.position = p
func _misura(nome: String, luci: Array, pulsa: int) -> void:
	for i in 10: await get_tree().process_frame
	var g := []
	for i in 21:
		for k in luci.size():
			if k < pulsa: (luci[k] as Light3D).light_energy = 1.0 + 0.5 * sin(i * 0.7 + k)
		await RenderingServer.frame_post_draw
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	g.sort()
	print("VOXEL %s: gpu mediana %.1f ms (min %.1f)" % [nome, g[10], g[0]])
func _ready() -> void:
	vp = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 6)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; add_child(we)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.7, 0.7, 0.7)
	_box(Vector3(0, -0.1, 0), Vector3(20, 0.2, 20), m); _box(Vector3(0, 6.1, 0), Vector3(20, 0.2, 20), m); _box(Vector3(0, 3, -10), Vector3(20, 6, 0.2), m); _box(Vector3(-10, 3, 0), Vector3(0.2, 6, 20), m); _box(Vector3(10, 3, 0), Vector3(0.2, 6, 20), m)
	for i in 40: _box(Vector3(randf_range(-8, 8), randf_range(0.5, 2), randf_range(-8, 4)), Vector3(1, 1.5, 1), m)
	_run.call_deferred()
func _run() -> void:
	var luci := []
	for i in 12:
		var l := OmniLight3D.new(); l.omni_range = 7.0; l.light_energy = 1.0; l.position = Vector3(-7 + (i % 4) * 4.6, 4.5, -7 + (i / 4) * 5); add_child(l); luci.append(l)
	await _misura("senza GI, 12 luci ferme", luci, 0)
	var gi := VoxelGI.new(); gi.size = Vector3(20.5, 6.5, 20.5); gi.subdiv = VoxelGI.SUBDIV_128; add_child(gi); gi.position = Vector3(0, 3, 0)
	gi.bake(self)
	await _misura("con GI, luci ferme", luci, 0)
	await _misura("con GI, 1 pulsa", luci, 1)
	await _misura("con GI, 6 pulsano", luci, 6)
	for k in 6: (luci[k] as Light3D).light_bake_mode = Light3D.BAKE_DISABLED
	await _misura("con GI, 6 pulsano ma fuori dal GI", luci, 6)
	await _misura("con GI, luci ferme di nuovo", luci, 0)
	get_tree().quit()
