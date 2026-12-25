extends SceneTree
var sk: Skeleton3D
var ik: TwoBoneIK3D
var letto := Vector3.ZERO
var gomito := Vector3.ZERO
var n := 0
func _su():
	letto = sk.get_bone_global_pose(2).origin
	gomito = sk.get_bone_global_pose(1).origin
	n += 1
func _initialize():
	var radice := Node3D.new(); root.add_child(radice)
	sk = Skeleton3D.new(); sk.name = "Sk"; radice.add_child(sk)
	var b := sk.add_bone("braccio"); sk.set_bone_rest(b, Transform3D(Basis(), Vector3.ZERO))
	var a := sk.add_bone("avambraccio"); sk.set_bone_parent(a, b); sk.set_bone_rest(a, Transform3D(Basis(), Vector3(0, 0.28, 0)))
	var m := sk.add_bone("mano"); sk.set_bone_parent(m, a); sk.set_bone_rest(m, Transform3D(Basis(), Vector3(0, 0.255, 0)))
	sk.reset_bone_poses()
	var ba := BoneAttachment3D.new(); ba.name = "Attacco"; sk.add_child(ba); ba.bone_name = "mano"
	var t := Marker3D.new(); t.name = "Presa"; radice.add_child(t)
	var p := Marker3D.new(); p.name = "Gomito"; radice.add_child(p); p.position = Vector3(-0.3, 0.0, 0.4)
	ik = TwoBoneIK3D.new(); ik.name = "IK"; sk.add_child(ik)
	ik.set_setting_count(1)
	ik.set_root_bone_name(0, "braccio"); ik.set_middle_bone_name(0, "avambraccio"); ik.set_end_bone_name(0, "mano")
	ik.set_target_node(0, ik.get_path_to(t)); ik.set_pole_node(0, ik.get_path_to(p))
	ik.modification_processed.connect(_su)
	for dir in [1, 3, 5]:
		ik.set_pole_direction(0, dir)
		for q in [Vector3(0.1, 0.35, 0.1), Vector3(-0.15, 0.4, 0.2), Vector3(0.0, 0.2, -0.3), Vector3(0.0, 0.7, -0.3)]:
			t.position = q
			for i in 4: await process_frame
			print("pole ", dir, " bersaglio ", q, " mano ", letto.snappedf(0.0001), " errore_mm ", snappedf(letto.distance_to(q) * 1000.0, 0.01), " gomito ", gomito.snappedf(0.001), " attacco ", ba.global_position.snappedf(0.001))
	print("letture ", n)
	quit()
