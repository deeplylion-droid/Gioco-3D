extends "res://tests/griglia/scatti_griglia.gd"
## Chi è la cosa che si vede in un punto di uno scatto: il raggio dalla camera della vista contro i triangoli di ogni mesh visibile,
## dalla più vicina. Senza schermo:
##   VISTE=.../viste.json PUNTI=269,250;300,200 godot --headless ... -- res://tests/griglia/chi_e.gd <parte> <vista> [larghezza=960]
## (niente alfa e niente multimesh: un telo strappato risulta intero)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	var v: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("VISTE"))) as Dictionary)[a[2]]
	await _carica(a[1])
	cam = Camera3D.new()
	radice.add_child(cam)
	cam.fov = float(Grafica.valore("fov"))
	await _fisica(20)
	_vai(v)
	var larga := float(a[3]) if a.size() > 3 else 960.0
	var alta := larga * 9.0 / 16.0
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	for q in OS.get_environment("PUNTI").split(";"):
		var x := (float(q.get_slice(",", 0)) / larga * 2.0 - 1.0) * t * 16.0 / 9.0
		var y := (1.0 - float(q.get_slice(",", 1)) / alta * 2.0) * t
		var da := cam.global_position
		var dir := (cam.global_basis * Vector3(x, y, -1.0)).normalized()
		var trovati := []
		for n in radice.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var inv := mi.global_transform.affine_inverse()
			var tm := mi.mesh.generate_triangle_mesh()
			if tm == null:
				continue
			var r := tm.intersect_ray(inv * da, (inv.basis * dir).normalized())
			if not r.is_empty():
				var p: Vector3 = mi.global_transform * (r["position"] as Vector3)
				trovati.append([da.distance_to(p), String(radice.get_path_to(mi)), p, mi.get_aabb().size])
		trovati.sort_custom(func(i, j): return i[0] < j[0])
		print("PUNTO ", q)
		for f in trovati.slice(0, 5):
			print("  %.2f m  %s  in %s, misura %s" % [f[0], f[1], f[2], f[3]])
	get_tree().quit()
