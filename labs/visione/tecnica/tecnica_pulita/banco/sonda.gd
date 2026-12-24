extends Node3D
## La sonda UPDATE_ONCE dopo il blackout: resta la stanza accesa? Basta spostarla di 1 mm?
func _box(p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; add_child(mi); mi.position = p
func _lum() -> float:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var s := 0.0
	for i in 400:
		var c := im.get_pixel(randi_range(0, im.get_width() - 1), randi_range(int(im.get_height() * 0.6), im.get_height() - 1))
		s += c.get_luminance()
	return s / 400.0 * 255.0
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 4)
	var we := WorldEnvironment.new(); we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color.BLACK
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.02, 0.02, 0.02)
	add_child(we)
	var muro := StandardMaterial3D.new(); muro.albedo_color = Color(0.8, 0.8, 0.8); muro.roughness = 0.9
	var pav := StandardMaterial3D.new(); pav.albedo_color = Color(0.05, 0.05, 0.05); pav.roughness = 0.08; pav.metallic = 0.0; pav.metallic_specular = 0.8
	_box(Vector3(0, -0.1, 0), Vector3(10, 0.2, 10), pav); _box(Vector3(0, 4.1, 0), Vector3(10, 0.2, 10), muro)
	_box(Vector3(-5, 2, 0), Vector3(0.2, 4, 10), muro); _box(Vector3(5, 2, 0), Vector3(0.2, 4, 10), muro); _box(Vector3(0, 2, -5), Vector3(10, 4, 0.2), muro); _box(Vector3(0, 2, 5), Vector3(10, 4, 0.2), muro)
	var luce := OmniLight3D.new(); luce.position = Vector3(0, 3, -1); luce.omni_range = 12; luce.light_energy = 6; add_child(luce)
	var s := ReflectionProbe.new(); s.size = Vector3(10, 4.2, 10); s.position = Vector3(0, 2, 0); s.interior = true; s.box_projection = true; s.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; add_child(s)
	_run.call_deferred(luce, s)
func _run(luce: OmniLight3D, s: ReflectionProbe) -> void:
	for i in 16: await get_tree().process_frame
	seed(1); print("SONDA luce accesa: pavimento %.1f" % await _lum())
	luce.visible = false
	for i in 20: await get_tree().process_frame
	seed(1); print("SONDA luce spenta, sonda ferma: pavimento %.1f" % await _lum())
	s.position.y += 0.001
	for i in 12: await get_tree().process_frame
	seed(1); print("SONDA luce spenta, sonda spostata di 1 mm: pavimento %.1f" % await _lum())
	get_tree().quit()
