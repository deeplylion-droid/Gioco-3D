extends SceneTree
## Altezze della roccia (R) su una griglia: --script res://tests/rapide_sonda_alt.gd -- x0 x1 z0 z1 passo da_y
func _initialize() -> void:
	(func() -> void:
		var a := OS.get_cmdline_user_args()
		var s := (load("res://assets/rapide/collisioni_rapide.scn") as PackedScene).instantiate()
		root.add_child(s)
		(s as StaticBody3D).collision_layer = 1
		await physics_frame
		await physics_frame
		var sp := root.get_world_3d().direct_space_state
		var z := float(a[2])
		while z <= float(a[3]) + 0.001:
			var r := "z %5.2f |" % z
			var x := float(a[0])
			while x <= float(a[1]) + 0.001:
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, float(a[5]), z), Vector3(x, -12, z), 1))
				r += " %6.2f" % h["position"].y if not h.is_empty() else "   --  "
				x += float(a[4])
			print(r)
			z += float(a[4])
		quit()).call_deferred()
