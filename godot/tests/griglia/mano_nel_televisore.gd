extends "res://tests/griglia/risveglio_continuo.gd"
## La pelle del corpo di chi gioca (tutti i vertici) contro la mesh vera del televisore: di quanto entra, quando, e se quel punto si vede.

func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	RisveglioSqualo.forza_nei_test = true
	RisveglioSqualo.prologo_nei_test = true
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	var level := get_tree().current_scene
	s = level.get_node(^"Gioco/RisveglioSqualo")
	for i in 60:
		await get_tree().process_frame
	p = GameState.player
	level.call(&"fai_risveglio", p, true)
	while not s.in_prologo():
		await get_tree().process_frame
	var tv := (level.find_child("CorpoTelevisore", true, false).get_parent()).get_node(^"Televisore") as MeshInstance3D
	var tm := tv.mesh.generate_triangle_mesh()
	var inv := tv.global_transform.affine_inverse()
	var box := (tv.global_transform * tv.get_aabb()).grow(0.03)
	var t := 0.0
	var k := 0
	while t < 60.0 and not (p.input_enabled and not s.in_corso()):
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1
		if k % 4:
			continue
		var dentro := 0
		var piu := 0.0
		var dove := Vector3.ZERO
		var quale := ""
		var vicino := INF
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
			if mi.mesh == null or mi.skin == null or sk == null or not mi.is_visible_in_tree():
				continue
			var ossa: Array[Transform3D] = []
			for b in mi.skin.get_bind_count():
				var o := mi.skin.get_bind_bone(b)
				if o < 0:
					o = sk.find_bone(mi.skin.get_bind_name(b))
				ossa.append(sk.global_transform * (sk.get_bone_global_pose(o) if o >= 0 else Transform3D()) * mi.skin.get_bind_pose(b))
			for si in mi.mesh.get_surface_count():
				if not _array.has([mi.mesh, si]):
					_array[[mi.mesh, si]] = mi.mesh.surface_get_arrays(si)
				var a: Array = _array[[mi.mesh, si]]
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null:
					continue
				var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
				for i in range(0, v.size(), 2):
					var q := Vector3.ZERO
					for j in per:
						var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + j]
						if w > 0.0:
							q += (ossa[a[Mesh.ARRAY_BONES][i * per + j]] * v[i]) * w
					if not box.has_point(q):
						continue
					# dentro = in tutte e sei le direzioni, venendo da fuori, si trova prima il televisore
					var poco := INF
					for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.FORWARD, Vector3.BACK]:
						var da := q + d
						var h := tm.intersect_ray(inv * da, (inv.basis * -d).normalized())
						poco = minf(poco, 1.0 - da.distance_to(tv.global_transform * (h["position"] as Vector3)) if not h.is_empty() else -0.03)
					vicino = minf(vicino, -poco)
					if poco > 0.0:
						dentro += 1
						if poco > piu:
							piu = poco
							dove = q
							quale = mi.name
		if vicino < INF:
			var cam := p.camera
			print("%.2f s: %s; %d vertici dentro, fino a %.1f mm (%s, %s), a schermo %s" % [t, "margine %.1f mm" % (vicino * 1000) if vicino > 0 else "ENTRA", dentro, piu * 1000, quale, dove.snapped(Vector3.ONE * 0.001),
					(not cam.is_position_behind(dove) and get_viewport().get_visible_rect().has_point(cam.unproject_position(dove))) if dentro else "-"])
	print("FINITO")
	OS.kill(OS.get_process_id())
