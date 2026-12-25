extends SceneTree
# prova: il GLB delle mani entra in Godot, le ossa ci sono, le dita si piegano dal codice; IK a due ossa sul braccio aggiunto
func _initialize():
	for f in ["mano_vera.glb", "guanto.glb"]:
		var d := GLTFDocument.new(); var st := GLTFState.new()
		var e := d.append_from_file("res://" + f, st)
		var n := d.generate_scene(st); root.add_child(n)
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var ar := mi.mesh.surface_get_arrays(0)
		print(f, " err ", e, " ossa ", sk.get_bone_count(), " vertici ", (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), " influenze ", (ar[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), " tri ", (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
		var b := sk.find_bone("indice_1")
		var t0 := Time.get_ticks_usec()
		for k in 1000:
			for i in sk.get_bone_count():
				sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -0.4))
			sk.get_bone_global_pose(b)
		print("  posa di tutte le ossa, us per braccio ", (Time.get_ticks_usec() - t0) / 1000.0, "  punta indice ", sk.get_bone_global_pose(sk.find_bone("indice_3")).origin.snappedf(0.001))
	quit()
