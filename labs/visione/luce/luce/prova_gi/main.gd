extends Node3D
# quante luci conta un VoxelGI? una luce forte dietro un muro, preceduta da N luci deboli
func box(p: Vector3, s: Vector3, m: Material) -> void:
	var b := BoxMesh.new(); b.size = s
	var i := MeshInstance3D.new(); i.mesh = b; i.material_override = m; i.position = p; i.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(i)
var forte: OmniLight3D
var deboli: Array[OmniLight3D] = []
func _ready() -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.7, 0.7, 0.7); m.roughness = 1.0
	box(Vector3(0, -0.25, 0), Vector3(10, 0.5, 10), m); box(Vector3(2.5, 4.25, 0), Vector3(5, 0.5, 10), m)
	box(Vector3(-5.25, 2, 0), Vector3(0.5, 5, 10), m); box(Vector3(5.25, 2, 0), Vector3(0.5, 5, 10), m)
	box(Vector3(0, 2, -5.25), Vector3(10, 5, 0.5), m); box(Vector3(0, 2, 5.25), Vector3(10, 5, 0.5), m)
	box(Vector3(0, 2, -1.0), Vector3(0.5, 4, 6), m)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var cam := Camera3D.new(); cam.position = Vector3(3.5, 1.7, 3.5); add_child(cam); cam.look_at(Vector3(2.0, 1.2, -4.0))
	var gi := VoxelGI.new(); gi.size = Vector3(11, 6, 11); gi.position = Vector3(0, 2, 0); gi.subdiv = VoxelGI.SUBDIV_64; add_child(gi); gi.bake(self)
	_run()
func media() -> float:
	for i in 24: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var s := 0.0; var n := 0
	for y in range(0, im.get_height(), 5):
		for x in range(0, im.get_width(), 5):
			var c := im.get_pixel(x, y).srgb_to_linear(); s += c.g; n += 1
	return s / n * 1000.0
func _run() -> void:
	# il lampo dall'alto (direzionale) entra solo a sinistra: a destra si misura il suo rimbalzo
	for caso in ["direzionale da sola", "direzionale prima, poi 40 omni a energia zero", "40 omni a energia zero, poi la direzionale", "40 omni a zero ma con BAKE_DISABLED"]:
		for d in deboli: d.free()
		deboli.clear()
		for c in get_children():
			if c is DirectionalLight3D: c.free()
		var prima: bool = not caso.begins_with("40 omni a energia zero")
		if prima: sole()
		if caso != "direzionale da sola":
			for i in 40:
				var o := OmniLight3D.new(); o.light_energy = 0.0; o.omni_range = 2.6
				o.position = Vector3(-4.3 + (i % 4) * 0.35, 0.6, -4.2 + ((i / 4) % 8) * 1.1)
				if "BAKE" in caso: o.light_bake_mode = Light3D.BAKE_DISABLED
				add_child(o); deboli.append(o)
		if not prima: sole()
		var v: float = await media()
		print("GI: %s -> rimbalzo %.3f" % [caso, v])
	get_tree().quit()
func sole() -> void:
	var d := DirectionalLight3D.new(); d.light_energy = 1.0; d.shadow_enabled = true; d.rotation_degrees = Vector3(-88, 0, 0); add_child(d)
