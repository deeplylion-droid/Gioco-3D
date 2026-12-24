extends Node
## Quanto è largo un varco, per chi gioca e per chi guarda: raggi della fisica e mesh visibili, a tre altezze, da un punto in
## mezzo al varco verso i due lati. Senza schermo.
## Uso: ... -- res://tests/griglia/misura_varco.gd <scena.tscn> <nodo da misurare> ("" per nessuno) x,y,z dx,dy,dz [...]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var s := (load(a[1]) as PackedScene).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	for i in 120:
		await get_tree().physics_frame
	if a[2] != "":
		for n in s.find_children(a[2] + "*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var b := m.global_transform * m.get_aabb()
			print("NODO %s: da %s a %s, visibile %s, corpi %d" % [m.get_path(), b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01), m.is_visible_in_tree(), m.find_children("*", "StaticBody3D", true, false).size()])
	# VICINO=x,y,z: le mesh visibili più piccole di 6 m entro 40 cm da quel punto
	if OS.get_environment("VICINO") != "":
		var q0 := _v(OS.get_environment("VICINO"))
		for n in s.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var b := m.global_transform * m.get_aabb()
			if m.is_visible_in_tree() and b.grow(0.4).has_point(q0) and b.size.length() < 6.0:
				print("VICINO %s da %s a %s" % [m.get_path(), b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01)])
	for k in range(3, a.size() - 1, 2):
		var p := _v(a[k])
		var d := _v(a[k + 1]).normalized()
		for h in [0.3, 1.0, 1.7]:
			var q := p + Vector3.UP * float(h)
			var r := []
			for v in [d, -d]:
				var hit := (s as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + v * 5.0, Layers.WORLD | Layers.BARRIERS))
				r.append([q.distance_to(hit.position), (hit.collider as Node).name] if hit else [5.0, "niente"])
			print("VARCO %s a %.1f m: %.2f m (%s, %s)" % [a[k], h, r[0][0] + r[1][0], r[0], r[1]])
	get_tree().quit()


func _v(t: String) -> Vector3:
	var c := t.split_floats(",")
	return Vector3(c[0], c[1], c[2])
