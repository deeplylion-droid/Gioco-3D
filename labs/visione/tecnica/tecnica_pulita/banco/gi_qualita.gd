extends Node3D
## Quanto cambia l'immagine passando il VoxelGI da 256/128 a 128/64. Stanza e sala con le misure vere del gioco.
var mats := {}
func _m(c: Color, r := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; return m
func _box(r: Node3D, p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; r.add_child(mi); mi.position = p
func _omni(r: Node3D, p: Vector3, c: Color, e: float, raggio: float, ombra := true) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = raggio; l.shadow_enabled = ombra; r.add_child(l); l.position = p
func _spot(r: Node3D, p: Vector3, a: Vector3, c: Color, e: float, raggio: float, ang: float) -> void:
	var l := SpotLight3D.new(); l.light_color = c; l.light_energy = e; l.spot_range = raggio; l.spot_angle = ang; l.shadow_enabled = true; r.add_child(l); l.look_at_from_position(p, a, Vector3.FORWARD if absf((a - p).normalized().y) > 0.95 else Vector3.UP)
func _stanza() -> Node3D:
	var r := Node3D.new(); add_child(r)
	var muro := _m(Color(0.62, 0.66, 0.62)); var pav := _m(Color(0.35, 0.33, 0.30), 0.35); var legno := _m(Color(0.45, 0.28, 0.16))
	_box(r, Vector3(0, -0.1, 0), Vector3(8, 0.2, 7), pav); _box(r, Vector3(0, 3.1, 0), Vector3(8, 0.2, 7), muro)
	_box(r, Vector3(0, 1.5, -3.6), Vector3(8, 3.4, 0.2), muro); _box(r, Vector3(0, 1.5, 3.6), Vector3(8, 3.4, 0.2), muro)
	_box(r, Vector3(-4.1, 1.5, 0), Vector3(0.2, 3.4, 7), muro); _box(r, Vector3(4.1, 1.5, 0), Vector3(0.2, 3.4, 7), muro)
	# tramezzo sottile (12 cm) con la porta aperta: dietro c'e' la lampada rossa
	_box(r, Vector3(1.2, 1.5, -1.9), Vector3(0.12, 3.0, 3.2), muro); _box(r, Vector3(1.2, 1.5, 2.0), Vector3(0.12, 3.0, 3.0), muro); _box(r, Vector3(1.2, 2.6, 0.1), Vector3(0.12, 0.8, 0.8), muro)
	_box(r, Vector3(-2.6, 0.45, -2.6), Vector3(1.6, 0.9, 0.8), legno); _box(r, Vector3(-3.4, 1.0, 1.0), Vector3(0.8, 2.0, 0.6), _m(Color(0.2, 0.35, 0.5))); _box(r, Vector3(-0.6, 0.25, -1.0), Vector3(0.5, 0.5, 0.5), _m(Color(0.8, 0.5, 0.1)))
	_omni(r, Vector3(2.9, 2.6, -1.2), Color(1, 0.12, 0.07), 3.0, 6.0); _spot(r, Vector3(-3.9, 2.2, 2.0), Vector3(-0.5, 0.0, -0.5), Color(0.35, 0.55, 1.0), 9.0, 7.0, 24.0)
	return r
func _sala() -> Node3D:
	var r := Node3D.new(); add_child(r)
	var muro := _m(Color(0.60, 0.60, 0.56)); var pav := _m(Color(0.42, 0.44, 0.44), 0.3); var pia := _m(Color(0.30, 0.55, 0.58), 0.4)
	_box(r, Vector3(-14, -0.2, 0), Vector3(12, 0.4, 44), pav); _box(r, Vector3(14, -0.2, 0), Vector3(12, 0.4, 44), pav); _box(r, Vector3(0, -0.2, 16), Vector3(16, 0.4, 12), pav); _box(r, Vector3(0, -0.2, -16), Vector3(16, 0.4, 12), pav)
	_box(r, Vector3(0, -3.2, 0), Vector3(16, 0.4, 20), pia); _box(r, Vector3(-8.1, -1.6, 0), Vector3(0.2, 3.2, 20), pia); _box(r, Vector3(8.1, -1.6, 0), Vector3(0.2, 3.2, 20), pia); _box(r, Vector3(0, -1.6, -10.1), Vector3(16, 3.2, 0.2), pia); _box(r, Vector3(0, -1.6, 10.1), Vector3(16, 3.2, 0.2), pia)
	for s in [-1, 1]:
		_box(r, Vector3(s * 20.2, 3.5, 0), Vector3(0.4, 7.5, 44), muro); _box(r, Vector3(0, 3.5, s * 22.2), Vector3(41, 7.5, 0.4), muro)
		for i in 5: _box(r, Vector3(s * 12.0, 3.0, -16 + i * 8), Vector3(0.7, 6.0, 0.7), muro)
		_box(r, Vector3(s * 16.0, 6.0, 0), Vector3(8, 0.3, 44), muro)
	_box(r, Vector3(-10, 0.6, -15), Vector3(5, 1.2, 1.2), _m(Color(0.45, 0.28, 0.16))); _box(r, Vector3(11, 0.4, 6), Vector3(2, 0.8, 0.8), _m(Color(0.85, 0.35, 0.1)))
	_spot(r, Vector3(6, 13, 4), Vector3(-2, 0, -4), Color(0.45, 0.6, 1.0), 14.0, 24.0, 38.0)
	for i in 4: _omni(r, Vector3(-19.4 if i % 2 == 0 else 19.4, 3.2, -14 + i * 9), Color(1, 0.12, 0.07), 4.0, 9.0)
	_omni(r, Vector3(0, -1.6, -3), Color(1, 0.35, 0.6), 5.0, 11.0); _omni(r, Vector3(-10, 2.4, -16.5), Color(1, 0.72, 0.4), 2.5, 7.0)
	return r
func _scatta(nome: String) -> void:
	for i in 14: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://gi_%s.png" % nome)
	print("GIQ scatto ", nome)
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.fov = 75
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color.BLACK; we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.5, 0.6, 0.7); we.environment.ambient_light_energy = 0.05; we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; we.environment.tonemap_exposure = 1.4; add_child(we)
	for prova in [["stanza", [[VoxelGI.SUBDIV_64, "64"], [VoxelGI.SUBDIV_128, "128"], [VoxelGI.SUBDIV_256, "256"]], Vector3(8.6, 3.8, 7.6), Vector3(0, 1.5, 0), Vector3(-0.2, 1.65, 3.1), Vector3(-0.8, 1.1, -2)],
			["sala", [[VoxelGI.SUBDIV_64, "64"], [VoxelGI.SUBDIV_128, "128"], [VoxelGI.SUBDIV_256, "256"]], Vector3(41.5, 21, 45.5), Vector3(0, 6.5, 0), Vector3(-14.5, 1.65, 15), Vector3(2, 0.2, -8)]]:
		var r: Node3D = _stanza() if prova[0] == "stanza" else _sala()
		cam.look_at_from_position(prova[4], prova[5])
		await _scatta(prova[0] + "_senza")
		for g in prova[1]:
			var gi := VoxelGI.new(); gi.size = prova[2]; gi.subdiv = g[0]; add_child(gi); gi.position = prova[3]
			var t := Time.get_ticks_msec(); gi.bake(r); print("GIQ %s %s cotto in %d ms" % [prova[0], g[1], Time.get_ticks_msec() - t])
			await _scatta(prova[0] + "_" + g[1]); gi.free()
		r.free()
	get_tree().quit()
