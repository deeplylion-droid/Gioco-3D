extends Node
## I capelli di lei in controluce, da vicino: il filo bianco al bordo prima (bordo_morbido 0) e dopo (1), e senza la nitidezza
## della Lente. Conta i pixel del filo: molto più chiari dei due vicini.
## Uso: xvfb-run ... godot --path godot --rendering-driver vulkan --resolution 1280x720 --script res://tests/run.gd -- \
##   res://tests/squadre/post-camera/scatti_capelli.gd <cartella> [preset]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres")
	add_child(we)
	for x: Array in [[Vector3(-3.5, 5.0, -4.0), Color(0.75, 0.88, 1.0), 14.0], [Vector3(4.0, 4.5, -3.0), Color(0.5, 0.75, 1.0), 9.0], [Vector3(1.5, 4.2, 3.0), Color(1.0, 0.7, 0.5), 1.6]]:
		var l := OmniLight3D.new()
		l.light_color = x[1]
		l.light_energy = x[2]
		l.omni_range = 12.0
		l.shadow_enabled = true
		add_child(l)
		l.position = x[0]
	var lei := MedusaAffacciata.new()
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/incombe"
	add_child(lei)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true
	LutViva.grado(&"sala_accesa", 0.0)
	await _f(8)
	var viso: Vector3 = lei.get_eye_position()
	cam.look_at_from_position(viso + Vector3(0.5, 0.05, 1.5), viso)
	var capelli: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var m := mi.get_active_material(i) as ShaderMaterial
			if m and m.shader and (m.shader.resource_path.contains("capelli") or m.shader.resource_path.contains("pelle")) and not capelli.has(m):
				capelli.append(m)
	print("materiali dei capelli: ", capelli.size())
	get_tree().paused = true
	for caso: Array in [["prima", 0.0, 0.25], ["dopo", 1.0, 0.25], ["dopo_senza_nitidezza", 1.0, 0.0]]:
		for m in capelli:
			m.set_shader_parameter(&"bordo_morbido", caso[1])
		Lente.attiva.imposta(Lente.BORDI, caso[2], 1.0, 0.0, 0.0)
		await _f(3)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(a[1].path_join("capelli_%s.png" % caso[0]))
		print("%s: pixel del filo %d" % [caso[0], _filo(img)])
	get_tree().quit()


func _filo(img: Image) -> int:
	var n := 0
	for y in range(2, img.get_height() - 2):
		for x in range(2, img.get_width() - 2):
			var c := img.get_pixel(x, y).get_luminance()
			if c > 0.45 and ((c - img.get_pixel(x - 2, y).get_luminance() > 0.25 and c - img.get_pixel(x + 2, y).get_luminance() > 0.25) \
					or (c - img.get_pixel(x, y - 2).get_luminance() > 0.25 and c - img.get_pixel(x, y + 2).get_luminance() > 0.25)):
				n += 1
	return n


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
