extends SceneTree
# prova: TwoBoneIK3D di Godot 4.7.2 su un braccio fatto da codice; l'osso della mano arriva sul bersaglio?
func _initialize():
	var radice := Node3D.new(); root.add_child(radice)
	var sk := Skeleton3D.new(); sk.name = "Sk"; radice.add_child(sk)
	var b := sk.add_bone("braccio"); sk.set_bone_rest(b, Transform3D(Basis(), Vector3.ZERO))
	var a := sk.add_bone("avambraccio"); sk.set_bone_parent(a, b); sk.set_bone_rest(a, Transform3D(Basis(), Vector3(0, 0.28, 0)))
	var m := sk.add_bone("mano"); sk.set_bone_parent(m, a); sk.set_bone_rest(m, Transform3D(Basis(), Vector3(0, 0.255, 0)))
	sk.reset_bone_poses()
	var t := Marker3D.new(); t.name = "Presa"; radice.add_child(t)
	var p := Marker3D.new(); p.name = "Gomito"; radice.add_child(p); p.position = Vector3(-0.3, 0.0, 0.4)
	var ik := TwoBoneIK3D.new(); ik.name = "IK"; sk.add_child(ik)
	ik.set_setting_count(1)
	ik.set_root_bone_name(0, "braccio"); ik.set_middle_bone_name(0, "avambraccio"); ik.set_end_bone_name(0, "mano")
	ik.set_target_node(0, ik.get_path_to(t)); ik.set_pole_node(0, ik.get_path_to(p))
	for dir in [1, 5]:
		ik.set_pole_direction(0, dir)
		for q in [Vector3(0.1, 0.35, 0.1), Vector3(-0.15, 0.4, 0.2), Vector3(0.0, 0.2, -0.3)]:
			t.position = q
			for i in 3: await process_frame
			var g := sk.get_bone_global_pose(m).origin
			var e := sk.get_bone_global_pose(a).origin
			print("pole_dir ", dir, " bersaglio ", q, " mano ", g, " errore_mm ", snappedf(g.distance_to(q) * 1000.0, 0.01), " gomito ", e)
	var t0 := Time.get_ticks_usec()
	for i in 2000: sk.advance(0.016) if sk.has_method("advance") else null
	print("advance us medio ", (Time.get_ticks_usec() - t0) / 2000.0)
	quit()
